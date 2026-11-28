//
//  AppointmentModel.swift
//  §12 — SwiftData como fuente de verdad offline.
//

import Foundation
import SwiftData
import CitasMedicasCore

@Model
final class AppointmentModel {
    @Attribute(.unique) var localId: String
    /// id del documento en Firestore; `nil` mientras no se haya sincronizado.
    var remoteId: String?
    var ownerId: String
    var doctorId: String
    var doctorName: String
    var specialtyName: String
    var patientName: String
    var patientAge: Int
    /// `yyyy-MM-dd`
    var date: String
    /// `HH:mm`
    var time: String
    var statusRaw: String
    var reason: String
    var createdAt: Int64

    init(localId: String = UUID().uuidString,
         remoteId: String? = nil,
         ownerId: String,
         doctorId: String,
         doctorName: String,
         specialtyName: String,
         patientName: String,
         patientAge: Int,
         date: String,
         time: String,
         statusRaw: String,
         reason: String,
         createdAt: Int64) {
        self.localId = localId
        self.remoteId = remoteId
        self.ownerId = ownerId
        self.doctorId = doctorId
        self.doctorName = doctorName
        self.specialtyName = specialtyName
        self.patientName = patientName
        self.patientAge = patientAge
        self.date = date
        self.time = time
        self.statusRaw = statusRaw
        self.reason = reason
        self.createdAt = createdAt
    }

    // MARK: - Conversión

    convenience init(_ appointment: Appointment) {
        self.init(localId: appointment.id,
                  remoteId: appointment.remoteId,
                  ownerId: appointment.ownerId,
                  doctorId: appointment.doctorId,
                  doctorName: appointment.doctorName,
                  specialtyName: appointment.specialtyName,
                  patientName: appointment.patientName,
                  patientAge: appointment.patientAge,
                  date: appointment.date,
                  time: appointment.time,
                  statusRaw: appointment.status.rawValue,
                  reason: appointment.reason,
                  createdAt: appointment.createdAt)
    }

    var domain: Appointment {
        Appointment(id: localId,
                    remoteId: remoteId,
                    ownerId: ownerId,
                    doctorId: doctorId,
                    doctorName: doctorName,
                    specialtyName: specialtyName,
                    patientName: patientName,
                    patientAge: patientAge,
                    date: date,
                    time: time,
                    status: AppointmentStatus(fromFirestore: statusRaw),
                    reason: reason,
                    createdAt: createdAt)
    }

    func apply(_ appointment: Appointment) {
        remoteId = appointment.remoteId
        ownerId = appointment.ownerId
        doctorId = appointment.doctorId
        doctorName = appointment.doctorName
        specialtyName = appointment.specialtyName
        patientName = appointment.patientName
        patientAge = appointment.patientAge
        date = appointment.date
        time = appointment.time
        statusRaw = appointment.status.rawValue
        reason = appointment.reason
        createdAt = appointment.createdAt
    }
}

// MARK: - Contenedor

enum PersistenceController {
    /// Modelos del esquema local.
    static var schema: Schema {
        Schema([AppointmentModel.self])
    }

    /// Contenedor de la app (en disco).
    static func makeContainer() -> ModelContainer {
        let configuracion = ModelConfiguration(
            "CitasMedicas",
            schema: schema,
            isStoredInMemoryOnly: false
        )
        do {
            return try ModelContainer(for: schema, configurations: [configuracion])
        } catch {
            // Si el disco falla, la app arranca en memoria en vez de morir:
            // ninguna pantalla debe quedar inutilizable.
            let memoria = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            // swiftlint:disable:next force_try
            return try! ModelContainer(for: schema, configurations: [memoria])
        }
    }

    /// Contenedor en memoria (previews y tests).
    static func makeInMemoryContainer() throws -> ModelContainer {
        let configuracion = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [configuracion])
    }
}
