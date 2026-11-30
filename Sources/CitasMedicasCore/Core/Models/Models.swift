//
//  Models.swift
//  CitasMedicasCore
//
//  §3 — Modelos de dominio. `struct` con `let`/`var`, `Identifiable`,
//  `Hashable`, `Sendable`. Sin SwiftUI, sin URLSession, sin SwiftData.
//

import Foundation

// MARK: - §3.3 Appointment

public struct Appointment: Identifiable, Hashable, Sendable, Codable {
    /// id local (llave de SwiftData).
    public var id: String
    /// id del documento en Firestore; solo para sincronizar.
    public var remoteId: String?
    /// uid del paciente. Filtra «Mis Citas» y lo exigen las reglas.
    public var ownerId: String
    public var doctorId: String
    /// Sin prefijo Dr./Dra.
    public var doctorName: String
    public var specialtyName: String
    public var patientName: String
    public var patientAge: Int
    /// `yyyy-MM-dd` — **nunca** `Date` en el dominio (§11.5).
    public var date: String
    /// `HH:mm` en 24 h.
    public var time: String
    public var status: AppointmentStatus
    /// Puede venir vacío.
    public var reason: String
    /// epoch en milisegundos.
    public var createdAt: Int64

    public init(id: String = UUID().uuidString,
                remoteId: String? = nil,
                ownerId: String,
                doctorId: String,
                doctorName: String,
                specialtyName: String,
                patientName: String,
                patientAge: Int,
                date: String,
                time: String,
                status: AppointmentStatus = .confirmed,
                reason: String = "",
                createdAt: Int64 = Int64(Date().timeIntervalSince1970 * 1000)) {
        self.id = id
        self.remoteId = remoteId
        self.ownerId = ownerId
        self.doctorId = doctorId
        self.doctorName = doctorName
        self.specialtyName = specialtyName
        self.patientName = patientName
        self.patientAge = patientAge
        self.date = date
        self.time = time
        self.status = status
        self.reason = reason
        self.createdAt = createdAt
    }

    /// §6.4 — «Cancelar cita» solo aparece en citas confirmadas o pendientes.
    public var sePuedeCancelar: Bool {
        status == .confirmed || status == .pending
    }

    /// §11.4 — `true` si la cita es de un día posterior a `hoy`.
    public func esFutura(hoy: String = DateISO.hoy()) -> Bool {
        AppointmentStatus.esFechaFutura(date, hoy: hoy)
    }

    /// Comparación canónica: fecha y hora ascendentes.
    public static func compararFechaYHora(_ a: Appointment, _ b: Appointment) -> Bool {
        let fa = a.date.trimmed, fb = b.date.trimmed
        if fa != fb { return fa < fb }
        let ha = a.time.trimmed, hb = b.time.trimmed
        if ha != hb { return ha < hb }
        return a.createdAt < b.createdAt
    }
}

// MARK: - §3.4 Doctor

public struct Doctor: Identifiable, Hashable, Sendable, Codable {
    public var id: String
    public var fullName: String
    public var specialtyId: String
    public var specialtyName: String
    public var bio: String
    public var rating: Double
    public var yearsExperience: Int
    public var age: Int
    public var consultationFee: Double
    public var hospital: String
    public var photoUrl: String?
    /// ★ La invitación: correo con el que el administrador lo da de alta.
    public var email: String
    /// ★ uid una vez reclamada la ficha (`""` mientras está pendiente).
    public var userId: String
    /// Lo completa el propio médico al entrar.
    public var phone: String

    public init(id: String,
                fullName: String,
                specialtyId: String = "",
                specialtyName: String = "",
                bio: String = "",
                rating: Double = 0,
                yearsExperience: Int = 0,
                age: Int = 0,
                consultationFee: Double = 0,
                hospital: String = "",
                photoUrl: String? = nil,
                email: String = "",
                userId: String = "",
                phone: String = "") {
        self.id = id
        self.fullName = fullName
        self.specialtyId = specialtyId
        self.specialtyName = specialtyName
        self.bio = bio
        self.rating = rating
        self.yearsExperience = yearsExperience
        self.age = age
        self.consultationFee = consultationFee
        self.hospital = hospital
        self.photoUrl = photoUrl
        self.email = email
        self.userId = userId
        self.phone = phone
    }

