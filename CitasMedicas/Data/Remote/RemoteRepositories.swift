//
//  RemoteRepositories.swift
//  Implementaciones REST de los repositorios (§2, §5).
//

import Foundation
import CitasMedicasCore

// MARK: - Auth

/// Autenticación contra Identity Toolkit, con **degradación segura** (§5.1).
final class AuthRepositoryImpl: AuthRepository, @unchecked Sendable {

    private let service: IdentityToolkitService
    private let session: SessionStore
    private let tokenStore: TokenProviding?

    init(service: IdentityToolkitService,
         session: SessionStore,
         tokenStore: TokenProviding? = nil) {
        self.service = service
        self.session = session
        self.tokenStore = tokenStore
    }

    func login(email: String, password: String) async throws -> User {
        let credenciales = try await service.signIn(email: email.trimmed, password: password)
        // ⚠️ BUG REAL CORREGIDO — «me sale el nombre de otra persona».
        // AuthRepositoryImpl devolvía `firstName: ""` y `LoginUseCase` guardaba
        // esa sesión ANTES de leer el perfil. `SessionStore.saveSession` no
        // borra un nombre existente cuando llega vacío (§9.2), así que el
        // nombre del usuario anterior seguía en UserDefaults y se mostraba
        // con la cuenta nueva. Y `aplicarExpediente` solo escribe el nombre si
        // está en blanco ⇒ nunca lo corregía.
        // Ahora se lee el perfil real (`users/{uid}`) antes de devolver el User.
        return await perfilReal(uid: credenciales.uid,
                                email: credenciales.email,
                                servicio: service)
    }

