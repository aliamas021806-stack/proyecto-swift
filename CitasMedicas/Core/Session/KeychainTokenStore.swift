//
//  TokenStore.swift
//  §5.1 / §9.1 — Tokens en Keychain, nunca en UserDefaults.
//  Margen de seguridad: renovar si caduca en menos de 60 s.
//

import Foundation
import Security
import CitasMedicasCore

final class KeychainTokenStore: TokenProviding, @unchecked Sendable {

    private enum Keys {
        static let service = "com.example.CitasMedicas.tokens"
        static let idToken = "idToken"
        static let refreshToken = "refreshToken"
        static let expiry = "tokenExpiry"
    }

    /// Margen de seguridad de 60 s (§5.1).
    private let margen: TimeInterval = 60

    /// Referencia mutable al servicio de refresh (se fija en `conectar`, porque
    /// `IdentityToolkitService` recibe a su vez este store: dependencia circular).
    private var identityToolkitRef: IdentityToolkitService?

    init(identityToolkit: IdentityToolkitService? = nil) {
        self.identityToolkitRef = identityToolkit
    }

    /// Conecta el servicio de renovación **después** de crearlo (§5.1).
    func conectar(identityToolkit: IdentityToolkitService) {
        self.identityToolkitRef = identityToolkit
    }

    // MARK: - Keychain

    private func read(_ clave: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Keys.service,
            kSecAttrAccount as String: clave,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private func write(_ valor: String, _ clave: String) {
        let borrado: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Keys.service,
            kSecAttrAccount as String: clave
        ]
        SecItemDelete(borrado as CFDictionary)

        let atributos: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Keys.service,
            kSecAttrAccount as String: clave,
            kSecValueData as String: Data(valor.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        SecItemAdd(atributos as CFDictionary, nil)
    }

    private func borrarTodo() {
        let borrado: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Keys.service
        ]
        SecItemDelete(borrado as CFDictionary)
    }

    // MARK: - TokenProviding

    func currentToken() async -> String? {
        guard let token = read(Keys.idToken) else { return nil }
        let caduca = TimeInterval(read(Keys.expiry) ?? "0") ?? 0
        let ahora = Date().timeIntervalSince1970
        if caduca == 0 || ahora < caduca - margen {
            return token
        }
        // Caducado (o a punto de): se renueva con el refreshToken.
        return await forceRefresh()
    }

    /// Pide token nuevo **aunque parezca vigente** (Firestore devolvió 401/403
    /// y el reloj del dispositivo pudo adelantarse).
    func forceRefresh() async -> String? {
        guard let refresh = read(Keys.refreshToken), !refresh.isEmpty,
              let service = identityToolkitRef else { return nil }
        guard let credenciales = try? await service.refresh(refreshToken: refresh) else {
            // La petición saldrá anónima y deciden las reglas del servidor.
            return nil
        }
        return credenciales.idToken
    }

    func save(idToken: String?, refreshToken: String?, expiresIn: TimeInterval?) {
        if let idToken, !idToken.isEmpty { write(idToken, Keys.idToken) }
        if let refreshToken, !refreshToken.isEmpty { write(refreshToken, Keys.refreshToken) }
        if let expiresIn {
            let caduca = Date().timeIntervalSince1970 + expiresIn
            write(String(caduca), Keys.expiry)
        }
    }

    func clear() {
        borrarTodo()
    }
}
