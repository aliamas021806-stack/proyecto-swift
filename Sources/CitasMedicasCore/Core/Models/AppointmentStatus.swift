//
//  AppointmentStatus.swift
//  CitasMedicasCore
//
//  §3.2 — Valores EXACTOS de Firestore, con normalización tolerante al leer.
//  §11.4 / §11.5 — La guarda «nunca cerrar una cita de un día futuro».
//

import Foundation

public enum AppointmentStatus: String, Codable, Sendable, CaseIterable {
    case confirmed = "Confirmed"
    case pending   = "Pending"
    case cancelled = "Cancelled"
    case attended  = "Attended"
    case noShow    = "NoShow"

    // MARK: - Normalización de lectura

    /// Normaliza `"no_show"`, `"No Show"`, `"NOSHOW"`… al mismo caso.
    ///
    /// ⚠️ BUG REAL CORREGIDO — la app Android escribe **`Completed`** cuando el
    /// médico marca la cita como atendida, pero aquí no existía ese alias: caía
    /// en el valor por defecto (`.confirmed`) y la cita ya atendida seguía
    /// contando como **pendiente**, así que aparecía en «Pendientes de atender»
    /// y se podía volver a cerrar. Ahora `Completed`/`Complete`/`Done` ⇒
    /// `.attended`.
    ///
    /// **Cualquier valor desconocido ⇒ `.confirmed`**: una cita nunca se da por
    /// atendida por accidente.
    public init(fromFirestore raw: String?) {
        let limpio = (raw ?? "")
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
            .trimmed
            .lowercased()

        // Alias que usa la app Android (§3.2 ampliado).
        switch limpio {
        case "completed", "complete", "done":
            self = .attended
            return
        case "noshow", "absent", "missed":
            self = .noShow
            return
        case "canceled", "cancelled":
            self = .cancelled
            return
        default:
            break
        }

        if let encontrado = AppointmentStatus.allCases.first(where: {
            $0.rawValue.lowercased() == limpio
        }) {
            self = encontrado
        } else {
            self = .confirmed
        }
    }

    // MARK: - Grupos (propiedades calculadas, no `switch` repartidos por la app)

    /// Confirmed / Pending / NoShow. `noShow` cuenta como pendiente: el médico
    /// todavía tiene que decidir qué hacer con ese hueco.
    public var esPendiente: Bool {
        self == .confirmed || self == .pending || self == .noShow
    }

    /// Solo `Attended`.
    public var esAtendida: Bool {
        self == .attended
    }

    /// Solo `Cancelled`: no pertenece a ningún grupo de la agenda.
    public var esCancelada: Bool {
        self == .cancelled
    }

    // MARK: - Etiquetas de pantalla

    /// Etiqueta del chip. Para citas confirmadas de un día futuro la etiqueta es
    /// «Programada» (ver `label(isFuture:)`).
    public var label: String {
        switch self {
        case .confirmed: return "Confirmada"
        case .pending:   return "Pendiente"
        case .cancelled: return "Cancelada"
        case .attended:  return "Atendida"
        case .noShow:    return "No acudió"
        }
    }

    /// §11.4 — El chip de una cita confirmada en fecha futura dice «Programada».
    public func label(isFuture: Bool) -> String {
        (self == .confirmed && isFuture) ? "Programada" : label
    }

    // MARK: - §11.4 / §11.5 Guarda de fecha

    /// ¿Se puede marcar como atendida **el día consultado**?
    /// - Solo si la cita sigue pendiente.
    /// - Y solo si la fecha de la cita es hoy o anterior.
    public func sePuedeAtenderElDia(fechaCita: String, hoy: String) -> Bool {
        guard esPendiente else { return false }
        return AppointmentStatus.esHoyOAntes(fechaCita, hoy)
    }

    /// Compara cadenas: con `yyyy-MM-dd` el orden alfabético ES el cronológico
    /// (§11.5), sin zonas horarias ni calendarios del usuario.
    ///
    /// Una fecha vacía o ilegible **no** se considera futura: es preferible poder
    /// cerrar una cita mal escrita que bloquear al médico.
    public static func esHoyOAntes(_ fechaCita: String, _ hoy: String) -> Bool {
        let f = fechaCita.trimmed
        let h = hoy.trimmed
        if f.isEmpty || h.isEmpty { return true }
        // Solo se comparan fechas con forma `yyyy-MM-dd`; cualquier otra cosa es
        // «ilegible» y se deja pasar (no bloquear al médico).
        guard esFormatoISO(f), esFormatoISO(h) else { return true }
        return f <= h
    }

    /// Inverso de `esHoyOAntes`, útil para decidir la etiqueta «Programada».
    public static func esFechaFutura(_ fechaCita: String, hoy: String) -> Bool {
        let f = fechaCita.trimmed
        let h = hoy.trimmed
        if f.isEmpty || h.isEmpty { return false }
        guard esFormatoISO(f), esFormatoISO(h) else { return false }
        return f > h
    }

    /// `true` si la cadena tiene la forma exacta `yyyy-MM-dd` con dígitos.
    public static func esFormatoISO(_ valor: String) -> Bool {
        let chars = Array(valor)
        guard chars.count == 10 else { return false }
        for (indice, caracter) in chars.enumerated() {
            if indice == 4 || indice == 7 {
                guard caracter == "-" else { return false }
            } else {
                guard caracter.isNumber else { return false }
            }
        }
        return true
    }
}
