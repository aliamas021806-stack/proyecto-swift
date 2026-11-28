//
//  MockData.swift
//  §8 — Datos de demostración deterministas (8 especialidades, 10 médicos).
//

import Foundation
import CitasMedicasCore

enum MockData {

    static let especialidades: [Specialty] = [
        Specialty(id: "esp_01", name: "Cardiología", iconEmoji: "🫀", description: "Diagnóstico y tratamiento de enfermedades del corazón", doctorCount: 3),
        Specialty(id: "esp_02", name: "Pediatría", iconEmoji: "🧒", description: "Atención médica integral para niños y adolescentes", doctorCount: 2),
        Specialty(id: "esp_03", name: "Dermatología", iconEmoji: "🧴", description: "Cuidado de la piel, cabello y uñas", doctorCount: 2),
        Specialty(id: "esp_04", name: "Traumatología", iconEmoji: "🦴", description: "Lesiones del sistema músculo-esquelético", doctorCount: 2),
        Specialty(id: "esp_05", name: "Neurología", iconEmoji: "🧠", description: "Trastornos del sistema nervioso central y periférico", doctorCount: 2),
        Specialty(id: "esp_06", name: "Medicina General", iconEmoji: "🩺", description: "Atención primaria y consulta general", doctorCount: 3),
        Specialty(id: "esp_07", name: "Ginecología", iconEmoji: "🌸", description: "Salud reproductiva y femenina", doctorCount: 2),
        Specialty(id: "esp_08", name: "Oftalmología", iconEmoji: "👁️", description: "Cuidado de la visión y enfermedades oculares", doctorCount: 2)
    ]

    static let doctores: [Doctor] = [
        Doctor(id: "doc_01", fullName: "Carlos Ramírez", specialtyId: "esp_01", specialtyName: "Cardiología",
               bio: "Cardiólogo intervencionista con amplia experiencia en arritmias y prevención cardiovascular.",
               rating: 4.8, yearsExperience: 15, age: 52, consultationFee: 45,
               hospital: "Hospital Central Vitalis", email: "carlos.ramirez@example.com"),
        Doctor(id: "doc_02", fullName: "María González", specialtyId: "esp_02", specialtyName: "Pediatría",
               bio: "Pediatra dedicada al desarrollo infantil y vacunación. Paciente y cercana con los más pequeños.",
               rating: 4.9, yearsExperience: 12, age: 44, consultationFee: 35,
               hospital: "Clínica Infantil Aurora",
               email: "medico.demo02@example.com",
               userId: "alpg2mHdixT481hWSM15aD50YGq1", phone: "+34 699 111 222"),
        Doctor(id: "doc_03", fullName: "Andrea López", specialtyId: "esp_03", specialtyName: "Dermatología",
               bio: "Especialista en dermatología clínica y estética, tratamiento del acné y cuidado del melanoma.",
               rating: 4.7, yearsExperience: 10, age: 39, consultationFee: 40,
               hospital: "Centro DermaSalud", email: "andrea.lopez@example.com"),
        Doctor(id: "doc_04", fullName: "Javier Moreno", specialtyId: "esp_04", specialtyName: "Traumatología",
               bio: "Traumatólogo especializado en lesiones deportivas y cirugía de rodilla.",
               rating: 4.6, yearsExperience: 14, age: 47, consultationFee: 50,
               hospital: "Hospital Central Vitalis", email: "javier.moreno@example.com"),
        Doctor(id: "doc_05", fullName: "Lucía Fernández", specialtyId: "esp_05", specialtyName: "Neurología",
               bio: "Neuróloga con enfoque en epilepsia, cefaleas y trastornos del movimiento.",
               rating: 4.9, yearsExperience: 18, age: 55, consultationFee: 55,
               hospital: "Instituto NeuroVida", email: "lucia.fernandez@example.com"),
        Doctor(id: "doc_06", fullName: "Diego Torres", specialtyId: "esp_06", specialtyName: "Medicina General",
               bio: "Médico general orientado a la prevención y seguimiento de enfermedades crónicas.",
               rating: 4.5, yearsExperience: 8, age: 36, consultationFee: 25,
               hospital: "Centro Médico Familiar", email: "diego.torres@example.com"),
        Doctor(id: "doc_07", fullName: "Sofía Herrera", specialtyId: "esp_07", specialtyName: "Ginecología",
               bio: "Ginecóloga y obstetra, control prenatal y salud reproductiva de la mujer.",
               rating: 4.8, yearsExperience: 13, age: 45, consultationFee: 42,
               hospital: "Clínica Mujer & Vida", email: "sofia.herrera@example.com"),
        Doctor(id: "doc_08", fullName: "Pablo Castro", specialtyId: "esp_08", specialtyName: "Oftalmología",
               bio: "Oftalmólogo especializado en cataratas, glaucoma y cirugía refractiva láser.",
               rating: 4.7, yearsExperience: 16, age: 49, consultationFee: 48,
               hospital: "Instituto Ocular Visio", email: "pablo.castro@example.com"),
        Doctor(id: "doc_09", fullName: "Elena Ruiz", specialtyId: "esp_01", specialtyName: "Cardiología",
               bio: "Cardióloga clínica enfocada en hipertensión y rehabilitación cardíaca.",
               rating: 4.6, yearsExperience: 9, age: 38, consultationFee: 43,
               hospital: "Hospital del Corazón", email: "elena.ruiz@example.com"),
        Doctor(id: "doc_10", fullName: "Miguel Ángel Díaz", specialtyId: "esp_06", specialtyName: "Medicina General",
               bio: "Medicina general y urgencias, atención rápida y diagnóstico oportuno.",
               rating: 4.4, yearsExperience: 6, age: 34, consultationFee: 22,
               hospital: "Centro Médico Familiar", email: "miguel.diaz@example.com")
    ]