    /// Lee `users/{uid}` y construye el `User` con los datos REALES de Firestore.
    /// Si el documento no existe (404) se devuelve solo la identidad, sin
    /// inventar un nombre: así la sesión nunca muestra datos de otra cuenta.
    private func perfilReal(uid: String,
                            email: String,
                            servicio: IdentityToolkitService) async -> User {
        var base = User(id: uid, firstName: "", lastName: "", email: email)
        // El perfil vive en Firestore, no en Identity Toolkit.
        // Importante: con `tokenStore`, para que la petición lleve el Bearer.
        let firestore = FirestoreRestService(tokenStore: tokenStore)

        // 1) Perfil: `users/{uid}`. El nombre real está en `fullName`, que es
        //    como lo escribe la app Android.
        if let doc = try? await firestore.get("users", uid) {
            let f = doc.fields ?? [:]
            func texto(_ clave: String) -> String {
                (f[clave]?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            }
            let nombreCompleto = texto("fullName").isEmpty ? texto("name") : texto("fullName")
            let tokens = nombreCompleto.split(separator: " ").map(String.init)

            base.firstName = texto("firstName").isEmpty ? (tokens.first ?? "") : texto("firstName")
            base.lastName = texto("lastName").isEmpty
                ? tokens.dropFirst().joined(separator: " ")
                : texto("lastName")
            base.phone = texto("phone")
            base.age = f["age"]?.int ?? 0
            base.bloodType = texto("bloodType")
            base.insurance = texto("insurance")
            base.allergies = texto("allergies")
            base.role = UserRole(fromFirestore: f["role"]?.text)
            base.doctorId = texto("doctorId")
        }

        // 2) Expediente: `patients/{uid}`. Ahí vive la edad y el grupo sanguíneo
        //    del paciente; si el perfil no los trae, se completan desde aquí,
        //    sin pisar nunca lo que ya se leyó (§11.3).
        if let doc = try? await firestore.get("patients", uid) {
            let f = doc.fields ?? [:]
            func texto(_ clave: String) -> String {
                (f[clave]?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if base.firstName.isEmpty {
                let nombreCompleto = texto("fullName").isEmpty ? texto("name") : texto("fullName")
                let tokens = nombreCompleto.split(separator: " ").map(String.init)
                base.firstName = tokens.first ?? ""
                base.lastName = tokens.dropFirst().joined(separator: " ")
            }
            if base.phone.isEmpty { base.phone = texto("phone") }
            if base.age == 0, let a = f["age"]?.int { base.age = a }
            if base.bloodType.isEmpty { base.bloodType = texto("bloodType") }
            if base.insurance.isEmpty { base.insurance = texto("insurance") }
            if base.allergies.isEmpty { base.allergies = texto("allergies") }
        }

        // 3) Último recurso: cuenta creada sin perfil. El nombre se busca en la
        //    ficha del médico por correo o por userId.
        if base.fullName.trimmingCharacters(in: .whitespaces).isEmpty,
           let docs = try? await firestore.list("doctors") {
            let objetivo = email.trimmed.lowercased()
            for doc in docs {
                let f = doc.fields ?? [:]
                let correoFicha = (f["email"]?.text ?? "").trimmed.lowercased()
                let uidFicha = (f["userId"]?.text ?? "").trimmed
                guard correoFicha == objetivo || uidFicha == uid else { continue }
                let ficha = FirestoreMappers.doctor(from: doc)
                let tokens = ficha.fullName.split(separator: " ").map(String.init)
                base.firstName = tokens.first ?? ""
                base.lastName = tokens.dropFirst().joined(separator: " ")
                if base.phone.isEmpty { base.phone = ficha.phone }
                if base.age == 0 { base.age = ficha.age }
                if base.doctorId.isEmpty { base.doctorId = ficha.id }
                if base.role == .patient { base.role = .doctor }
                break
            }
        }

        return base
    }

    func register(_ request: RegisterRequest) async throws -> User {
        let credenciales = try await service.signUp(email: request.email.trimmed,
                                                    password: request.password)

        let user = User(id: credenciales.uid,
                        firstName: request.firstName.trimmed,
                        lastName: request.lastName.trimmed,
                        email: credenciales.email,
                        phone: request.phone.trimmed,
                        age: request.age,
                        bloodType: request.bloodType.trimmed,
                        insurance: request.insurance.trimmed,
                        allergies: request.allergies.trimmed,
                        role: .patient,
                        doctorId: "")

        // ⚠️ BUG REAL CORREGIDO — «no se crea nada en patients».
        // `signUp` solo crea la cuenta de Authentication. Antes de este arreglo
        // NADIE escribía `users/{uid}` ni `patients/{uid}`: el paciente entraba
        // sin nombre ni expediente, y al volver a iniciar sesión el perfil
        // seguía sin existir (`get("users", uid)` → 404).
        // Se escribe con el MISMO esquema que usa la app Android para que los
        // datos sean legibles desde las dos apps.
        await escribirPerfil(user, request: request)

        return user
    }

    /// Crea el perfil (`users`) y el expediente (`patients`) con solo los
    /// campos que tienen contenido (§11.3: un vacío nunca sobrescribe).
    ///
    /// ⚠️ REGLA DEL PROYECTO, COMPROBADA EN VIVO: un usuario recién creado
    /// **no puede auto-otorgarse el rol de médico**. Contra
    /// `citas-medicas-e19ca` con una cuenta nueva:
    ///
    ///     POST  users/{uid}  con role="doctor"  → 403 PERMISSION_DENIED
    ///     PATCH users/{uid}  role="doctor"      → 403 PERMISSION_DENIED
    ///     PATCH users/{uid}  role="admin"       → 403 PERMISSION_DENIED
    ///     POST  doctors/{id}                    → 403 PERMISSION_DENIED
    ///
    /// Es decir, el rol y la ficha los controla el **administrador** (§6.6).
    /// Por eso aquí siempre se escribe `role: "patient"` —mentir en el
    /// documento no serviría de nada— y el rol real se resuelve después en
    /// `FirestoreRoleRepository.loadRole`, que busca la ficha del médico por
    /// correo **o** por `userId`. En cuanto el administrador da de alta la
    /// ficha con ese mismo correo, la cuenta pasa a médico en el siguiente
    /// inicio de sesión (y `RegisterUseCase` ya devuelve el aviso §6.1).
    private func escribirPerfil(_ user: User, request: RegisterRequest) async {
        let firestore = FirestoreRestService(tokenStore: tokenStore)
        let ahora = Int64(Date().timeIntervalSince1970 * 1000)

        // 1) Perfil en `users/{uid}`.
        var perfil: [String: FirestoreValue] = [
            "fullName": .string(user.fullName),
            "email": .string(user.email),
            "role": .string("patient"),
            "createdAt": .integer(ahora)
        ]
        if request.phone.hasContent { perfil["phone"] = .string(request.phone.trimmed) }

        // 2) Expediente en `patients/{uid}` (§3.5). Se crea también para quien
        //    pidió ser médico: así, mientras el administrador no le abre la
        //    ficha, su cuenta sigue siendo utilizable como paciente en vez de
        //    quedar a medias sin nombre ni edad.
        var expediente: [String: FirestoreValue] = [
            "fullName": .string(user.fullName),
            "email": .string(user.email),
            "createdAt": .integer(ahora)
        ]
        if request.phone.hasContent { expediente["phone"] = .string(request.phone.trimmed) }
        if request.age > 0 { expediente["age"] = .integer(Int64(request.age)) }
        if request.bloodType.hasContent { expediente["bloodType"] = .string(request.bloodType.trimmed) }
        if request.insurance.hasContent { expediente["insurance"] = .string(request.insurance.trimmed) }
        if request.allergies.hasContent { expediente["allergies"] = .string(request.allergies.trimmed) }

        // `upsert` (no `create`) porque las reglas dan 403 tanto en `PATCH`
        // cuando el documento aún no existe como en `POST` cuando ya existe.
        try? await firestore.upsert("users", id: user.id, fields: perfil)
        try? await firestore.upsert("patients", id: user.id, fields: expediente)
    }

    func logout() async {
        session.clear()
    }
}

/// Autenticación en **modo demo**: sin credenciales la app es navegable (§4).
final class MockAuthRepository: AuthRepository, @unchecked Sendable {

    private let session: SessionStore
    init(session: SessionStore) { self.session = session }

    /// Cuentas de §15. Los tres correos existen como documentos reales en
    /// `citas-medicas-e19ca`; en modo demo se emulan aquí con sus mismos uid.
    private let cuentas: [String: (uid: String, rol: UserRole, nombre: String, apellidos: String, edad: Int)] = [
        "admin.demo01@example.com": ("uid_admin_demo", .admin, "Admin", "Demo", 40),
        "paciente.demo01@example.com": ("uid_paciente_demo", .patient, "Laura", "Jiménez", 34),
        "medico.demo02@example.com": ("alpg2mHdixT481hWSM15aD50YGq1", .doctor, "María", "González", 44)
    ]

    func login(email: String, password: String) async throws -> User {
        let clave = email.trimmed.lowercased()
        guard let cuenta = cuentas[clave] else {
            // Nunca se regala una sesión ante una cuenta inexistente.
            throw APIError.auth("EMAIL_NOT_FOUND")
        }
        guard password.count >= 4 else {
            throw APIError.auth("INVALID_PASSWORD")
        }
        return User(id: cuenta.uid,
                    firstName: cuenta.nombre,
                    lastName: cuenta.apellidos,
                    email: clave,
                    phone: "+34 611 220 331",
                    age: cuenta.edad,
                    bloodType: "O+",
                    insurance: "SaludPlus",
                    allergies: "Penicilina",
                    role: cuenta.rol,
                    doctorId: cuenta.rol == .doctor ? "doc_02" : "")
    }

    func register(_ request: RegisterRequest) async throws -> User {
        User(id: "uid_\(UUID().uuidString.prefix(8))",
             firstName: request.firstName.trimmed,
             lastName: request.lastName.trimmed,
             email: request.email.trimmed.lowercased(),
             phone: request.phone.trimmed,
             age: request.age,
             bloodType: request.bloodType.trimmed,
             insurance: request.insurance.trimmed,
             allergies: request.allergies.trimmed,
             role: .patient,
             doctorId: "")
    }

    func logout() async { session.clear() }
}

// MARK: - Roles (§9.4)

final class FirestoreRoleRepository: UserRoleRepository, @unchecked Sendable {

    private let service: FirestoreRestService
    init(service: FirestoreRestService) { self.service = service }

    func loadRole(uid: String, email: String?) async throws -> RoleResolution {
        // 1) GET /users/{uid}  (404 = no hay perfil todavía, NO es error)
        let perfil = try? await service.get("users", uid)
        let rolDeclarado = perfil.flatMap { FirestoreMappers.userRole(from: $0).role }
        let doctorIdDeclarado = perfil.map { FirestoreMappers.userRole(from: $0).doctorId } ?? ""

        // 2) GET /doctors
        let docs = (try? await service.list("doctors")) ?? []
        let doctores = docs.map { FirestoreMappers.doctor(from: $0) }

        let entrada = RoleInputs(userRole: rolDeclarado,
                                 userDoctorId: doctorIdDeclarado,
                                 doctors: doctores,
                                 uid: uid,
                                 email: email ?? "")
        var resultado = RoleResolver.resolver(entrada)

        // 3) Reclamar la ficha: se escribe `userId`.
        //
        // ⚠️ BUG REAL CORREGIDO — «me registré como médico con el correo de mi
        // ficha y me siguió tratando como paciente».
        //
        // Aquí había `try? await service.update(...)`: el error se descartaba en
        // silencio. Cuando el servidor devolvía 403 el vínculo nunca se creaba y
        // **nadie se enteraba**, así que la app insistía en reclamar en cada
        // arranque sin decir jamás que estaba fallando.
        //
        // Ahora se intenta de verdad y, si el servidor lo niega, se devuelve el
        // aviso: el médico sabrá que el administrador tiene que abrir la ficha.
        // La resolución del rol NO depende de esta escritura (por eso el médico
        // entra como médico aunque el vínculo no se pueda crear).
        var avisoFicha: String?
        if let ficha = resultado.reclamarFicha, ficha.hasContent {
            do {
                try await service.update("doctors", id: ficha,
                                         fields: [FirestoreMappers.Campos.userId: .string(uid)])
            } catch {
                avisoFicha = RoleResolver.avisoFichaNoReclamada
            }
        }

        // 4) Completar /users/{uid} con el rol y la ficha.
        if resultado.escribirPerfil, let doctorId = resultado.resolution.doctorId {
            var campos: [String: FirestoreValue] = [
                FirestoreMappers.Campos.doctorId: .string(doctorId)
            ]
            if let email, email.hasContent {
                campos[FirestoreMappers.Campos.email] = .string(email.trimmed)
            }
            // El rol solo se escribe cuando el servidor lo va a aceptar. Las
            // reglas del proyecto lo permiten únicamente si existe una ficha con
            // este correo (comprobado en vivo: 403 sin ficha, 200 con ficha);
            // como ese es justo el caso en el que estamos, se incluye, y si
            // fallara se vuelve a intentar sin él para no perder `doctorId`.
            var conRol = campos
            conRol[FirestoreMappers.Campos.role] = .string(UserRole.doctor.rawValue)
            do {
                try await service.update("users", id: uid, fields: conRol)
            } catch {
                try? await service.update("users", id: uid, fields: campos)
            }
        }

        // 5) Rellenar en la ficha los datos que la cuenta ya tiene y a la ficha
        //    le faltan (teléfono sobre todo). Es lo que pide §6.7: el médico entra
        //    con su correo y completa lo que el administrador no sabía.
        if resultado.resolution.role == .doctor,
           let ficha = resultado.resolution.doctorProfile,
           let telefono = telefonoDeLaCuenta(perfil: perfil), 
           ficha.phone.trimmed.isEmpty {
            do {
                try await service.update("doctors", id: ficha.id,
                                         fields: [FirestoreMappers.Campos.phone: .string(telefono)])
                var completada = resultado.resolution
                if var perfilDoctor = completada.doctorProfile {
                    perfilDoctor.phone = telefono
                    completada.doctorProfile = perfilDoctor
                    resultado.resolution = completada
                }
            } catch {
                // Si no se puede escribir en la ficha no se rompe el login.
            }
        }

        // El aviso de «hay ficha pero no se pudo vincular» solo tiene sentido si
        // no hay otro más importante.
        if resultado.aviso == nil, let avisoFicha {
            resultado.aviso = avisoFicha
        }

        return resultado.resolution
    }

    /// Teléfono que la cuenta ya declaró, esté en `users` o en `patients`.
    private func telefonoDeLaCuenta(perfil: FirestoreDocument?) -> String? {
        guard let perfil else { return nil }
        let campos = perfil.fields ?? [:]
        let enUsers = (campos[FirestoreMappers.Campos.phone]?.text ?? "").trimmed
        return enUsers.hasContent ? enUsers : nil
    }
}

final class MockRoleRepository: UserRoleRepository, @unchecked Sendable {
    private let session: SessionStore
    init(session: SessionStore) { self.session = session }

    func loadRole(uid: String, email: String?) async throws -> RoleResolution {
        let correo = (email ?? "").trimmed.lowercased()
        if correo.contains("admin") {
            return RoleResolution(role: .admin)
        }
        if correo.contains("medico") {
            let ficha = MockData.doctores.first { $0.email.lowercased() == correo }
            return RoleResolution(role: .doctor,
                                 doctorId: ficha?.id ?? "doc_02",
                                 doctorProfile: ficha)
        }
        return RoleResolution(role: .patient)
    }
}

// MARK: - Doctores y especialidades

final class FirestoreDoctorRepository: DoctorRepository, @unchecked Sendable {

    private let service: FirestoreRestService
    init(service: FirestoreRestService) { self.service = service }

    func specialties() async throws -> [Specialty] {
        let docs = try await service.list("specialties")
        let lista = docs.map { FirestoreMappers.specialty(from: $0) }
        // Si la colección está vacía se usan las 8 de §8.1, para no dejar la
        // pantalla sin contenido.
        return lista.isEmpty ? MockData.especialidades : lista
    }

    func doctors() async throws -> [Doctor] {
        let docs = try await service.list("doctors")
        return docs.map { FirestoreMappers.doctor(from: $0) }
    }

    func doctors(specialtyId: String) async throws -> [Doctor] {
        // §10.5 — un solo `where` y filtrado/orden en memoria (sin índices).
        let todos = try await doctors()
        let id = specialtyId.trimmed
        guard !id.isEmpty else { return todos }
        return todos.filter { $0.specialtyId == id }
    }

    func doctor(id: String) async throws -> Doctor {
        guard let doc = try await service.get("doctors", id) else {
            throw APIError.firestore(status: 404, message: "NOT_FOUND")
        }
        return FirestoreMappers.doctor(from: doc)
    }

    func availableSlots(doctorId: String) async throws -> [TimeSlot] {
        MockData.slots(doctorId: doctorId)
    }

    func createDoctor(_ ficha: DoctorDraft) async throws -> Doctor {
        // §6.6 — id determinista a partir del correo.
        let id = "doc_" + ficha.email.trimmed.lowercased()
            .replacingOccurrences(of: "@", with: "_")
            .replacingOccurrences(of: ".", with: "_")

        let especialidades = (try? await specialties()) ?? MockData.especialidades
        let especialidad = especialidades.first {
            $0.name.caseInsensitiveCompare(ficha.specialtyName.trimmed) == .orderedSame
        }
        let specialtyId = especialidad?.id ?? ("esp_" + ficha.specialtyName
            .foldedForSearch
            .replacingOccurrences(of: " ", with: "_"))

        let doctor = Doctor(id: id,
                            fullName: ficha.fullName.trimmed,
                            specialtyId: specialtyId,
                            specialtyName: especialidad?.name ?? ficha.specialtyName.trimmed,
                            bio: ficha.bio.trimmed,
                            rating: 4.5,
                            yearsExperience: ficha.yearsExperience,
                            age: ficha.age,
                            consultationFee: ficha.consultationFee,
                            hospital: ficha.hospital.trimmed,
                            email: ficha.email.trimmed,
                            userId: "",       // queda sin reclamar a propósito
                            phone: "")

        // POST con id explícito; NO se escribe `userId`.
        try await service.create("doctors", id: id, fields: FirestoreMappers.toDocument(doctor))
        return doctor
    }

    func updateDoctorProfile(doctorId: String, phone: String,
                             hospital: String, bio: String, fee: Double) async throws {
        var campos: [String: FirestoreValue] = [
            FirestoreMappers.Campos.phone: .string(phone.trimmed)
        ]
        if hospital.hasContent { campos[FirestoreMappers.Campos.hospital] = .string(hospital.trimmed) }
        if bio.hasContent { campos[FirestoreMappers.Campos.bio] = .string(bio.trimmed) }
        if fee > 0 { campos[FirestoreMappers.Campos.consultationFee] = .double(fee) }
        // Nunca se envía `email`: la regla lo prohíbe al médico.
        try await service.update("doctors", id: doctorId, fields: campos)
    }

    /// La edad solo la escribe quien reclama la ficha: el administrador no la sabe.
    func updateDoctorAge(doctorId: String, age: Int) async throws {
        guard age > 0 else { return }
        try await service.update("doctors", id: doctorId,
                                 fields: [FirestoreMappers.Campos.age: .integer(age)])
    }
}

final class MockDoctorRepository: DoctorRepository, @unchecked Sendable {
    private(set) var doctores: [Doctor] = MockData.doctores

    func specialties() async throws -> [Specialty] { MockData.especialidades }

    func doctors() async throws -> [Doctor] { doctores }

    func doctors(specialtyId: String) async throws -> [Doctor] {
        let id = specialtyId.trimmed
        guard !id.isEmpty else { return doctores }
        return doctores.filter { $0.specialtyId == id }
    }

    func doctor(id: String) async throws -> Doctor {
        guard let d = doctores.first(where: { $0.id == id }) else {
            throw APIError.firestore(status: 404, message: "NOT_FOUND")
        }
        return d
    }

    func availableSlots(doctorId: String) async throws -> [TimeSlot] {
        MockData.slots(doctorId: doctorId)
    }

    func createDoctor(_ ficha: DoctorDraft) async throws -> Doctor {
        let id = "doc_" + ficha.email.trimmed.lowercased()
            .replacingOccurrences(of: "@", with: "_")
            .replacingOccurrences(of: ".", with: "_")
        let doctor = Doctor(id: id,
                            fullName: ficha.fullName.trimmed,
                            specialtyId: "esp_mock",
                            specialtyName: ficha.specialtyName.trimmed,
                            bio: ficha.bio.trimmed,
                            rating: 4.5,
                            yearsExperience: ficha.yearsExperience,
                            age: ficha.age,
                            consultationFee: ficha.consultationFee,
                            hospital: ficha.hospital.trimmed,
                            email: ficha.email.trimmed,
                            userId: "",
                            phone: "")
        doctores.insert(doctor, at: 0)
        return doctor
    }

    func updateDoctorProfile(doctorId: String, phone: String,
                             hospital: String, bio: String, fee: Double) async throws {
        guard let indice = doctores.firstIndex(where: { $0.id == doctorId }) else {
            throw APIError.firestore(status: 403, message: "PERMISSION_DENIED")
        }
        doctores[indice].phone = phone.trimmed
        if hospital.hasContent { doctores[indice].hospital = hospital.trimmed }
        if bio.hasContent { doctores[indice].bio = bio.trimmed }
        if fee > 0 { doctores[indice].consultationFee = fee }
    }

    func updateDoctorAge(doctorId: String, age: Int) async throws {
        guard age > 0 else { return }
        guard let indice = doctores.firstIndex(where: { $0.id == doctorId }) else {
            throw APIError.firestore(status: 403, message: "PERMISSION_DENIED")
        }
        doctores[indice].age = age
    }
}

// MARK: - Pacientes

final class FirestorePatientRepository: PatientRepository, @unchecked Sendable {
    private let service: FirestoreRestService
    init(service: FirestoreRestService) { self.service = service }

    func patient(id: String) async throws -> Patient? {
        guard let doc = try await service.get("patients", id) else { return nil }
        return FirestoreMappers.patient(from: doc)
    }

    /// Solo se escriben los campos con contenido (§11.3).
    func savePatient(_ patient: Patient) async throws {
        let campos = FirestoreMappers.toDocument(patient)
        guard !campos.isEmpty else { return }
        let actual = try await service.get("patients", patient.id)
        if actual == nil {
            try await service.create("patients", id: patient.id, fields: campos)
        } else {
            try await service.update("patients", id: patient.id, fields: campos)
        }
    }
}

final class MockPatientRepository: PatientRepository, @unchecked Sendable {
    private var guardados: [String: Patient] = [:]

    func patient(id: String) async throws -> Patient? { guardados[id] }

    func savePatient(_ patient: Patient) async throws {
        // Misma regla que en Firestore: no se guarda un expediente vacío.
        if guardados[patient.id] == nil && patient.estaVacio { return }
        guardados[patient.id] = patient
    }
}
