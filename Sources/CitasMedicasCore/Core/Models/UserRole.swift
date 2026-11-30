//
//  Role.swift
//  CitasMedicasCore
//
//  §3.1 — El rol viaja en /users/{uid}, nunca en el token.
//

import Foundation

public enum UserRole: String, Codable, CaseIterable, Sendable {
    case patient = "patient"
    case doctor  = "doctor"
    case admin   = "admin"

    /// Etiqueta en español para el Perfil («Sesión iniciada como {rol}»).
    public var label: String {
        switch self {
        case .patient: return "Paciente"
        case .doctor:  return "Médico"
        case .admin:   return "Administrador"
        }
    }

    /// Valor desconocido o vacío ⇒ `.patient` (permiso mínimo).
    public init(fromFirestore raw: String?) {
        let normalizado = (raw ?? "").trimmed.lowercased()
        self = UserRole(rawValue: normalizado) ?? .patient
    }

    /// Precedencia de roles: Administrador > Médico > Paciente.
    public var precedence: Int {
        switch self {
        case .admin:   return 3
        case .doctor:  return 2
        case .patient: return 1
        }
    }
}

// MARK: - Resultado de resolver el rol (§3.8)

public struct RoleResolution: Sendable, Equatable {
    /// Rol final resuelto.
    public var role: UserRole
    /// id de la ficha en `doctors` cuando `role == .doctor`.
    public var doctorId: String?
    /// Ficha completa del médico (solo si `role == .doctor`).
    public var doctorProfile: Doctor?
    /// `true` si hubo que completar `role`/`doctorId` en el servidor.
    public var debeEscribirPerfil: Bool
    /// Aviso para mostrar al usuario al terminar el login.
    ///
    /// Existe porque el rol se resuelve bien pero **la escritura puede fallar**
    /// (las reglas del servidor no siempre dejan reclamar la ficha). Antes ese
    /// fallo se descartaba en silencio y el médico no entendía por qué su ficha
    /// seguía sin vincularse.
    public var aviso: String?

    public init(role: UserRole,
                doctorId: String? = nil,
                doctorProfile: Doctor? = nil,
                debeEscribirPerfil: Bool = false,
                aviso: String? = nil) {
        self.role = role
        self.doctorId = doctorId
        self.doctorProfile = doctorProfile
        self.debeEscribirPerfil = debeEscribirPerfil
        self.aviso = aviso
    }

    public static let patient = RoleResolution(role: .patient)
}
