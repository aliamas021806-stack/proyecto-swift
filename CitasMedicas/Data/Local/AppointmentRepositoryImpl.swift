//
//  AppointmentRepositoryImpl.swift
//  §12 — SwiftData es la fuente de verdad de la UI (offline first).
//
//  Al crear una cita: primero local (la pantalla reacciona al instante y
//  funciona sin red), después se empuja a Firestore y se guarda el `remoteId`.
//  Si el POST remoto falla, la cita local SE QUEDA y se avisa: nunca se revierte
//  el trabajo del paciente por un fallo de red.
//

import Foundation
import SwiftData
import CitasMedicasCore

@MainActor
final class AppointmentRepositoryImpl: AppointmentRepository {

    private let context: ModelContext
    private let remote: FirestoreRestService?
    private let tokenStore: TokenProviding?

    /// Aviso para la UI cuando algo no se pudo sincronizar (nunca silencioso).
    private(set) var ultimoAvisoDeSync: String?

    init(context: ModelContext,
         remote: FirestoreRestService? = nil,
         tokenStore: TokenProviding? = nil) {
        self.context = context
        self.remote = remote
        self.tokenStore = tokenStore
    }

    // MARK: - Local

    private func modelos() -> [AppointmentModel] {
        let descriptor = FetchDescriptor<AppointmentModel>()
        return (try? context.fetch(descriptor)) ?? []
    }

    private func guardarContexto() {
        do {
            try context.save()
        } catch {
            // Un fallo de disco no debe tumbar la pantalla: la cita queda en
            // memoria y se reintentará en el siguiente guardado.
            ultimoAvisoDeSync = "No se pudo guardar en el teléfono. Inténtalo de nuevo."
        }
    }

    // MARK: - §12 Observación reactiva

    /// Siembra las citas de demostración **una sola vez** y solo en modo demo.
    /// Cada cita lleva su propio `ownerId`, así «Mis Citas» nunca enseña las de
    /// otros pacientes (§6.4).
    func sembrarDemoSiHaceFalta() {
        guard remote == nil else { return }
        guard modelos().isEmpty else { return }
        for cita in MockData.citasDemo() {
            context.insert(AppointmentModel(cita))
        }
        guardarContexto()
    }

