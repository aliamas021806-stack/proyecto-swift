//
//  RoleResolver.swift
//  CitasMedicasCore
//
//  §9.4 — Vinculación del médico, paso a paso. Precedencia:
//  Administrador > Médico > Paciente.
//
//  Implementado como función pura sobre datos ya leídos, para poder testearlo sin
//  red; el repositorio Firestore se limita a llamar a este resolutor.
//

import Foundation

/// Datos ya leídos del servidor que necesita la resolución.
public struct RoleInputs: Sendable {
    /// `/users/{uid}`. `nil` si el documento no existe (404: no es error).
    public var userRole: UserRole?
    public var userDoctorId: String?
    /// Colección `doctors` completa.
    public var doctors: [Doctor]
    /// Datos de la cuenta que inicia sesión.
    public var uid: String
    public var email: String
    /// `true` si el usuario se registró eligiendo «Médico».
    public var seRegistroComoMedico: Bool

    public init(userRole: UserRole? = nil,
                userDoctorId: String? = nil,
                doctors: [Doctor],
                uid: String,
                email: String,
                seRegistroComoMedico: Bool = false) {
        self.userRole = userRole
        self.userDoctorId = userDoctorId
        self.doctors = doctors
        self.uid = uid
        self.email = email
        self.seRegistroComoMedico = seRegistroComoMedico
    }
}

public enum RoleResolver {

    /// Resultado de la resolución, con las **acciones de escritura** que hay que
    /// ejecutar después (para que el resolutor siga siendo puro y testeable).
    public struct Resultado: Sendable, Equatable {
        public var resolution: RoleResolution
        /// Hay que reclamar la ficha: `PATCH /doctors/{id} { userId }`.
        public var reclamarFicha: String?
        /// Hay que escribir el rol: `PATCH /users/{uid} { role, doctorId, email }`.
        public var escribirPerfil: Bool
        /// Aviso para la UI.
        public var aviso: String?

        public init(resolution: RoleResolution,
                    reclamarFicha: String? = nil,
                    escribirPerfil: Bool = false,
                    aviso: String? = nil) {
            self.resolution = resolution
            self.reclamarFicha = reclamarFicha
            self.escribirPerfil = escribirPerfil
            self.aviso = aviso
        }
    }

    /// Aviso cuando hay ficha pero las reglas no dejaron reclamarla (403).
    public static let avisoFichaNoReclamada = "Encontramos tu ficha de médico, pero el servidor no nos dejó vincularla a tu cuenta. Pide al administrador que la abra desde «Médicos registrados» y vuelve a iniciar sesión."

    public static func resolver(_ inputs: RoleInputs) -> Resultado {
        let uid = inputs.uid.trimmed
        let email = inputs.email.trimmed

        // 1) Administrador: es el rol mayor, y su ficha (si la tuviera) no cambia
        //    nada: el panel de administración pesa más que una ficha médica.
        if inputs.userRole == .admin {
            return Resultado(resolution: RoleResolution(role: .admin))
        }

        // 2) ¿Hay una ficha que corresponda a esta cuenta?
        if let ficha = RoleResolver.fichaDeLaCuenta(en: inputs.doctors, uid: uid, email: email) {
            let yaVinculadaAlUid = ficha.userId.trimmed == uid
            var reclamar: String?
            if !yaVinculadaAlUid {
                // Reclamar: solo se escribe `userId` (lo permite la regla).
                reclamar = ficha.id
            }

            // ¿Hace falta escribir el rol en /users/{uid}?
            let perfilIncompleto = inputs.userRole != .doctor
                || (inputs.userDoctorId ?? "").trimmed != ficha.id

            var perfil = ficha
            if !yaVinculadaAlUid { perfil.userId = uid }

            return Resultado(
                resolution: RoleResolution(role: .doctor,
                                          doctorId: ficha.id,
                                          doctorProfile: perfil,
                                          debeEscribirPerfil: perfilIncompleto),
                reclamarFicha: reclamar,
                escribirPerfil: perfilIncompleto,
                aviso: nil
            )
        }

        // 3) Sin ficha. Si se registró como médico, avisar tal cual (§6.1).
        if inputs.seRegistroComoMedico {
            return Resultado(
                resolution: RoleResolution(role: .patient),
                escribirPerfil: false,
                aviso: RegisterUseCase.avisoMedicoSinFicha
            )
        }

        // 4) Un rol ya declarado que no sea médico: administrador ya salió arriba,
        //    así que aquí solo puede quedar paciente (o desconocido ⇒ paciente).
        return Resultado(resolution: RoleResolution(role: .patient))
    }

    /// Elige la ficha del médico de esta cuenta.
    ///
    /// Se prefiere la **coincidencia fuerte** (`userId == uid`) sobre la débil
    /// (mismo correo): así, si hubiera dos fichas con el mismo correo, gana la
    /// que el administrador ya vinculó. Si no hay fuerte, se devuelve la débil.
    static func fichaDeLaCuenta(en doctores: [Doctor],
                                 uid: String,
                                 email: String) -> Doctor? {
        guard let fuerte = doctores.first(where: {
            $0.isLinked && $0.userId.trimmed == uid.trimmed && !uid.trimmed.isEmpty
        }) else {
            return doctores.first { $0.matchesAccount(uid: uid, email: email) }
        }
        return fuerte
    }
}
