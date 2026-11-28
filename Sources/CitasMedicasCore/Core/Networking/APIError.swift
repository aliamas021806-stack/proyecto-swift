//
//  APIError.swift
//  CitasMedicasCore
//
//  §5.1 y §10 — Nunca mostrar el código crudo al usuario.
//

import Foundation

public enum APIError: Error, Equatable, Sendable {
    /// Código de Firebase Auth sin traducir (se traduce en `mensaje`).
    case auth(String)
    /// HTTP con cuerpo de error de Firestore.
    case firestore(status: Int, message: String?)
    /// Fallo de red / timeout.
    case red
    /// Cuerpo ilegible.
    case decodificacion
    /// Sin permisos sobre el documento.
    case permisos
    /// URL mal construida (bug de programación, nunca silencioso).
    case urlInvalida

    // MARK: - Traducción a español

    public var mensaje: String {
        switch self {
        case .auth(let codigo):
            return APIError.traducirAuth(codigo)
        case .firestore(let status, let message):
            return APIError.traducirFirestore(status: status, message: message)
        case .red:
            return "No se pudo conectar. Revisa tu conexión a internet"
        case .decodificacion:
            return "La respuesta del servidor no se pudo interpretar"
        case .permisos:
            return "Las Reglas de seguridad de Firestore bloquean la lectura."
        case .urlInvalida:
            return "No se pudo preparar la petición al servidor"
        }
    }

    public static func traducirAuth(_ codigo: String) -> String {
        let limpio = codigo.uppercased()
        switch limpiarCodigoFirebase(limpio) {
        case "EMAIL_NOT_FOUND":
            return "No hay ninguna cuenta con ese correo"
        case "INVALID_PASSWORD":
            return "La contraseña no es correcta"
        case "INVALID_LOGIN_CREDENTIALS":
            return "Correo o contraseña incorrectos"
        case "EMAIL_EXISTS":
            return "Ya existe una cuenta con ese correo"
        case "WEAK_PASSWORD":
            return "La contraseña debe tener al menos 6 caracteres"
        case "INVALID_EMAIL":
            return "El correo no tiene un formato válido"
        case "TOO_MANY_ATTEMPTS_TRY_LATER":
            return "Demasiados intentos. Espera un momento e inténtalo de nuevo"
        case "OPERATION_NOT_ALLOWED":
            return "El inicio de sesión con correo no está activado en Firebase"
        case "API_KEY_INVALID", "CONFIGURATION_NOT_FOUND", "PROJECT_NOT_FOUND":
            return "La clave de Firebase no es válida para este proyecto"
        case "MISSING_PASSWORD", "INVALID_PASSWORD_EMPTY":
            return "Escribe tu contraseña"
        default:
            return "No se pudo completar la operación. Inténtalo de nuevo"
        }
    }

    /// Firebase a veces manda `"[AUTH_ERROR]: EMAIL_NOT_FOUND : ..."`; nos quedamos
    /// con el identificador en mayúsculas con guiones bajos.
    private static func limpiarCodigoFirebase(_ codigo: String) -> String {
        if let rango = codigo.range(of: "[A-Z_]+", options: .regularExpression) {
            return String(codigo[rango])
        }
        return codigo
    }

    public static func traducirFirestore(status: Int, message: String?) -> String {
        let texto = (message ?? "").uppercased()

        if texto.contains("PERMISSION_DENIED") || status == 403 {
            return "Las Reglas de seguridad de Firestore bloquean la lectura."
        }
        if texto.contains("NOT_FOUND") || status == 404 {
            if texto.contains("DATABASE") {
                return "La base de datos de Firestore no está creada en este proyecto."
            }
            return "La colección no existe en Firestore"
        }
        if texto.contains("API_KEY_INVALID") || texto.contains("API KEY NOT VALID") {
            return "La clave de Firebase no es válida para este proyecto"
        }
        if texto.contains("FAILED_PRECONDITION") || texto.contains("INDEX") {
            return "La consulta necesita un índice en Firestore"
        }
        if status == 400 {
            return "La consulta enviada a Firestore no es válida"
        }
        if status == 401 {
            return "La sesión ha caducado. Vuelve a iniciar sesión"
        }
        if status >= 500 {
            return "Firestore no está disponible en este momento"
        }
        return "No se pudo leer la información desde el servidor"
    }

    /// Solo estos códigos indican un **problema de configuración** (degradación
    /// segura a validación local, §5.1). Nunca contraseña incorrecta ni red.
    public static func esProblemaDeConfiguracion(_ codigo: String) -> Bool {
        let limpio = limpiarCodigoFirebase(codigo.uppercased())
        let permitidos = ["OPERATION_NOT_ALLOWED",
                          "API_KEY_INVALID",
                          "CONFIGURATION_NOT_FOUND",
                          "PROJECT_NOT_FOUND",
                          "APP_NOT_AUTHORIZED"]
        return permitidos.contains(limpio)
    }
}