    /// §8.4 — Slots deterministas: domingos cerrados, sin 13:00 ni 14:00.
    static func slots(doctorId: String, desde hoy: String = DateISO.hoy()) -> [TimeSlot] {
        var resultado: [TimeSlot] = []
        for day in 0..<7 {
            let fecha = DateISO.adding(days: day, to: hoy)
            if DateISO.esDomingo(fecha) { continue }
            for (i, hora) in HorarioConsulta.horas.enumerated() {
                // Se guardan las 9 horas; `available` marca las que quedan libres.
                let disponible = ((day * 7 + i) % 4) != 0
                resultado.append(TimeSlot(id: "slot_\(doctorId)_\(fecha)_\(hora.replacingOccurrences(of: ":", with: ""))",
                                          doctorId: doctorId,
                                          date: fecha,
                                          time: hora,
                                          available: disponible))
            }
        }
        return resultado
    }

    /// Citas de ejemplo para que el modo demo tenga contenido (§15).
    static func citasDemo(hoy: String = DateISO.hoy()) -> [Appointment] {
        let ayer = DateISO.adding(days: -1, to: hoy)
        let manana = DateISO.adding(days: 1, to: hoy)
        return [
            Appointment(id: "demo_1", ownerId: "uid_sofia_demo", doctorId: "doc_02",
                        doctorName: "María González", specialtyName: "Pediatría",
                        patientName: "Sofia Campos", patientAge: 34,
                        date: ayer, time: "16:00", status: .cancelled, reason: "Revisión"),
            Appointment(id: "demo_2", ownerId: "uid_sofia_demo", doctorId: "doc_02",
                        doctorName: "María González", specialtyName: "Pediatría",
                        patientName: "Sofia Campos", patientAge: 34,
                        date: manana, time: "16:00", status: .confirmed, reason: "Control"),
            Appointment(id: "demo_3", ownerId: "uid_paciente_demo", doctorId: "doc_02",
                        doctorName: "María González", specialtyName: "Pediatría",
                        patientName: "Laura Jiménez", patientAge: 34,
                        date: hoy, time: "09:00", status: .confirmed, reason: "Dolor de cabeza"),
            Appointment(id: "demo_4", ownerId: "uid_andres_demo", doctorId: "doc_02",
                        doctorName: "María González", specialtyName: "Pediatría",
                        patientName: "Andrés Molina", patientAge: 47,
                        date: hoy, time: "10:00", status: .attended),
            Appointment(id: "demo_5", ownerId: "uid_paciente_demo", doctorId: "doc_01",
                        doctorName: "Carlos Ramírez", specialtyName: "Cardiología",
                        patientName: "Laura Jiménez", patientAge: 34,
                        date: hoy, time: "12:00", status: .noShow),
            // Futura del paciente demo → chip «Programada» y sin botones.
            Appointment(id: "demo_6", ownerId: "uid_paciente_demo", doctorId: "doc_01",
                        doctorName: "Carlos Ramírez", specialtyName: "Cardiología",
                        patientName: "Laura Jiménez", patientAge: 34,
                        date: manana, time: "10:00", status: .confirmed, reason: "Chequeo"),
            // Futura de OTRO paciente (Carmen) → no debe salir en «Mis Citas».
            Appointment(id: "demo_7", ownerId: "uid_carmen_demo", doctorId: "doc_01",
                        doctorName: "Carlos Ramírez", specialtyName: "Cardiología",
                        patientName: "Carmen Delgado", patientAge: 29,
                        date: manana, time: "11:00", status: .confirmed, reason: "Control")
        ]
    }
}
