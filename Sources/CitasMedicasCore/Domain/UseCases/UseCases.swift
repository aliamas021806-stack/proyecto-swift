//
//  UseCases.swift
//  CitasMedicasCore
//
//  §2 y §11.4 — Las reglas de negocio se aplican en el caso de uso, no solo en
//  la vista: la guarda debe valer aunque se llame desde otro sitio.
//

import Foundation

// MARK: - Autenticación

public struct LoginUseCase: Sendable {
    private let auth: AuthRepository
    private let roles: UserRoleRepository
    private let patients: PatientRepository
    private let session: SessionStore
    private let tokenStore: TokenProviding?

    public init(auth: AuthRepository,
                roles: UserRoleRepository,
                patients: PatientRepository,
                session: SessionStore,
                tokenStore: TokenProviding? = nil) {
        self.auth = auth
        self.roles = roles
        self.patients = patients
        self.session = session
        self.tokenStore = tokenStore
    }

    /// Login + resolución de rol + expediente, **sin destruir datos** (§9.2/§9.3).
    public func call(email: String, password: String) async throws -> LoginOutcome {
        let user = try await auth.login(email: email, password: password)

        // §9.2 — guardar la sesión base respetando lo previo.
        session.saveSession(user)

        // §9.4 — resolver rol (puede vincular la ficha del médico).
        let resolucion = try await roles.loadRole(uid: user.id, email: user.email)

        var conRol = user
        conRol.role = resolucion.role
        if let doctorId = resolucion.doctorId, doctorId.hasContent {
            conRol.doctorId = doctorId
        }
        session.saveSession(conRol)
        session.updateRole(resolucion.role, doctorId: resolucion.doctorId)

        if let ficha = resolucion.doctorProfile {
            session.aplicarFichaDeMedico(ficha)
        }

        // §9.3 — leer → fusionar → guardar solo si la fusión aporta algo.
        if resolucion.role == .patient {
            if let remoto = try? await patients.patient(id: user.id) {
                let fusionado = ExpedienteMerge.fusionar(remoto: remoto, sesion: conRol)
                if ExpedienteMerge.hayQueGuardar(remoto: remoto, fusionado: fusionado) {
                    try? await patients.savePatient(fusionado)
                }
                session.aplicarExpediente(fusionado)
            }
        }

        let final = session.currentUser ?? conRol
        return LoginOutcome(user: final,
                            resolution: resolucion,
                            aviso: resolucion.aviso)
    }
}

public struct LoginOutcome: Sendable {
    public let user: User
    public let resolution: RoleResolution
    /// Aviso para la UI cuando se registró como médico y no había ficha (§6.1).
    public let aviso: String?

    public init(user: User, resolution: RoleResolution, aviso: String? = nil) {
        self.user = user
        self.resolution = resolution
        self.aviso = aviso
    }
}

public struct RegisterUseCase: Sendable {
    private let auth: AuthRepository
    private let roles: UserRoleRepository
    private let patients: PatientRepository
    private let doctors: DoctorRepository
    private let session: SessionStore

    public init(auth: AuthRepository,
                roles: UserRoleRepository,
                patients: PatientRepository,
                doctors: DoctorRepository,
                session: SessionStore) {
        self.auth = auth
        self.roles = roles
        self.patients = patients
        self.doctors = doctors
        self.session = session
    }

    public static let avisoMedicoSinFicha = "Tu cuenta se ha creado, pero no hay ninguna ficha de médico con este correo. Entrarás como paciente: pide al administrador que te dé de alta con este mismo correo y vuelve a iniciar sesión."

    /// Aviso cuando la cuenta se crea con el correo que el administrador ya dio
    /// de alta en una ficha: la ficha se vincula y se completan sus datos.
    public static let avisoMedicoConFicha = "Encontramos tu ficha de médico. Ya está vinculada a tu cuenta y hemos guardado los datos que nos diste."