    /// `"Dr. "` o `"Dra. "` según la **última letra del primer nombre**.
    /// (María → Dra., Carlos → Dr., Andrea → Dra., Diego → Dr.)
    public var displayName: String {
        let primerToken = fullName.trimmed.split(separator: " ").first.map(String.init) ?? ""
        let terminacion = primerToken.lowercased().hasSuffix("a")
        return (terminacion ? "Dra. " : "Dr. ") + fullName.trimmed
    }

    /// Primera letra del primer token + primera letra del último, en mayúsculas.
    public var initials: String {
        let tokens = fullName.trimmed
            .split(separator: " ")
            .map(String.init)
            .filter { !$0.isEmpty }
        guard let primero = tokens.first, let ultimo = tokens.last else { return "?" }
        let uno = primero.first.map(String.init) ?? ""
        let dos = ultimo.first.map(String.init) ?? ""
        let resultado = (uno + dos).uppercased()
        return resultado.isEmpty ? "?" : resultado
    }

    /// Solo se exige el teléfono; la reseña es opcional a propósito.
    public var necesitaCompletarDatos: Bool {
        phone.trimmed.isEmpty
    }

    /// `true` si la ficha ya fue reclamada por una cuenta.
    public var isLinked: Bool {
        !userId.trimmed.isEmpty
    }

    /// Empareja la ficha con la cuenta que inicia sesión.
    ///
    /// ⚠️ BUG REAL CORREGIDO — «me registré como médico con el correo de mi ficha
    /// y la app me dejó como paciente».
    ///
    /// Antes esto era excluyente:
    ///
    ///     if isLinked { return userId == uid }        // ← cortaba aquí
    ///     … y solo si NO estaba vinculada comparaba el correo
    ///
    /// De modo que cualquier ficha que ya tuviera un `userId` escrito —aunque
    /// fuera un marcador viejo como `"111"`, o el uid de una cuenta de prueba—
    /// dejaba de coincidir por correo para siempre. El médico se quedaba como
    /// paciente aunque su correo estuviera en la ficha.
    ///
    /// Ahora el **uid manda** cuando coincide, y el **correo es el respaldo**
    /// (la cuenta de Authentication es única por correo, así que el respaldo no
    /// puede asignar una ficha a dos personas distintas).
    public func matchesAccount(uid: String, email: String?) -> Bool {
        let uidBuscado = uid.trimmed
        if isLinked, userId.trimmed == uidBuscado, !uidBuscado.isEmpty {
            return true
        }
        guard let correo = email, correo.hasContent, self.email.hasContent else {
            return false
        }
        return self.email.trimmed.caseInsensitiveCompare(correo.trimmed) == .orderedSame
    }

    /// Tarifa para mostrar: `45` en lugar de `45.0`.
    public var feeLabel: String {
        let entero = Int(exactly: consultationFee.rounded())
        if let entero { return "$\(entero)" }
        return String(format: "$%.2f", consultationFee)
    }

    /// «⭐ 4.8 · 15 años · Hospital Central Vitalis»
    public var metadataLine: String {
        let nota = String(format: "%.1f", rating)
        return "⭐ \(nota) · \(yearsExperience) años · \(hospital)"
    }
}

// MARK: - §3.5 Patient (expediente)

public struct Patient: Identifiable, Hashable, Sendable, Codable {
    public var id: String
    public var fullName: String
    public var email: String
    public var phone: String
    public var age: Int
    public var bloodType: String
    public var gender: String
    public var address: String
    public var insurance: String
    public var allergies: String
    public var chronicConditions: String
    public var emergencyContact: String
    public var heightCm: Double
    public var weightKg: Double
    public var createdAt: Int64

