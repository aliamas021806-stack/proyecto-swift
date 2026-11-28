//
//  SessionStore.swift
//  CitasMedicasCore
//
//  §9.1 + §9.2 — Persistencia de sesión en UserDefaults (no sensible).
//  Implementado sobre un protocolo `KeyValueStore` para poder testearlo sin
//  tocar el disco y para que la app use `UserDefaults` (o un doble en tests).
//
//  REGLA DE ORO: un valor vacío NUNCA sobrescribe uno existente.
//

import Foundation

/// Abstracción mínima de almacén clave-valor (UserDefaults en la app).
public protocol KeyValueStore: AnyObject {
    func string(forKey key: String) -> String?
    func integer(forKey key: String) -> Int
    func bool(forKey key: String) -> Bool
    func set(_ value: Any?, forKey key: String)
    func removeObject(forKey key: String)
    func data(forKey key: String) -> Data?
}

#if canImport(Darwin)
/// En iOS la app persiste de verdad en `UserDefaults`.
extension UserDefaults: KeyValueStore {
    public func string(forKey key: String) -> String? { object(forKey: key) as? String }
    public func set(_ value: Any?, forKey key: String) { setValue(value, forKey: key) }
    public func data(forKey key: String) -> Data? { object(forKey: key) as? Data }
}
#endif

/// Almacén en memoria para tests.
public final class InMemoryKeyValueStore: KeyValueStore, @unchecked Sendable {
    private var storage: [String: Any] = [:]
    public init() {}
    public func string(forKey key: String) -> String? { storage[key] as? String }
    public func integer(forKey key: String) -> Int { storage[key] as? Int ?? 0 }
    public func bool(forKey key: String) -> Bool { storage[key] as? Bool ?? false }
    public func set(_ value: Any?, forKey key: String) {
        if let value { storage[key] = value } else { storage.removeValue(forKey: key) }
    }
    public func removeObject(forKey key: String) { storage.removeValue(forKey: key) }
    public func data(forKey key: String) -> Data? { storage[key] as? Data }
    public func contains(_ key: String) -> Bool { storage[key] != nil }
    public func wipe() { storage.removeAll() }
}

public final class SessionStore: @unchecked Sendable {

    public enum Keys {
        public static let loggedIn = "isLoggedIn"
        public static let id = "userId"
        public static let name = "userName"
        public static let lastName = "userLastName"
        public static let email = "userEmail"
        public static let phone = "userPhone"
        public static let age = "userAge"
        public static let bloodType = "userBloodType"
        public static let insurance = "userInsurance"
        public static let allergies = "userAllergies"
        public static let role = "role"
        public static let doctorId = "doctorId"
    }

    private let defaults: KeyValueStore

    #if canImport(Darwin)
    public init(defaults: KeyValueStore = UserDefaults.standard) {
        self.defaults = defaults
    }
    #else
    /// En plataformas sin `UserDefaults` la app siempre inyecta el almacén.
    public init(defaults: KeyValueStore) {
        self.defaults = defaults
    }
    #endif

    // MARK: - Lectura

    public var isLoggedIn: Bool { defaults.bool(forKey: Keys.loggedIn) }
    public var userId: String { defaults.string(forKey: Keys.id) ?? "" }
    public var email: String { defaults.string(forKey: Keys.email) ?? "" }
    public var role: UserRole { UserRole(fromFirestore: defaults.string(forKey: Keys.role)) }
    public var doctorId: String { defaults.string(forKey: Keys.doctorId) ?? "" }

    /// Reconstruye el `User` de la sesión (sin contraseña, que nunca se guarda).
    public var currentUser: User? {
        guard isLoggedIn, userId.hasContent else { return nil }
        return User(id: userId,
                    firstName: defaults.string(forKey: Keys.name) ?? "",
                    lastName: defaults.string(forKey: Keys.lastName) ?? "",
                    email: email,
                    phone: defaults.string(forKey: Keys.phone) ?? "",
                    age: defaults.integer(forKey: Keys.age),
                    bloodType: defaults.string(forKey: Keys.bloodType) ?? "",
                    insurance: defaults.string(forKey: Keys.insurance) ?? "",
                    allergies: defaults.string(forKey: Keys.allergies) ?? "",
                    role: role,
                    doctorId: doctorId)
    }

