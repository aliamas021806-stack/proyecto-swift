//
//  AuthValidator.swift
//  CitasMedicasCore
//
//  §6.1 — Límites exactos y mensajes literales en español.
//

import Foundation

public enum AuthValidator {

    public static let minPasswordLength = 4      // 4 en el validador; Firebase exige 6 → mensaje propio
    public static let minAge = 1
    public static let maxAge = 120
    public static let minNameLength = 3
    public static let minPhoneDigits = 7

    // MARK: - Correo

    /// Contiene `@` y un `.` en el dominio.
    public static func isValidEmail(_ email: String) -> Bool {
        let valor = email.trimmed
        guard !valor.isEmpty else { return false }
        let partes = valor.split(separator: "@", omittingEmptySubsequences: false)
        guard partes.count == 2 else { return false }
        let usuario = String(partes[0])
        let dominio = String(partes[1])
        guard !usuario.isEmpty, !dominio.isEmpty else { return false }
        guard dominio.contains(".") else { return false }
        guard !dominio.hasPrefix("."), !dominio.hasSuffix(".") else { return false }
        return true
    }

    public static func validateEmail(_ email: String) -> String? {
        isValidEmail(email) ? nil : "El correo no tiene un formato válido"
    }

    // MARK: - Contraseña

    public static func isValidPassword(_ password: String) -> Bool {
        password.count >= minPasswordLength
    }

    public static func validatePassword(_ password: String) -> String? {
        isValidPassword(password)
            ? nil
            : "La contraseña debe tener al menos \(minPasswordLength) caracteres"
    }

    // MARK: - Edad

    public static func isValidAge(_ age: Int) -> Bool {
        (minAge...maxAge).contains(age)
    }

    public static func validateAge(_ age: Int) -> String? {
        isValidAge(age) ? nil : "Ingresa una edad válida (entre \(minAge) y \(maxAge) años)"
    }

    // MARK: - Nombre

    public static func isValidName(_ name: String) -> Bool {
        name.trimmed.count >= minNameLength
    }

    public static func validateName(_ name: String) -> String? {
        isValidName(name) ? nil : "Ingresa tu nombre completo"
    }

    // MARK: - Teléfono

    public static func isValidPhone(_ phone: String) -> Bool {
        phone.filter(\.isNumber).count >= minPhoneDigits
    }

    public static func validatePhone(_ phone: String) -> String? {
        isValidPhone(phone) ? nil : "Ingresa un teléfono de contacto válido"
    }

    // MARK: - Formularios completos

    /// Validación del formulario de login.
    public static func validateLogin(email: String, password: String) -> String? {
        if let error = validateEmail(email) { return error }
        if password.isEmpty { return "Escribe tu contraseña" }
        return nil
    }

    /// Validación del formulario de registro (paciente o médico).
    public static func validateRegister(_ request: RegisterRequest) -> String? {
        if let error = validateName(request.firstName) { return error }
        if request.lastName.trimmed.isEmpty { return "Ingresa tus apellidos" }
        if let error = validateAge(request.age) { return error }
        if let error = validatePhone(request.phone) { return error }
        if let error = validateEmail(request.email) { return error }
        if let error = validatePassword(request.password) { return error }
        return nil
    }
}