    /// Campos que **existían y no estaban vacíos** en el documento leído.
    /// Firestore omite campos vacíos; sin esta distinción no se puede diferenciar
    /// «el paciente no puso teléfono» de «el documento se guardó mal» (§9.3).
    public var camposPresentes: Set<String>

    public init(id: String,
                fullName: String = "",
                email: String = "",
                phone: String = "",
                age: Int = 0,
                bloodType: String = "",
                gender: String = "",
                address: String = "",
                insurance: String = "",
                allergies: String = "",
                chronicConditions: String = "",
                emergencyContact: String = "",
                heightCm: Double = 0,
                weightKg: Double = 0,
                createdAt: Int64 = 0,
                camposPresentes: Set<String> = []) {
        self.id = id
        self.fullName = fullName
        self.email = email
        self.phone = phone
        self.age = age
        self.bloodType = bloodType
        self.gender = gender
        self.address = address
        self.insurance = insurance
        self.allergies = allergies
        self.chronicConditions = chronicConditions
        self.emergencyContact = emergencyContact
        self.heightCm = heightCm
        self.weightKg = weightKg
        self.createdAt = createdAt
        self.camposPresentes = camposPresentes
    }

    /// IMC con 1 decimal. `heightCm <= 0` ⇒ 0.
    public var bmi: Double {
        guard heightCm > 0 else { return 0 }
        let metros = heightCm / 100
        let valor = weightKg / (metros * metros)
        return (valor * 10).rounded() / 10
    }

    /// `fullName` vacío **y** `phone` vacío **y** `age <= 0`.
    public var estaVacio: Bool {
        fullName.isBlank && phone.isBlank && age <= 0
    }

    /// ¿Este campo venía con contenido del documento remoto?
    public func tiene(_ campo: String) -> Bool {
        camposPresentes.contains(campo)
    }
}

// MARK: - §3.6 User (cuenta + expediente en sesión)

public struct User: Identifiable, Hashable, Sendable, Codable {
    public var id: String
    /// Nombre de pila.
    public var firstName: String
    public var lastName: String
    public var email: String
    public var phone: String
    public var age: Int
    public var bloodType: String
    public var insurance: String
    public var allergies: String
    /// Nunca `nil`: por defecto `.patient`.
    public var role: UserRole
    /// Vacío si no es médico.
    public var doctorId: String

    public init(id: String,
                firstName: String = "",
                lastName: String = "",
                email: String = "",
                phone: String = "",
                age: Int = 0,
                bloodType: String = "",
                insurance: String = "",
                allergies: String = "",
                role: UserRole = .patient,
                doctorId: String = "") {
        self.id = id
        self.firstName = firstName
        self.lastName = lastName
        self.email = email
        self.phone = phone
        self.age = age
        self.bloodType = bloodType
        self.insurance = insurance
        self.allergies = allergies
        self.role = role
        self.doctorId = doctorId
    }

    /// `"nombre apellidos"` recortando espacios; si falta uno devuelve el otro.
    public var fullName: String {
        let nombre = firstName.trimmed
        let apellidos = lastName.trimmed
        if nombre.isEmpty && apellidos.isEmpty { return "" }
        if nombre.isEmpty { return apellidos }
        if apellidos.isEmpty { return nombre }
        return "\(nombre) \(apellidos)"
    }

    public var initials: String {
        let tokens = fullName
            .split(separator: " ")
            .map(String.init)
            .filter { !$0.isEmpty }
        guard let primero = tokens.first, let ultimo = tokens.last else { return "?" }
        let uno = primero.first.map(String.init) ?? ""
        let dos = ultimo.first.map(String.init) ?? ""
        let resultado = (uno + dos).uppercased()
        return resultado.isEmpty ? "?" : resultado
    }

    public var esMedico: Bool { role == .doctor }
}

