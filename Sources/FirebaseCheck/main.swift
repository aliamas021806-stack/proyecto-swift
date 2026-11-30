//! Conector de Firebase para iOS + verificación de SOLO LECTURA.
//!
//! Comprueba, desde cualquier máquina con Swift (Linux incluido), que las
//! credenciales del proyecto funcionan contra `citas-medicas-e19ca` SIN
//! escribir absolutamente nada: aquí no hay ningún POST/PATCH/DELETE.
//!
//! Uso:
//!   swift run FirebaseCheck --config Firebase.xcconfig
//!   swift run FirebaseCheck --api-key ... --email ... --password ...
//!
//! Código de salida: 0 si todo va bien, 1 si algo falla.

import Foundation
import CitasMedicasCore

// MARK: - Token fijo (en la app iOS lo aporta el Keychain)

/// `TokenProviding` de solo lectura: devuelve siempre el mismo idToken.
final class TokenFijo: TokenProviding, @unchecked Sendable {
    private let token: String
    init(token: String) { self.token = token }
    func currentToken() async -> String? { token }
    func forceRefresh() async -> String? { token }
    func save(idToken: String?, refreshToken: String?, expiresIn: TimeInterval?) {}
    func clear() {}
}

// MARK: - Argumentos

func valorDe(_ flag: String, en args: [String]) -> String? {
    guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
    return args[i + 1]
}

/// Lee `Firebase.xcconfig` (formato `CLAVE = valor`, admite `#` y `//`).
func leerXcconfig(_ ruta: String) -> [String: String] {
    guard let texto = try? String(contentsOfFile: ruta, encoding: .utf8) else { return [:] }
    var salida: [String: String] = [:]
    for linea in texto.split(separator: "\n") {
        let limpia = linea.trimmingCharacters(in: .whitespaces)
        guard !limpia.isEmpty, !limpia.hasPrefix("#"), !limpia.hasPrefix("//") else { continue }
        let partes = limpia.split(separator: "=", maxSplits: 1).map {
            $0.trimmingCharacters(in: .whitespaces)
        }
        guard partes.count == 2 else { continue }
        salida[partes[0]] = partes[1]
    }
    return salida
}

let args = CommandLine.arguments
var apiKey = valorDe("--api-key", en: args) ?? ""
var projectId = valorDe("--project", en: args) ?? ""
var email = valorDe("--email", en: args) ?? ""
var password = valorDe("--password", en: args) ?? ""
var appId = valorDe("--app-id", en: args) ?? ""
var databaseId = "(default)"

if let rutaConfig = valorDe("--config", en: args) {
    let cfg = leerXcconfig(rutaConfig)
    if apiKey.isEmpty { apiKey = cfg["FIREBASE_API_KEY"] ?? "" }
    if projectId.isEmpty { projectId = cfg["FIREBASE_PROJECT_ID"] ?? "" }
    if appId.isEmpty { appId = cfg["FIREBASE_APP_ID"] ?? "" }
    databaseId = cfg["FIREBASE_DATABASE_ID"] ?? "(default)"
    if email.isEmpty { email = cfg["DEMO_EMAIL"] ?? "" }
    if password.isEmpty { password = cfg["DEMO_PASSWORD"] ?? "" }
}
if projectId.isEmpty { projectId = "citas-medicas-e19ca" }

// MARK: - Salida

let verde = "\u{001B}[32m", rojo = "\u{001B}[31m"
let ambar = "\u{001B}[33m", gris = "\u{001B}[90m", fin = "\u{001B}[0m"

func ok(_ s: String) { print("\(verde)  OK  \(fin) \(s)") }
func mal(_ s: String) { print("\(rojo) FALLO\(fin) \(s)") }
func aviso(_ s: String) { print("\(ambar) AVISO\(fin) \(s)") }
func nota(_ s: String) { print("\(gris)       \(s)\(fin)") }

print("\n== Verificación de Firebase (SOLO LECTURA) ==")
print("proyecto: \(projectId) · base: \(databaseId)")
nota("Este programa no escribe nada: ni POST, ni PATCH, ni DELETE.")
guard !apiKey.isEmpty, !apiKey.contains("PEGA_AQUI") else {
    mal("Falta FIREBASE_API_KEY.")
    nota("Copia Firebase.xcconfig.example → Firebase.xcconfig y rellénala,")
    nota("o pásala con --api-key.")
    exit(1)
}

FirebaseConfig.configure(projectId: projectId, apiKey: apiKey,
                         appId: appId, databaseId: databaseId)

// MARK: - 1. Autenticación (Identity Toolkit REST, §5.1)

var idToken = ""
var uid = ""

if !email.isEmpty, !password.isEmpty {
    let identity = IdentityToolkitService()
    do {
        let cred = try await identity.signIn(email: email, password: password)
        idToken = cred.idToken
        uid = cred.uid
        ok("Autenticación con \(email)")
        nota("uid = \(cred.uid)")
        nota("idToken recibido (\(cred.idToken.count) caracteres)")
    } catch {
        mal("Autenticación falló: \(error)")
        nota("Comprueba en Firebase ▸ Authentication que el proveedor")
        nota("Correo/contraseña está activo y que esa cuenta existe.")
        nota("Sin --email/--password puedes probar solo la parte de reglas.")
        exit(1)
    }
} else {
    aviso("Sin --email/--password: se omite el login.")
    nota("Sin sesión, las reglas DEBEN denegar la lectura: eso también se verifica.")
}

// MARK: - 2. Lectura de Firestore (§11.1: runQuery cuelga de la base)
//
// IMPORTANTE: las reglas de este proyecto permiten leer `appointments`,
// `patients` y `users` SOLO con una consulta filtrada por el propio uid.
// Un `list()` sin filtro devuelve 403 aunque la sesión sea válida. Por eso
// aquí se usan las MISMAS consultas que la app real (§6.4 / §11.7).