    public func call(_ request: RegisterRequest) async throws -> LoginOutcome {
        if let error = AuthValidator.validateRegister(request) {
            throw APIError.auth(error)      // ya viene en español
        }

        var user = try await auth.register(request)
        session.saveSession(user)

        // Crear el expediente con lo que el formulario pide (§1, paso 1).
        let expediente = Patient(
            id: user.id,
            fullName: user.fullName,
            email: user.email,
            phone: request.phone.trimmed,
            age: request.age,
            bloodType: request.bloodType.trimmed,
            insurance: request.insurance.trimmed,
            allergies: request.allergies.trimmed,
            createdAt: Int64(Date().timeIntervalSince1970 * 1000),
            camposPresentes: Set(["fullName", "email", "phone", "age", "bloodType",
                                  "insurance", "allergies"].filter { campo in
                switch campo {
                case "fullName":  return user.fullName.hasContent
                case "email":     return user.email.hasContent
                case "phone":     return request.phone.hasContent
                case "age":       return request.age > 0
                case "bloodType": return request.bloodType.hasContent
                case "insurance": return request.insurance.hasContent
                case "allergies": return request.allergies.hasContent
                default:          return false
                }
            })
        )
        try? await patients.savePatient(expediente)
        session.aplicarExpediente(expediente)

        var aviso: String?
        var resolucion = RoleResolution(role: .patient)

        // §9.4 — si se registró como médico, intentar vincular su ficha.
        //
        // Esto es lo que hace que sirva el correo que el administrador escribió
        // al dar de alta al médico: la cuenta se crea con **ese mismo correo**,
        // `loadRole` encuentra la ficha y la vincula. Después aquí se completa la
        // ficha con lo que la persona escribió en el formulario (sobre todo el
        // teléfono, que el administrador no tenía).
        if request.rolElegido == .doctor {
            resolucion = try await roles.loadRole(uid: user.id, email: user.email)
            if resolucion.role == .doctor {
                user.role = .doctor
                user.doctorId = resolucion.doctorId ?? ""
                let nombre = resolucion.doctorProfile?.fullName ?? user.fullName
                aviso = RegisterUseCase.avisoMedicoConFicha
                if !nombre.trimmed.isEmpty { aviso? += " Ficha: \(nombre)." }

                // Rellenar la ficha con los datos del formulario.
                if let fichaId = resolucion.doctorId, fichaId.hasContent {
                    try? await doctors.updateDoctorProfile(
                        doctorId: fichaId,
                        phone: request.phone.trimmed,
                        hospital: "",
                        bio: "",
                        fee: 0
                    )
                    // La edad no la escribe `updateDoctorProfile`; se deja tal
                    // cual si venía vacía para no borrar lo que puso el admin.
                    if request.age > 0 {
                        try? await doctors.updateDoctorAge(doctorId: fichaId,
                                                           age: request.age)
                    }
                }
            } else {
                resolucion = RoleResolution(role: .patient,
                                           aviso: RegisterUseCase.avisoMedicoSinFicha)
                aviso = RegisterUseCase.avisoMedicoSinFicha
            }
            session.saveSession(user)
            session.updateRole(user.role, doctorId: user.doctorId)
        }

        return LoginOutcome(user: session.currentUser ?? user,
                            resolution: resolucion,
                            aviso: aviso)
    }
}

// MARK: - Catálogo de médicos

public struct GetDoctorsUseCase: Sendable {
    private let repository: DoctorRepository
    public init(repository: DoctorRepository) { self.repository = repository }

    public func call(specialtyId: String? = nil, query: String = "") async throws -> [Doctor] {
        let base: [Doctor]
        if let specialtyId, specialtyId.hasContent {
            base = try await repository.doctors(specialtyId: specialtyId)
        } else {
            base = try await repository.doctors()
        }
        let texto = query.trimmed.foldedForSearch
        guard !texto.isEmpty else { return base }
        return base.filter { doctor in
            doctor.fullName.foldedForSearch.contains(texto)
                || doctor.specialtyName.foldedForSearch.contains(texto)
        }
    }
}

public struct GetSpecialtiesUseCase: Sendable {
    private let repository: DoctorRepository
    public init(repository: DoctorRepository) { self.repository = repository }
    public func call() async throws -> [Specialty] { try await repository.specialties() }
}

public struct GetAvailableSlotsUseCase: Sendable {
    private let repository: DoctorRepository
    public init(repository: DoctorRepository) { self.repository = repository }
    public func call(doctorId: String) async throws -> [TimeSlot] {
        try await repository.availableSlots(doctorId: doctorId)
    }
}

public struct RegisterDoctorUseCase: Sendable {
    private let repository: DoctorRepository
    public init(repository: DoctorRepository) { self.repository = repository }
    public func call(_ draft: DoctorDraft) async throws -> Doctor {
        guard draft.fullName.trimmed.count >= 3 else {
            throw APIError.auth("Ingresa el nombre completo del médico")
        }
        guard AuthValidator.isValidEmail(draft.email) else {
            throw APIError.auth("El correo no tiene un formato válido")
        }
        guard draft.specialtyName.hasContent else {
            throw APIError.auth("Selecciona una especialidad")
        }
        return try await repository.createDoctor(draft)
    }
}

// MARK: - Citas

public struct CreateAppointmentUseCase: Sendable {
    private let repository: AppointmentRepository
    public init(repository: AppointmentRepository) { self.repository = repository }