// MARK: - §3.7 Specialty y TimeSlot

public struct Specialty: Identifiable, Hashable, Sendable, Codable {
    public var id: String
    public var name: String
    public var iconEmoji: String
    public var description: String
    public var doctorCount: Int

    public init(id: String,
                name: String,
                iconEmoji: String = "",
                description: String = "",
                doctorCount: Int = 0) {
        self.id = id
        self.name = name
        self.iconEmoji = iconEmoji
        self.description = description
        self.doctorCount = doctorCount
    }
}

public struct TimeSlot: Identifiable, Hashable, Sendable, Codable {
    public var id: String
    public var doctorId: String
    /// `yyyy-MM-dd`
    public var date: String
    /// `HH:mm`
    public var time: String
    public var available: Bool

    public init(id: String, doctorId: String, date: String, time: String, available: Bool) {
        self.id = id
        self.doctorId = doctorId
        self.date = date
        self.time = time
        self.available = available
    }
}

// MARK: - Borradores de escritura

/// Alta de médico desde la app (rol administrador, §6.6).
public struct DoctorDraft: Sendable, Equatable {
    public var fullName: String
    public var email: String
    public var specialtyName: String
    public var hospital: String
    public var age: Int
    public var yearsExperience: Int
    public var consultationFee: Double
    public var bio: String

    public init(fullName: String,
                email: String,
                specialtyName: String,
                hospital: String = "",
                age: Int = 0,
                yearsExperience: Int = 0,
                consultationFee: Double = 0,
                bio: String = "") {
        self.fullName = fullName
        self.email = email
        self.specialtyName = specialtyName
        self.hospital = hospital
        self.age = age
        self.yearsExperience = yearsExperience
        self.consultationFee = consultationFee
        self.bio = bio
    }
}

/// Petición de registro del paciente.
public struct RegisterRequest: Sendable, Equatable {
    public var firstName: String
    public var lastName: String
    public var email: String
    public var password: String
    public var age: Int
    public var phone: String
    public var bloodType: String
    public var insurance: String
    public var allergies: String
    /// «Paciente» o «Médico» en el selector de la pantalla de registro.
    public var rolElegido: UserRole

    public init(firstName: String,
                lastName: String,
                email: String,
                password: String,
                age: Int = 0,
                phone: String = "",
                bloodType: String = "",
                insurance: String = "",
                allergies: String = "",
                rolElegido: UserRole = .patient) {
        self.firstName = firstName
        self.lastName = lastName
        self.email = email
        self.password = password
        self.age = age
        self.phone = phone
        self.bloodType = bloodType
        self.insurance = insurance
        self.allergies = allergies
        self.rolElegido = rolElegido
    }
}

/// Instantánea de la agenda diaria del médico (§6.5, §11.7).
public struct AgendaSnapshot: Sendable, Equatable {
    public var dia: String
    public var pendientes: [Appointment]
    public var atendidas: [Appointment]
    public var canceladas: [Appointment]
    /// Citas pendientes en fechas distintas al día consultado.
    public var pendientesEnOtrasFechas: [Appointment]
    /// `true` si los datos vienen del respaldo local (sin conexión).
    public var desdeRespaldoLocal: Bool

    public init(dia: String,
                pendientes: [Appointment] = [],
                atendidas: [Appointment] = [],
                canceladas: [Appointment] = [],
                pendientesEnOtrasFechas: [Appointment] = [],
                desdeRespaldoLocal: Bool = false) {
        self.dia = dia
        self.pendientes = pendientes
        self.atendidas = atendidas
        self.canceladas = canceladas
        self.pendientesEnOtrasFechas = pendientesEnOtrasFechas
        self.desdeRespaldoLocal = desdeRespaldoLocal
    }

    /// «N citas activas de M en total».
    public var activas: Int { pendientes.count }
    public var total: Int { pendientes.count + atendidas.count + canceladas.count }
}
