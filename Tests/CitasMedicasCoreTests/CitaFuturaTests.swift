//
//  CitaFuturaTests.swift
//  §13.3 — 10 casos: nunca cerrar una cita de un día futuro.
//

import XCTest
@testable import CitasMedicasCore

final class CitaFuturaTests: XCTestCase {

    let hoy = "2026-11-27"
    let manana = "2026-11-28"
    let ayer = "2026-11-26"

    // 1 · Mañana ⇒ false
    func test_01_mananaNoSePuedeAtender() {
        XCTAssertFalse(AppointmentStatus.confirmed.sePuedeAtenderElDia(fechaCita: manana, hoy: hoy))
    }

    // 2 · Hoy ⇒ true
    func test_02_hoySi() {
        XCTAssertTrue(AppointmentStatus.confirmed.sePuedeAtenderElDia(fechaCita: hoy, hoy: hoy))
    }

    // 3 · Ayer pendiente ⇒ true
    func test_03_ayerPendienteSi() {
        XCTAssertTrue(AppointmentStatus.confirmed.sePuedeAtenderElDia(fechaCita: ayer, hoy: hoy))
    }

    // 4 · attended ⇒ false siempre
    func test_04_atendidaNunca() {
        XCTAssertFalse(AppointmentStatus.attended.sePuedeAtenderElDia(fechaCita: hoy, hoy: hoy))
        XCTAssertFalse(AppointmentStatus.attended.sePuedeAtenderElDia(fechaCita: ayer, hoy: hoy))
    }

    // 5 · cancelled ⇒ false siempre
    func test_05_canceladaNunca() {
        XCTAssertFalse(AppointmentStatus.cancelled.sePuedeAtenderElDia(fechaCita: hoy, hoy: hoy))
        XCTAssertFalse(AppointmentStatus.cancelled.sePuedeAtenderElDia(fechaCita: ayer, hoy: hoy))
    }

    // 6 · noShow de hoy ⇒ true
    func test_06_noShowDeHoySi() {
        XCTAssertTrue(AppointmentStatus.noShow.sePuedeAtenderElDia(fechaCita: hoy, hoy: hoy))
    }

    // 7 · Fecha vacía ⇒ true (preferible permitir cerrar)
    func test_07_fechaVaciaPermite() {
        XCTAssertTrue(AppointmentStatus.confirmed.sePuedeAtenderElDia(fechaCita: "", hoy: hoy))
        XCTAssertTrue(AppointmentStatus.esHoyOAntes("", ""))
    }

    // 8 · Fecha ilegible ⇒ true
    func test_08_fechaIlegiblePermite() {
        XCTAssertTrue(AppointmentStatus.esHoyOAntes("abc", hoy))
    }

    // 9 · La etiqueta «Programada» solo para confirmadas futuras
    func test_09_etiquetaProgramada() {
        XCTAssertEqual(AppointmentStatus.confirmed.label(isFuture: true), "Programada")
        XCTAssertEqual(AppointmentStatus.confirmed.label(isFuture: false), "Confirmada")
        XCTAssertEqual(AppointmentStatus.attended.label(isFuture: false), "Atendida")
    }

    // 10 · La guarda también se aplica en el caso de uso, no solo en el enum
    func test_10_guardaEnElUseCase() async {
        let repo = SpyAppointmentRepository()
        let useCase = UpdateAppointmentStatusUseCase(repository: repo)
        let citaFutura = Appointment(ownerId: "u", doctorId: "d", doctorName: "X",
                                     specialtyName: "Y", patientName: "P", patientAge: 30,
                                     date: manana, time: "10:00", status: .confirmed)

        do {
            try await useCase.call(appointment: citaFutura, status: .attended, hoy: hoy)
            XCTFail("Debió rechazar cerrar una cita futura")
        } catch {
            XCTAssertFalse(repo.updateLlamado, "El repositorio no debió tocarse")
        }
    }

    // Extra · Una cita de hoy sí se cierra desde el caso de uso
    func test_11_useCasePermiteHoy() async throws {
        let repo = SpyAppointmentRepository()
        let useCase = UpdateAppointmentStatusUseCase(repository: repo)
        let citaHoy = Appointment(ownerId: "u", doctorId: "d", doctorName: "X",
                                  specialtyName: "Y", patientName: "P", patientAge: 30,
                                  date: hoy, time: "10:00", status: .confirmed)
        try await useCase.call(appointment: citaHoy, status: .attended, hoy: hoy)
        XCTAssertTrue(repo.updateLlamado)
    }
}

// MARK: - Espía

final class SpyAppointmentRepository: AppointmentRepository, @unchecked Sendable {
    var updateLlamado = false
    var ultimoEstado: AppointmentStatus?

    func observeAll() -> AsyncStream<[Appointment]> {
        AsyncStream { $0.finish() }
    }
    func create(_ appointment: Appointment) async throws -> String { appointment.id }
    func cancel(id: String) async throws {}
    func delete(_ appointment: Appointment) async throws {}
    func doctorAgenda(doctorId: String) async throws -> AgendaSnapshot { AgendaSnapshot(dia: DateISO.hoy()) }
    func doctorAgenda(doctorId: String, dia: String) async throws -> AgendaSnapshot { AgendaSnapshot(dia: dia) }
    func updateStatus(appointmentId: String, status: AppointmentStatus) async throws {
        updateLlamado = true
        ultimoEstado = status
    }
    func allForDoctor(doctorId: String) async throws -> [Appointment] { [] }
    func allForOwner(ownerId: String) async throws -> [Appointment] { [] }
}

// MARK: - §13.9 Refuerzo de la guarda de fecha (más casos que deben romperse)

extension CitaFuturaTests {

    func test_12_pendingDeMananaNoSePuedeAtender() {
        XCTAssertFalse(AppointmentStatus.pending.sePuedeAtenderElDia(fechaCita: manana, hoy: hoy))
    }

    func test_13_index2_noShowDeMananaNoSePuedeAtender() {
        XCTAssertFalse(AppointmentStatus.noShow.sePuedeAtenderElDia(fechaCita: manana, hoy: hoy))
    }

    func test_14_futuroLejanoNoSePuedeAtender() {
        XCTAssertFalse(AppointmentStatus.confirmed.sePuedeAtenderElDia(fechaCita: "2027-03-15", hoy: hoy))
        XCTAssertFalse(AppointmentStatus.esHoyOAntes("2027-03-15", hoy))
    }

    func test_15_esFechaFutura() {
        XCTAssertTrue(AppointmentStatus.esFechaFutura(manana, hoy: hoy))
        XCTAssertTrue(AppointmentStatus.esFechaFutura("2027-01-01", hoy: hoy))
        XCTAssertFalse(AppointmentStatus.esFechaFutura(hoy, hoy: hoy))
        XCTAssertFalse(AppointmentStatus.esFechaFutura(ayer, hoy: hoy))
    }

    func test_16_cita_esFutura_hoyYManana() {
        let futura = Appointment(ownerId: "u", doctorId: "d", doctorName: "X",
                                 specialtyName: "Y", patientName: "P", patientAge: 30,
                                 date: manana, time: "10:00", status: .confirmed)
        let deHoy = Appointment(ownerId: "u", doctorId: "d", doctorName: "X",
                                specialtyName: "Y", patientName: "P", patientAge: 30,
                                date: hoy, time: "10:00", status: .confirmed)
        XCTAssertTrue(futura.esFutura(hoy: hoy))
        XCTAssertFalse(deHoy.esFutura(hoy: hoy))
    }
}