    // MARK: - §9.2 Escritura segura

    /// Guarda la sesión **sin destruir datos**: escribe identidad siempre, y el
    /// resto solo cuando llega con contenido.
    public func saveSession(_ user: User) {
        let previo = currentUser

        defaults.set(true, forKey: Keys.loggedIn)
        defaults.set(user.id, forKey: Keys.id)
        defaults.set(user.email, forKey: Keys.email)          // identidad: siempre

        // Nombre y apellidos: solo si llegan con contenido.
        if user.firstName.hasContent {
            defaults.set(user.firstName.trimmed, forKey: Keys.name)
            defaults.set(user.lastName.trimmed, forKey: Keys.lastName)
        } else if previo == nil {
            defaults.set(user.firstName, forKey: Keys.name)
        }

        writeIfPresent(user.phone, Keys.phone)
        writeIfPresent(user.bloodType, Keys.bloodType)
        writeIfPresent(user.insurance, Keys.insurance)
        writeIfPresent(user.allergies, Keys.allergies)

        if user.age > 0 || previo == nil {
            defaults.set(user.age, forKey: Keys.age)
        }

        defaults.set(user.role.rawValue, forKey: Keys.role)
        defaults.set(user.doctorId, forKey: Keys.doctorId)
    }

    /// La clave: `guard let v, !v.isBlank else { return }`.
    private func writeIfPresent(_ value: String?, _ key: String) {
        guard let v = value?.trimmed, !v.isEmpty else { return }
        defaults.set(v, forKey: key)
    }

    // MARK: - Expediente y ficha de médico (misma regla)

    /// Aplica el expediente del paciente a la sesión, sin borrar con vacíos.
    public func aplicarExpediente(_ patient: Patient) {
        guard isLoggedIn else { return }
        if patient.fullName.hasContent {
            // Se reparte en nombre + apellidos solo si la sesión no los tiene.
            if (defaults.string(forKey: Keys.name) ?? "").isBlank {
                let tokens = patient.fullName.trimmed.split(separator: " ").map(String.init)
                if let primero = tokens.first {
                    defaults.set(primero, forKey: Keys.name)
                    let resto = tokens.dropFirst().joined(separator: " ")
                    if resto.hasContent { defaults.set(resto, forKey: Keys.lastName) }
                }
            }
        }
        writeIfPresent(patient.email, Keys.email)
        writeIfPresent(patient.phone, Keys.phone)
        writeIfPresent(patient.bloodType, Keys.bloodType)
        writeIfPresent(patient.insurance, Keys.insurance)
        writeIfPresent(patient.allergies, Keys.allergies)
        if patient.age > 0 { defaults.set(patient.age, forKey: Keys.age) }
    }

    /// Vincula la ficha del médico a la sesión, sin borrar con vacíos.
    public func aplicarFichaDeMedico(_ doctor: Doctor) {
        guard isLoggedIn else { return }
        writeIfPresent(doctor.phone, Keys.phone)
        writeIfPresent(doctor.id, Keys.doctorId)
        if doctor.fullName.hasContent {
            let tokens = doctor.fullName.trimmed.split(separator: " ").map(String.init)
            if let primero = tokens.first {
                defaults.set(primero, forKey: Keys.name)
                let resto = tokens.dropFirst().joined(separator: " ")
                if resto.hasContent { defaults.set(resto, forKey: Keys.lastName) }
            }
        }
    }

    /// Actualiza el rol sin permitir que llegue vacío (⇒ seguiría `.patient`).
    public func updateRole(_ nuevo: UserRole, doctorId nuevoDoctorId: String? = nil) {
        guard isLoggedIn else { return }
        defaults.set(nuevo.rawValue, forKey: Keys.role)
        if let nuevoDoctorId, nuevoDoctorId.hasContent {
            defaults.set(nuevoDoctorId, forKey: Keys.doctorId)
        }
    }

    // MARK: - Cierre de sesión

    /// Borra **todo** lo guardado (el Keychain lo limpia la app aparte).
    public func clear() {
        for key in [Keys.loggedIn, Keys.id, Keys.name, Keys.lastName, Keys.email,
                    Keys.phone, Keys.age, Keys.bloodType, Keys.insurance,
                    Keys.allergies, Keys.role, Keys.doctorId] {
            defaults.removeObject(forKey: key)
        }
    }
}
