//
//  AgendaDia.swift
//  CitasMedicasCore
//
//  §11.7 — La agenda del médico: filtro ESTRICTO por día consultado.
//  Puro y testeable: ninguna vista decide estas reglas.
//

import Foundation

public enum AgendaDia {

    /// Pendientes **de ese día** (confirmed / pending / noShow), orden ascendente.
    /// Una cita del 28 no aparece en la agenda del 27, ni aunque esté pendiente.
    public static func pendientes(_ citas: [Appointment], dia: String) -> [Appointment] {
        let objetivo = dia.trimmed
        return citas
            .filter { $0.date.trimmed == objetivo && $0.status.esPendiente }
            .sorted(by: Appointment.compararFechaYHora)
    }

    /// Solicitadas (`attended`) **de ese día**.
    public static func atendidas(_ citas: [Appointment], dia: String) -> [Appointment] {
        let objetivo = dia.trimmed
        return citas
            .filter { $0.date.trimmed == objetivo && $0.status == .attended }
            .sorted(by: Appointment.compararFechaYHora)
    }

    /// Canceladas **de ese día**. No se pintan como tarjeta: solo se cuentan
    /// para poder decir «Las N citas de este día están canceladas».
    public static func canceladas(_ citas: [Appointment], dia: String) -> [Appointment] {
        let objetivo = dia.trimmed
        return citas
            .filter { $0.date.trimmed == objetivo && $0.status == .cancelled }
            .sorted(by: Appointment.compararFechaYHora)
    }

    /// Pendientes en fechas **distintas** al día consultado (para la sugerencia
    /// «Tu próxima cita pendiente es el {fecha}»). Ignora canceladas y atendidas.
    public static func pendientesEnOtrasFechas(_ citas: [Appointment], dia: String) -> [Appointment] {
        let objetivo = dia.trimmed
        return citas
            .filter { cita in
                guard cita.status.esPendiente else { return false }
                let fecha = cita.date.trimmed
                return !fecha.isEmpty && fecha != objetivo
            }
            .sorted(by: Appointment.compararFechaYHora)
    }

    /// Construye la instantánea completa para una fecha.
    public static func snapshot(_ citas: [Appointment],
                                dia: String,
                                desdeRespaldoLocal: Bool = false) -> AgendaSnapshot {
        AgendaSnapshot(dia: dia.trimmed,
                       pendientes: pendientes(citas, dia: dia),
                       atendidas: atendidas(citas, dia: dia),
                       canceladas: canceladas(citas, dia: dia),
                       pendientesEnOtrasFechas: pendientesEnOtrasFechas(citas, dia: dia),
                       desdeRespaldoLocal: desdeRespaldoLocal)
    }

    // MARK: - Estado vacío con 4 variantes (§6.5)

    public enum EstadoVacio: Equatable, Sendable {
        /// 1. La lectura falló por permisos.
        case errorDeLectura(String)
        /// 2. El día tiene citas, pero todas canceladas.
        case todasCanceladas(Int)
        /// 3. No hay nada ese día, pero hay pendientes en otras fechas.
        case proximaEnOtraFecha(String)
        /// 4. No hay nada.
        case sinCitas
        /// No está vacío.
        case nada

        public var titulo: String {
            switch self {
            case .errorDeLectura:       return "No se pudo leer tu agenda"
            case .todasCanceladas(let n): return n == 1
                ? "La cita de este día está cancelada"
                : "Las \(n) citas de este día están canceladas"
            case .proximaEnOtraFecha:   return "No tienes citas este día"
            case .sinCitas:             return "No tienes citas este día"
            case .nada:                 return ""
            }
        }

        public var detalle: String {
            switch self {
            case .errorDeLectura(let mensaje):
                return mensaje
            case .todasCanceladas:
                return "Una cita cancelada no requiere atención, así que no se muestra en la agenda. Usa las flechas para ver otro día."
            case .proximaEnOtraFecha(let fecha):
                return "Tu próxima cita pendiente es el \(fecha)."
            case .sinCitas:
                return "Cuando un paciente agende contigo, aparecerá aquí automáticamente"
            case .nada:
                return ""
            }
        }
    }

    /// Decide qué mensaje de estado vacío toca, en el orden de prioridad de §6.5.
    public static func estadoVacio(_ snapshot: AgendaSnapshot,
                                   errorDeLectura: String? = nil) -> EstadoVacio {
        if let errorDeLectura, errorDeLectura.hasContent {
            return .errorDeLectura(errorDeLectura)
        }
        let hayAlgo = !snapshot.pendientes.isEmpty || !snapshot.atendidas.isEmpty
        if hayAlgo { return .nada }
        if !snapshot.canceladas.isEmpty {
            return .todasCanceladas(snapshot.canceladas.count)
        }
        if let proxima = snapshot.pendientesEnOtrasFechas.first {
            return .proximaEnOtraFecha(DateISO.display(proxima.date))
        }
        return .sinCitas
    }
}
