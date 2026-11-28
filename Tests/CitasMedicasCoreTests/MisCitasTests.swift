//
//  MisCitasTests.swift
//  Regresión del bug reportado en la demo: un paciente veía citas de otros.
//

import XCTest
@testable import CitasMedicasCore

final class MisCitasTests: XCTestCase {

    private func cita(_ ownerId: String,
                      _ fecha: String,
                      _ hora: String,
                      paciente: String = "Sofia Campos",
                      status: AppointmentStatus = .confirmed,
                      id: String = UUID().uuidString) -> Appointment {
        Appointment(id: id,
                    ownerId: ownerId,
                    doctorId: "doc_02",
                    doctorName: "María González",
                    specialtyName: "Pediatría",
                    patientName: paciente,
                    patientAge: 34,
                    date: fecha,
                    time: hora,
                    status: status)
    }

    // 1 · El caso reportado: solo veo las MÍAS, no las de otros pacientes
    func test_01_soloVeoMisCitas() {
        let citas = [
            cita("uid_laura", "2026-11-27", "09:00", paciente: "Laura Jiménez"),
            cita("uid_andres", "2026-11-27", "10:00", paciente: "Andrés Molina"),
            cita("uid_carmen", "2026-11-28", "11:00", paciente: "Carmen Delgado")
        ]
        let mias = MisCitas.delPaciente(citas, ownerId: "uid_laura")
        XCTAssertEqual(mias.count, 1)
        XCTAssertEqual(mias.first?.patientName, "Laura Jiménez")
        XCTAssertTrue(mias.allSatisfy { $0.ownerId == "uid_laura" })
    }

    // 2 · Sin ownerId NO se devuelve «todas»: se devuelve vacío
    func test_02_sinOwnerIdNoDevuelveTodo() {
        let citas = [cita("uid_a", "2026-11-27", "09:00"), cita("uid_b", "2026-11-28", "10:00")]
        XCTAssertTrue(MisCitas.delPaciente(citas, ownerId: "").isEmpty)
        XCTAssertTrue(MisCitas.delPaciente(citas, ownerId: "   ").isEmpty)
    }

    // 3 · Orden fecha y hora DESCENDENTE
    func test_03_ordenDescendente() {
        let citas = [
            cita("uid_laura", "2026-11-27", "09:00"),
            cita("uid_laura", "2026-11-28", "16:00"),
            cita("uid_laura", "2026-11-27", "12:00")
        ]
        let mias = MisCitas.delPaciente(citas, ownerId: "uid_laura")
        XCTAssertEqual(mias.map(\.date), ["2026-11-28", "2026-11-27", "2026-11-27"])
        XCTAssertEqual(mias.map(\.time), ["16:00", "12:00", "09:00"])
    }

    // 4 · Las citas de otros NO se cuelan ni aunque compartan doctor
    func test_04_mismoDoctorDistintoPaciente() {
        let citas = [
            cita("uid_laura", "2026-11-27", "09:00", paciente: "Laura"),
            cita("uid_sofia", "2026-11-27", "09:00", paciente: "Sofia")
        ]
        XCTAssertEqual(MisCitas.delPaciente(citas, ownerId: "uid_laura").count, 1)
    }

    // 5 · El médico sí filtra por doctorId, no por ownerId
    func test_05_medicoFiltraPorDoctorId() {
        let citas = [
            Appointment(ownerId: "uid_a", doctorId: "doc_02", doctorName: "X",
                        specialtyName: "Pediatría", patientName: "A", patientAge: 30,
                        date: "2026-11-27", time: "09:00", status: .confirmed),
            Appointment(ownerId: "uid_b", doctorId: "doc_05", doctorName: "Y",
                        specialtyName: "Neurología", patientName: "B", patientAge: 40,
                        date: "2026-11-27", time: "10:00", status: .confirmed)
        ]
        let agenda = MisCitas.delMedico(citas, doctorId: "doc_02")
        XCTAssertEqual(agenda.count, 1)
        XCTAssertEqual(agenda.first?.patientName, "A")
    }

    // 6 · Los espacios sobrantes en ownerId no rompen la comparación
    func test_06_trimEnOwnerId() {
        let citas = [cita(" uid_laura ", "2026-11-27", "09:00")]
        XCTAssertEqual(MisCitas.delPaciente(citas, ownerId: "uid_laura").count, 1)
    }

    // 7 · Lista vacía y uid sin citas
    func test_07_listaVacia() {
        XCTAssertTrue(MisCitas.delPaciente([], ownerId: "uid_laura").isEmpty)
        XCTAssertTrue(MisCitas.delPaciente([cita("uid_otro", "2026-11-27", "09:00")],
                                           ownerId: "uid_laura").isEmpty)
    }
}
