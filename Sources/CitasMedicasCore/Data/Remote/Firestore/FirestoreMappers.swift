//
//  FirestoreMappers.swift
//  CitasMedicasCore
//
//  §5.3 — Contrato con el backend existente: nombres de campo, alias aceptados
//  y el `toDocument` que emite EXACTAMENTE los 11 campos de §3.3.
//

import Foundation

public enum FirestoreMappers {

    // MARK: - Helpers

    private static func text(_ fields: [String: FirestoreValue], _ keys: String...) -> String {
        for key in keys {
            if let valor = fields[key]?.text, valor.hasContent { return valor }
        }
        return ""
    }

    private static func int(_ fields: [String: FirestoreValue], _ keys: String...) -> Int {
        for key in keys {
            if let valor = fields[key]?.int { return valor }
        }
        return 0
    }

    private static func double(_ fields: [String: FirestoreValue], _ keys: String...) -> Double {
        for key in keys {
            if let valor = fields[key]?.number { return valor }
        }
        return 0
    }

    private static func present(_ fields: [String: FirestoreValue], _ key: String) -> Bool {
        guard let valor = fields[key] else { return false }
        if valor.isNull { return false }
        if let s = valor.stringValue { return s.hasContent }
        if let n = valor.integerValue { return Int(n) != nil }
        if valor.doubleValue != nil { return true }
        if valor.booleanValue != nil { return true }
        if valor.arrayValue != nil { return true }
        if valor.mapValue != nil { return true }
        if valor.timestampValue != nil { return true }
        return false
    }

    // MARK: - §3.3 Appointment

    public static func appointment(from doc: FirestoreDocument) -> Appointment {
        let f = doc.fields ?? [:]
        return Appointment(
            id: doc.shortId.isEmpty ? UUID().uuidString : doc.shortId,
            remoteId: doc.shortId.isEmpty ? nil : doc.shortId,
            ownerId: text(f, "ownerId"),
            doctorId: text(f, "doctorId"),
            doctorName: text(f, "doctorName"),
            specialtyName: text(f, "specialtyName"),
            patientName: text(f, "patientName"),
            patientAge: int(f, "patientAge"),
            date: text(f, "date"),
            time: text(f, "time"),
            status: AppointmentStatus(fromFirestore: f["status"]?.text),
            reason: text(f, "reason"),
            createdAt: f["createdAt"]?.int64 ?? 0
        )
    }

    /// Emite **exactamente** los 11 campos de §3.3 (`id` no se escribe: es la ruta).
    public static func toDocument(_ appointment: Appointment) -> [String: FirestoreValue] {
        [
            "ownerId":       .string(appointment.ownerId),
            "doctorId":      .string(appointment.doctorId),
            "doctorName":    .string(appointment.doctorName),
            "specialtyName": .string(appointment.specialtyName),
            "patientName":   .string(appointment.patientName),
            "patientAge":    .integer(appointment.patientAge),
            "date":          .string(appointment.date),
            "time":          .string(appointment.time),
            "status":        .string(appointment.status.rawValue),
            "reason":        .string(appointment.reason),
            "createdAt":     .integer(appointment.createdAt)
        ]
    }

    // MARK: - §3.4 Doctor

    public static func doctor(from doc: FirestoreDocument) -> Doctor {
        let f = doc.fields ?? [:]
        return Doctor(
            id: doc.shortId,
            fullName: text(f, "fullName", "name"),
            specialtyId: text(f, "specialtyId"),
            specialtyName: text(f, "specialtyName"),
            bio: text(f, "bio", "review", "resena"),
            rating: double(f, "rating"),
            yearsExperience: int(f, "yearsExperience"),
            age: int(f, "age"),
            consultationFee: double(f, "consultationFee"),
            hospital: text(f, "hospital", "clinic", "clinicName"),
            photoUrl: f["photoUrl"]?.text,
            email: text(f, "email"),
            userId: text(f, "userId"),
            phone: text(f, "phone")
        )
    }