    public func call(doctor: Doctor,
                     ownerId: String,
                     patientName: String,
                     patientAge: Int,
                     date: String,
                     time: String,
                     reason: String) async throws -> Appointment {
        guard time.hasContent else { throw APIError.auth("Selecciona un horario") }
        guard date.hasContent else { throw APIError.auth("Selecciona una fecha") }
        guard ownerId.hasContent else { throw APIError.auth("Vuelve a iniciar sesión") }

        let cita = Appointment(ownerId: ownerId,
                               doctorId: doctor.id,
                               doctorName: doctor.fullName,
                               specialtyName: doctor.specialtyName,
                               patientName: patientName,
                               patientAge: patientAge,
                               date: date,
                               time: time,
                               status: .confirmed,
                               reason: reason.trimmed,
                               createdAt: Int64(Date().timeIntervalSince1970 * 1000))
        _ = try await repository.create(cita)
        return cita
    }
}

public struct CancelAppointmentUseCase: Sendable {
    private let repository: AppointmentRepository
    public init(repository: AppointmentRepository) { self.repository = repository }

    /// §6.4 — Solo se cancela lo que está confirmado o pendiente.
    public func call(_ appointment: Appointment) async throws {
        guard appointment.sePuedeCancelar else {
            throw APIError.auth("Esta cita ya no se puede cancelar")
        }
        try await repository.cancel(id: appointment.remoteId ?? appointment.id)
    }
}

/// §11.4 — Nunca cerrar una cita de un día futuro. La guarda vive aquí **y** en
/// el enum, para que valga aunque se llame desde otro sitio.
public struct UpdateAppointmentStatusUseCase: Sendable {
    private let repository: AppointmentRepository
    public init(repository: AppointmentRepository) { self.repository = repository }

    public func call(appointment: Appointment,
                     status nuevo: AppointmentStatus,
                     hoy: String = DateISO.hoy()) async throws {
        if nuevo == .attended || nuevo == .noShow {
            guard AppointmentStatus.esHoyOAntes(appointment.date, hoy) else {
                throw APIError.auth("No puedes cerrar una cita de un día futuro")
            }
        }
        guard appointment.status.esPendiente else {
            throw APIError.auth("Esta cita ya está cerrada")
        }
        try await repository.updateStatus(appointmentId: appointment.remoteId ?? appointment.id,
                                          status: nuevo)
    }
}

public struct LoadDoctorAgendaUseCase: Sendable {
    private let repository: AppointmentRepository
    public init(repository: AppointmentRepository) { self.repository = repository }

    public func call(doctorId: String, dia: String = DateISO.hoy()) async throws -> AgendaSnapshot {
        try await repository.doctorAgenda(doctorId: doctorId, dia: dia)
    }
}

public struct LoadPatientRecordUseCase: Sendable {
    private let patients: PatientRepository
    private let session: SessionStore
    public init(patients: PatientRepository, session: SessionStore) {
        self.patients = patients
        self.session = session
    }

    /// Leer → fusionar → guardar solo si aporta algo (§9.3).
    public func call(uid: String) async throws -> Patient {
        guard let sesion = session.currentUser else { return Patient(id: uid) }
        let remoto = try? await patients.patient(id: uid)
        let fusionado = ExpedienteMerge.fusionar(remoto: remoto, sesion: sesion)
        if ExpedienteMerge.hayQueGuardar(remoto: remoto, fusionado: fusionado) {
            try? await patients.savePatient(fusionado)
        }
        session.aplicarExpediente(fusionado)
        return fusionado
    }
}

/// §11.6 — Las cifras del Perfil, también para médicos.
public struct LoadProfileCountersUseCase: Sendable {
    private let appointments: AppointmentRepository
    public init(appointments: AppointmentRepository) { self.appointments = appointments }

    public func call(user: User, hoy: String = DateISO.hoy()) async throws -> ContadorDeCitas.Resumen {
        // 1) El médico cuenta sobre SU AGENDA, no sobre citas de paciente.
        if user.role == .doctor {
            let doctorId = user.doctorId
            guard doctorId.hasContent else { return .cero }
            let citas = try await appointments.allForDoctor(doctorId: doctorId)
            return ContadorDeCitas.resumir(citas, hoy: hoy)
        }
        // 2) Paciente y admin: sus propias citas como dueño.
        let citas = try await appointments.allForOwner(ownerId: user.id)
        return ContadorDeCitas.resumir(citas, hoy: hoy)
    }
}

// MARK: - §6.4 «Mis Citas» del paciente conectado

public struct LoadMyAppointmentsUseCase: Sendable {
    private let repository: AppointmentRepository
    public init(repository: AppointmentRepository) { self.repository = repository }

    /// Devuelve **solo** las citas de `ownerId`, orden fecha/hora descendente.
    /// Si no hay sesión (`ownerId` vacío) devuelve vacío, nunca «todas».
    public func call(ownerId: String) async throws -> [Appointment] {
        let todas = try await repository.allForOwner(ownerId: ownerId)
        return MisCitas.delPaciente(todas, ownerId: ownerId)
    }
}
