//
//  MisCitas.swift
//  CitasMedicasCore
//
//  §6.4 — «Mis Citas» contiene SOLO las citas del paciente conectado.
//  El filtro por `ownerId` no es cosmético: sin él, un paciente ve las citas de
//  otros pacientes (bug reportado en la demo).
//

import Foundation

public enum MisCitas {

    /// Citas del paciente (`ownerId == uid`), orden **fecha y hora descendente**
    /// (las más recientes arriba, §6.4).
    ///
    /// Sin `ownerId` devuelve **lista vacía**, nunca «todas»: ante la duda se
    /// muestra de menos, no de más.
    public static func delPaciente(_ citas: [Appointment], ownerId: String) -> [Appointment] {
        let uid = ownerId.trimmed
        guard !uid.isEmpty else { return [] }
        return citas
            .filter { $0.ownerId.trimmed == uid }
            .sorted(by: compararDescendente)
    }

    /// Comparación §6.4: fecha y hora descendentes.
    public static func compararDescendente(_ a: Appointment, _ b: Appointment) -> Bool {
        let fa = a.date.trimmed, fb = b.date.trimmed
        if fa != fb { return fa > fb }
        let ha = a.time.trimmed, hb = b.time.trimmed
        if ha != hb { return ha > hb }
        return a.createdAt > b.createdAt
    }

    /// Citas de la agenda del médico (`doctorId`), para la pestaña «Mi Agenda».
    public static func delMedico(_ citas: [Appointment], doctorId: String) -> [Appointment] {
        let id = doctorId.trimmed
        guard !id.isEmpty else { return [] }
        return citas.filter { $0.doctorId.trimmed == id }
    }
}