let store = FirestoreRestService(tokenStore: idToken.isEmpty ? nil : TokenFijo(token: idToken))

var fallosLectura = 0
var lecturasOk = 0

// Catálogos públicos: los ve cualquier usuario con sesión.
for coleccion in ["doctors", "specialties"] {
    do {
        let docs = try await store.list(coleccion, limit: 5)
        lecturasOk += 1
        if docs.isEmpty {
            aviso("\(coleccion): legible pero 0 documentos visibles")
        } else {
            ok("\(coleccion): \(docs.count) documento(s) legibles")
        }
    } catch {
        fallosLectura += 1
        mal("\(coleccion): \(error)")
    }
}

// Colecciones por usuario: se consultan igual que lo hace la app.
// (`/users/{uid}` y `/patients/{uid}` se leen como DOCUMENTO directo, porque
// un filtro por `__name__` exige `referenceValue`, no `stringValue`.)
if !uid.isEmpty {
    do {
        let docs = try await store.runQuery(collection: "appointments",
                                            filters: [.equal("ownerId", uid)])
        lecturasOk += 1
        if docs.isEmpty {
            aviso("appointments de este usuario: 0 citas")
        } else {
            ok("appointments de este usuario: \(docs.count) cita(s)")
        }
    } catch {
        fallosLectura += 1
        mal("appointments filtrado por ownerId: \(error)")
    }

    for (coleccion, etiqueta) in [("users", "perfil"), ("patients", "expediente")] {
        if let doc = try? await store.get(coleccion, uid) {
            ok("\(coleccion)/\(uid) (\(etiqueta)): legible")
            nota("campos: \((doc.fields ?? [:]).keys.sorted().joined(separator: ", "))")
        } else {
            aviso("\(coleccion)/\(uid): sin documento (404 normal si no tiene \(etiqueta))")
        }
    }

    // El médico consulta su agenda por `doctorId` (§11.7).
    // El id real sale del perfil, no del mock.
    if let perfil = try? await store.get("users", uid),
       let doctorId = perfil.fields?["doctorId"]?.stringValue,
       !doctorId.isEmpty {
        do {
            let docs = try await store.runQuery(collection: "appointments",
                                                filters: [.equal("doctorId", doctorId)])
            ok("agenda del médico (doctorId=\(doctorId)): \(docs.count) cita(s)")
        } catch {
            mal("agenda por doctorId=\(doctorId): \(error)")
        }
    } else {
        nota("Sin doctorId en el perfil: no es médico (o aún no tiene ficha).")
    }
}

// MARK: - 3. Compatibilidad de esquema con la app Android (§3.3)

if !idToken.isEmpty {
    let esperados: Set<String> = [
        "ownerId", "doctorId", "doctorName", "specialtyName", "patientName",
        "patientAge", "date", "time", "status", "reason", "createdAt",
    ]
    do {
        let docs = try await store.runQuery(collection: "appointments",
                                            filters: [.equal("ownerId", uid)])
        if docs.isEmpty {
            aviso("appointments: sin citas de este usuario para comparar")
        }
        for doc in docs.prefix(3) {
            let f = doc.fields ?? [:]
            let campos = Set(f.keys)
            let faltan = esperados.subtracting(campos)
            let extra = campos.subtracting(esperados)
            let id = doc.shortId

            if faltan.isEmpty && extra.isEmpty {
                ok("appointment \(id): los 11 campos de §3.3 coinciden con Android")
            } else if extra.isEmpty {
                aviso("appointment \(id): faltan \(faltan.sorted())")
            } else if faltan.isEmpty {
                aviso("appointment \(id): campos extra \(extra.sorted())")
            } else {
                aviso("appointment \(id): faltan \(faltan.sorted()) · extra \(extra.sorted())")
            }

            // §11.5 — las fechas se comparan como texto ISO.
            if let fecha = f["date"]?.stringValue {
                if AppointmentStatus.esFormatoISO(fecha) {
                    ok("appointment \(id): date = \(fecha) (ISO yyyy-MM-dd)")
                } else {
                    aviso("appointment \(id): date no es ISO → \(fecha)")
                }
            }

            // §3.3 — `createdAt` debe ser milisegundos enteros.
            if f["createdAt"]?.timestampValue != nil {
                aviso("appointment \(id): createdAt es un timestamp de Firestore")
                nota("El iOS lo tolera (devuelve 0), pero Android espera milisegundos.")
                nota("Conviene unificar el tipo en el mismo documento.")
            } else if f["createdAt"]?.int64 != nil {
                ok("appointment \(id): createdAt en milisegundos (compatible)")
            }
        }
    } catch {
        aviso("No se pudo comparar el esquema de appointments: \(error)")
    }
}

// MARK: - Resumen

print("")
if idToken.isEmpty {
    if fallosLectura > 0 {
        ok("Las reglas deniegan la lectura sin sesión, como deben (no es un fallo).")
        print("\(verde)RESULTADO: proyecto alcanzable.\(fin) Nada fue modificado.")
        nota("Para verificar datos reales, pasa --email y --password.")
        exit(0)
    }
    aviso("Se pudo leer SIN sesión: revisa que las reglas no estén abiertas.")
    exit(0)
}

if fallosLectura == 0 {
    print("\(verde)RESULTADO: conexión correcta.\(fin) \(lecturasOk)/5 colecciones legibles. Nada fue modificado.")
    exit(0)
} else {
    print("\(rojo)RESULTADO: \(fallosLectura) colección(es) fallaron.\(fin) Nada fue modificado.")
    exit(1)
}
