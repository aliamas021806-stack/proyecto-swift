//
//  FirebaseConfig.swift
//  CitasMedicasCore
//
//  §4 — La app funciona sin Firebase. Sin credenciales arranca en MODO DEMO.
//

import Foundation

public enum FirebaseConfig {

    /// Los valores llegan de un plist/xcconfig, nunca hardcodeados.
    /// En iOS, `Bundle.main.infoDictionary`; en tests, `ConfigSource.override`.
    public enum ConfigSource {
        /// Valores inyectados (app iOS desde Info.plist; tests desde aquí).
        public static var projectId: String = ""
        public static var apiKey: String = ""
        public static var appId: String = ""
        public static var databaseId: String = "(default)"
    }

    public static var projectId: String { ConfigSource.projectId.trimmed }
    public static var apiKey: String { ConfigSource.apiKey.trimmed }
    public static var appId: String { ConfigSource.appId.trimmed }
    public static var databaseId: String {
        let valor = ConfigSource.databaseId.trimmed
        return valor.isEmpty ? "(default)" : valor
    }

    public static var isEnabled: Bool {
        !projectId.isEmpty && !apiKey.isEmpty
    }

    /// La API key es **pública de cliente**; la seguridad real la ponen las reglas.
    public static var firestoreBaseURL: URL {
        URL(string: "https://firestore.googleapis.com/v1/projects/\(projectId)/databases/\(databaseId)/documents/")!
    }

    /// §4 — La consulta estructurada cuelga de la BASE, no de una colección.
    public static var runQueryURL: URL {
        URL(string: "https://firestore.googleapis.com/v1/projects/\(projectId)/databases/\(databaseId)/documents:runQuery")!
    }

    public static let authBaseURL = URL(string: "https://identitytoolkit.googleapis.com/v1/")!
    public static let secureTokenURL = URL(string: "https://securetoken.googleapis.com/v1/token")!

    /// «Firebase (citas-medicas-e19ca)» / «Mock».
    public static var describeMode: String {
        isEnabled ? "Firebase (\(projectId))" : "Mock"
    }

    /// Texto del chip del Perfil (§6.7).
    public static var describeModeLabel: String {
        isEnabled ? "Conectado a Firebase (\(projectId))" : "Datos de prueba (sin base de datos)"
    }

    /// Permite inyectar credenciales en tests o desde la app.
    public static func configure(projectId: String,
                                 apiKey: String,
                                 appId: String = "",
                                 databaseId: String = "(default)") {
        ConfigSource.projectId = projectId
        ConfigSource.apiKey = apiKey
        ConfigSource.appId = appId
        ConfigSource.databaseId = databaseId
    }

    public static func reset() {
        ConfigSource.projectId = ""
        ConfigSource.apiKey = ""
        ConfigSource.appId = ""
        ConfigSource.databaseId = "(default)"
    }
}