    public static func toDocument(_ doctor: Doctor) -> [String: FirestoreValue] {
        var fields: [String: FirestoreValue] = [
            "fullName":        .string(doctor.fullName),
            "email":           .string(doctor.email),
            "specialtyId":     .string(doctor.specialtyId),
            "specialtyName":   .string(doctor.specialtyName),
            "bio":             .string(doctor.bio),
            "rating":          .double(doctor.rating),
            "yearsExperience": .integer(doctor.yearsExperience),
            "age":             .integer(doctor.age),
            "consultationFee": .double(doctor.consultationFee),
            "hospital":        .string(doctor.hospital)
        ]
        if doctor.userId.hasContent { fields["userId"] = .string(doctor.userId) }
        if doctor.phone.hasContent { fields["phone"] = .string(doctor.phone) }
        return fields
    }

    // MARK: - §3.5 Patient

    public static func patient(from doc: FirestoreDocument) -> Patient {
        let f = doc.fields ?? [:]
        var presentes: Set<String> = []

        // Firestore omite campos vacíos: saber cuáles venían con contenido es lo
        // que permite no sobrescribir datos buenos con vacíos (§9.3).
        for clave in ["fullName", "name", "email", "phone", "age", "bloodType",
                      "insurance", "allergies", "gender", "address",
                      "chronicConditions", "emergencyContact", "heightCm", "weightKg"] {
            if present(f, clave) { presentes.insert(clave) }
        }
        // Alias de lectura → nombre canónico.
        if presentes.contains("name") { presentes.insert("fullName") }

        return Patient(
            id: doc.shortId,
            fullName: text(f, "fullName", "name"),
            email: text(f, "email"),
            phone: text(f, "phone"),
            age: int(f, "age"),
            bloodType: text(f, "bloodType"),
            gender: text(f, "gender"),
            address: text(f, "address"),
            insurance: text(f, "insurance"),
            allergies: text(f, "allergies"),
            chronicConditions: text(f, "chronicConditions"),
            emergencyContact: text(f, "emergencyContact"),
            heightCm: double(f, "heightCm"),
            weightKg: double(f, "weightKg"),
            createdAt: f["createdAt"]?.int64 ?? 0,
            camposPresentes: presentes
        )
    }

    public static func toDocument(_ patient: Patient) -> [String: FirestoreValue] {
        var fields: [String: FirestoreValue] = [:]
        if patient.fullName.hasContent { fields["fullName"] = .string(patient.fullName) }
        if patient.email.hasContent { fields["email"] = .string(patient.email) }
        if patient.phone.hasContent { fields["phone"] = .string(patient.phone) }
        if patient.age > 0 { fields["age"] = .integer(patient.age) }
        if patient.bloodType.hasContent { fields["bloodType"] = .string(patient.bloodType) }
        if patient.insurance.hasContent { fields["insurance"] = .string(patient.insurance) }
        if patient.allergies.hasContent { fields["allergies"] = .string(patient.allergies) }
        if patient.createdAt > 0 { fields["createdAt"] = .integer(patient.createdAt) }
        return fields
    }

    // MARK: - §3.7 Specialty

    public static func specialty(from doc: FirestoreDocument) -> Specialty {
        let f = doc.fields ?? [:]
        return Specialty(
            id: doc.shortId,
            name: text(f, "name"),
            iconEmoji: text(f, "iconEmoji", "icon", "emoji"),
            description: text(f, "description"),
            doctorCount: int(f, "doctorCount")
        )
    }

    // MARK: - §5.3 users/{uid}

    /// Devuelve `(role, doctorId)` del documento de usuario.
    public static func userRole(from doc: FirestoreDocument) -> (role: UserRole, doctorId: String) {
        let f = doc.fields ?? [:]
        return (UserRole(fromFirestore: f["role"]?.text), text(f, "doctorId"))
    }

    // MARK: - Nombres canónicos de campo (para updateMask)

    public enum Campos {
        public static let status = "status"
        public static let reason = "reason"
        public static let userId = "userId"
        public static let phone = "phone"
        public static let hospital = "hospital"
        public static let bio = "bio"
        public static let consultationFee = "consultationFee"
        public static let role = "role"
        public static let doctorId = "doctorId"
        public static let email = "email"
        public static let age = "age"
    }
}