    nonisolated func observeAll() -> AsyncStream<[Appointment]> {
        AsyncStream { continuation in
            let tarea = Task { @MainActor in
                // Emisión inicial y luego sondeo ligero: suficiente para que la UI
                // reaccione al instante tras crear/cancelar, sin `for…in` bloqueantes.
                continuation.yield(self.todasLasCitas())
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 400_000_000)
                    if Task.isCancelled { break }
                    continuation.yield(self.todasLasCitas())
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in tarea.cancel() }
        }
    }

    private func todasLasCitas() -> [Appointment] {
        modelos().map(\.domain)
    }

    // MARK: - §12 Crear (local primero)

    func create(_ appointment: Appointment) async throws -> String {
        // 1) LOCAL primero.
        let modelo = AppointmentModel(appointment)
        context.insert(modelo)
        guardarContexto()

        // 2) REMOTO después; si falla, la cita local se queda.
        guard let remote else {
            ultimoAvisoDeSync = "Guardada en este teléfono (modo sin conexión)"
            return appointment.id
        }
        do {
            let documento = try await remote.createWithAutoId(
                "appointments",
                fields: FirestoreMappers.toDocument(appointment)
            )
            let remoteId = documento.shortId
            if !remoteId.isEmpty {
                modelo.remoteId = remoteId
                guardarContexto()
            }
            ultimoAvisoDeSync = nil
        } catch {
            ultimoAvisoDeSync = "La cita se guardó en tu teléfono pero no se sincronizó: "
                + ((error as? APIError)?.mensaje ?? "revisa tu conexión")
        }
        return modelo.localId
    }

    // MARK: - Cancelar

    func cancel(id: String) async throws {
        guard let modelo = modelos().first(where: { $0.localId == id || $0.remoteId == id }) else {
            return
        }
        // Local primero: la UI reacciona al instante.
        modelo.statusRaw = AppointmentStatus.cancelled.rawValue
        guardarContexto()

        guard let remote, let remoteId = modelo.remoteId, !remoteId.isEmpty else { return }
        do {
            // §11.2 — solo `status`, con updateMask. Enviar más campos da 403.
            try await remote.update("appointments",
                                    id: remoteId,
                                    fields: ["status": .string(AppointmentStatus.cancelled.rawValue)])
        } catch {
            ultimoAvisoDeSync = "Cancelada en este teléfono, pero no en el servidor: "
                + ((error as? APIError)?.mensaje ?? "revisa tu conexión")
        }
    }

    func delete(_ appointment: Appointment) async throws {
        if let modelo = modelos().first(where: { $0.localId == appointment.id }) {
            let remoteId = modelo.remoteId
            context.delete(modelo)
            guardarContexto()
            if let remote, let remoteId, !remoteId.isEmpty {
                try? await remote.delete("appointments", id: remoteId)
            }
        }
    }

    func updateStatus(appointmentId: String, status: AppointmentStatus) async throws {
        guard let modelo = modelos().first(where: {
            $0.localId == appointmentId || $0.remoteId == appointmentId
        }) else { return }

        modelo.statusRaw = status.rawValue
        guardarContexto()

        guard let remote, let remoteId = modelo.remoteId, !remoteId.isEmpty else { return }
        do {
            try await remote.update("appointments",
                                    id: remoteId,
                                    fields: ["status": .string(status.rawValue)])
        } catch {
            ultimoAvisoDeSync = "Cerrada en este teléfono, pero no en el servidor: "
                + ((error as? APIError)?.mensaje ?? "revisa tu conexión")
        }
    }

    // MARK: - Lectura remota (con respaldo local visible)

    /// Citas del médico desde Firestore. Si falla, cae al respaldo local
    /// **diciéndolo** (`desdeRespaldoLocal = true`, §10.6).
    func citasDelMedico(doctorId: String) async throws -> (citas: [Appointment], local: Bool) {
        guard let remote else {
            return (MisCitas.delMedico(todasLasCitas(), doctorId: doctorId), true)
        }
        do {
            // §11.1 — un solo `where`, ordenado en memoria (nada de índices).
            let docs = try await remote.runQuery(collection: "appointments",
                                                 filters: [.equal("doctorId", doctorId)])
            let remotas = docs.map { FirestoreMappers.appointment(from: $0) }
            let locales = MisCitas.delMedico(todasLasCitas(), doctorId: doctorId)

            // Se guarda/actualiza en local lo que trae el servidor, sin duplicar.
            for cita in remotas {
                if let existente = modelos().first(where: {
                    $0.remoteId == cita.remoteId || $0.localId == cita.id
                }) {
                    existente.apply(cita)
                } else {
                    context.insert(AppointmentModel(cita))
                }
            }
            guardarContexto()

            // Se devuelve la unión, dando prioridad a lo remoto.
            var porId: [String: Appointment] = [:]
            for c in locales { porId[c.remoteId ?? c.id] = c }
            for c in remotas { porId[c.remoteId ?? c.id] = c }
            return (Array(porId.values), false)
        } catch {
            ultimoAvisoDeSync = (error as? APIError)?.mensaje
            return (MisCitas.delMedico(todasLasCitas(), doctorId: doctorId), true)
        }
    }

    func doctorAgenda(doctorId: String) async throws -> AgendaSnapshot {
        try await doctorAgenda(doctorId: doctorId, dia: DateISO.hoy())
    }

    func doctorAgenda(doctorId: String, dia: String) async throws -> AgendaSnapshot {
        let resultado = try await citasDelMedico(doctorId: doctorId)
        return AgendaDia.snapshot(resultado.citas,
                                 dia: dia,
                                 desdeRespaldoLocal: resultado.local)
    }

    func allForDoctor(doctorId: String) async throws -> [Appointment] {
        try await citasDelMedico(doctorId: doctorId).citas
    }

    /// §6.4 — `allForOwner` **filtra por ownerId** (nunca devuelve todas).
    func allForOwner(ownerId: String) async throws -> [Appointment] {
        let uid = ownerId.trimmed
        guard !uid.isEmpty else { return [] }

        // 1) Lo local del paciente.
        let locales = MisCitas.delPaciente(todasLasCitas(), ownerId: uid)

        // 2) Si hay servidor, se completa con lo remoto (mismo filtro).
        guard let remote else { return locales }
        do {
            let docs = try await remote.runQuery(collection: "appointments",
                                                 filters: [.equal("ownerId", uid)])
            let remotas = docs
                .map { FirestoreMappers.appointment(from: $0) }
                .filter { $0.ownerId.trimmed == uid }   // cinturón y tirantes

            for cita in remotas {
                if let existente = modelos().first(where: {
                    $0.remoteId == cita.remoteId || $0.localId == cita.id
                }) {
                    existente.apply(cita)
                } else {
                    context.insert(AppointmentModel(cita))
                }
            }
            guardarContexto()

            var porId: [String: Appointment] = [:]
            for c in locales { porId[c.remoteId ?? c.id] = c }
            for c in remotas { porId[c.remoteId ?? c.id] = c }
            return MisCitas.delPaciente(Array(porId.values), ownerId: uid)
        } catch {
            ultimoAvisoDeSync = (error as? APIError)?.mensaje
            return locales
        }
    }
}
