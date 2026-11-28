//
//  IdentityToolkitService.swift
//  CitasMedicasCore
//
//  §5.1 — Autenticación por REST puro. CERO SDK de Firebase.
//

import Foundation

public final class IdentityToolkitService: @unchecked Sendable {

    private let client: HTTPClient
    private let apiKey: String
    private let authBaseURL: URL
    private let secureTokenURL: URL
    private let tokenStore: TokenProviding?

    public init(client: HTTPClient = URLSessionHTTPClient(),
                apiKey: String = FirebaseConfig.apiKey,
                authBaseURL: URL = FirebaseConfig.authBaseURL,
                secureTokenURL: URL = FirebaseConfig.secureTokenURL,
                tokenStore: TokenProviding? = nil) {
        self.client = client
        self.apiKey = apiKey
        self.authBaseURL = authBaseURL
        self.secureTokenURL = secureTokenURL
        self.tokenStore = tokenStore
    }

    // MARK: - Login

    public struct Credenciales: Sendable {
        public let uid: String
        public let email: String
        public let idToken: String
        public let refreshToken: String
        public let expiresIn: TimeInterval
    }

    public func signIn(email: String, password: String) async throws -> Credenciales {
        try await autenticar(ruta: "accounts:signInWithPassword",
                             email: email,
                             password: password,
                             metodo: .post,
                             cuerpoExtra: nil)
    }

    public func signUp(email: String, password: String) async throws -> Credenciales {
        try await autenticar(ruta: "accounts:signUp",
                             email: email,
                             password: password,
                             metodo: .post,
                             cuerpoExtra: nil)
    }

    private func autenticar(ruta: String,
                            email: String,
                            password: String,
                            metodo: HTTPMethod,
                            cuerpoExtra: [String: String]?) async throws -> Credenciales {

        guard !apiKey.isEmpty else {
            // Sin credenciales la app está en modo demo: la capa superior usa Mock.
            throw APIError.auth("API_KEY_INVALID")
        }

        let urlString = authBaseURL.absoluteString + ruta + "?key=" + apiKey
        guard let url = URL(string: urlString) else { throw APIError.urlInvalida }

        var cuerpo: [String: Any] = [
            "email": email.trimmed,
            "password": password,
            "returnSecureToken": true
        ]
        if let cuerpoExtra { cuerpoExtra.forEach { cuerpo[$0.key] = $0.value } }

        let data = try JSONSerialization.data(withJSONObject: cuerpo)
        let request = RequestFactory.make(url: url, method: metodo, body: data)
        let respuesta = try await client.send(request)

        let decoded: AuthResponse
        do {
            decoded = try RequestFactory.decoder.decode(AuthResponse.self, from: respuesta.data)
        } catch {
            if !respuesta.isSuccess { throw APIError.red }
            throw APIError.decodificacion
        }

        // Firebase devuelve 400 con `error.message` = "EMAIL_NOT_FOUND : ...".
        if let error = decoded.error, !respuesta.isSuccess {
            throw APIError.auth(error.codeString)
        }
        if !respuesta.isSuccess {
            throw APIError.auth("DESCONOCIDO")
        }

        guard let uid = decoded.localId, let idToken = decoded.idToken else {
            throw APIError.decodificacion
        }

        let segundos = TimeInterval(decoded.expiresIn ?? "3600") ?? 3600
        tokenStore?.save(idToken: idToken,
                         refreshToken: decoded.refreshToken,
                         expiresIn: segundos)

        return Credenciales(uid: uid,
                            email: decoded.email ?? email.trimmed,
                            idToken: idToken,
                            refreshToken: decoded.refreshToken ?? "",
                            expiresIn: segundos)
    }

    // MARK: - Renovación (§5.1)

    public func refresh(refreshToken: String) async throws -> Credenciales {
        guard !apiKey.isEmpty else { throw APIError.auth("API_KEY_INVALID") }
        let urlString = secureTokenURL.absoluteString + "?key=" + apiKey
        guard let url = URL(string: urlString) else { throw APIError.urlInvalida }

        let data = RequestFactory.form([
            ("grant_type", "refresh_token"),
            ("refresh_token", refreshToken)
        ])
        var request = RequestFactory.make(url: url, method: .post, body: data)
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let respuesta = try await client.send(request)
        let decoded: RefreshTokenResponse
        do {
            decoded = try RequestFactory.decoder.decode(RefreshTokenResponse.self, from: respuesta.data)
        } catch {
            throw APIError.decodificacion
        }
        if let error = decoded.error {
            throw APIError.auth(error.codeString)
        }
        guard let idToken = decoded.idToken else { throw APIError.decodificacion }

        let segundos = TimeInterval(decoded.expiresIn ?? "3600") ?? 3600
        tokenStore?.save(idToken: idToken,
                         refreshToken: decoded.refreshToken ?? refreshToken,
                         expiresIn: segundos)

        return Credenciales(uid: "",
                            email: "",
                            idToken: idToken,
                            refreshToken: decoded.refreshToken ?? refreshToken,
                            expiresIn: segundos)
    }
}
