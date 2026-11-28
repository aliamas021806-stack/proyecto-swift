//
//  ContadorDeCitas.swift
//  CitasMedicasCore
//
//  §11.6 — Las dos tarjetas del Perfil. Puro y testeable.
//

import Foundation

public enum ContadorDeCitas {

    public struct Resumen: Equatable, Sendable {
        /// Pendientes con fecha > hoy.
        public let proximas: Int
        /// Pendientes con fecha == hoy. (No es «el total de la historia»: es la
        /// semántica acordada por el usuario en el bug report: §11.6.)
        public let deHoy: Int

        public init(proximas: Int, deHoy: Int) {
            self.proximas = proximas
            self.deHoy = deHoy
        }

        public static let cero = Resumen(proximas: 0, deHoy: 0)
    }

    public static func hoy() -> String { DateISO.hoy() }

    /// - Citas próximas = pendientes con `date > hoy`.
    /// - Citas totales  = pendientes con `date == hoy`.
    /// - No cuentan: `cancelled`, `attended`, ni pendientes de días pasados.
    public static func resumir(_ citas: [Appointment]?, hoy: String = ContadorDeCitas.hoy()) -> Resumen {
        guard let citas, !citas.isEmpty else { return .cero }
        let referencia = hoy.trimmed
        var proximas = 0
        var deHoy = 0
        for cita in citas {
            guard cita.status.esPendiente else { continue }
            let fecha = cita.date.trimmed
            guard !fecha.isEmpty else { continue }
            if fecha > referencia {
                proximas += 1
            } else if fecha == referencia {
                deHoy += 1
            }
        }
        return Resumen(proximas: proximas, deHoy: deHoy)
    }
}
