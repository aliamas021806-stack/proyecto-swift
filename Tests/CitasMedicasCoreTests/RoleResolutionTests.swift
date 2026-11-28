//
//  RoleResolutionTests.swift
//  §13.7 — 6 casos + extras.
//

import XCTest
@testable import CitasMedicasCore

final class RoleResolutionTests: XCTestCase {

    private func ficha(id: String = "doc_medico_demo02_example_com",
                       email: String = "medico.demo02@example.com",
                       userId: String = "") -> Doctor {
        Doctor(id: id, fullName: "Ana Suárez", specialtyName: "Cardiología",
               email: email, userId: userId)
    }

    // 1 · admin gana sobre doctor y patient
    func test_01_adminGanaSobreTodo() {
        let inputs = RoleInputs(userRole: .admin,
                                userDoctorId: "doc_x",
                                doctors: [ficha()],
                                uid: "uid_admin",
                                email: "admin.demo01@example.com")
        let resultado = RoleResolver.resolver(inputs)
        XCTAssertEqual(resultado.resolution.role, .admin)
        XCTAssertNil(resultado.resolution.doctorId)
    }

    // 2 · Ficha con email coincidente ⇒ .doctor + doctorId
    func test_02_fichaPorEmail() {
        let inputs = RoleInputs(doctors: [ficha()],
                                uid: "alpg2mHdixT481hWSM15aD50YGq1",
                                email: "medico.demo02@example.com")
        let resultado = RoleResolver.resolver(inputs)
        XCTAssertEqual(resultado.resolution.role, .doctor)
        XCTAssertEqual(resultado.resolution.doctorId, "doc_medico_demo02_example_com")
        XCTAssertEqual(resultado.reclamarFicha, "doc_medico_demo02_example_com")
        XCTAssertTrue(resultado.escribirPerfil)
    }

    // 2b · El correo se compara sin distinguir mayúsculas
    func test_02b_emailCaseInsensitive() {
        let inputs = RoleInputs(doctors: [ficha()],
                                uid: "uid_medico",
                                email: "MEDICO.DEMO02@EXAMPLE.COM")
        XCTAssertEqual(RoleResolver.resolver(inputs).resolution.role, .doctor)
    }

    // 3 · Ficha ya reclamada por OTRO uid ⇒ no se vincula
    func test_03_fichaReclamadaPorOtro() {
        let inputs = RoleInputs(doctors: [ficha(userId: "uid_de_otra_persona")],
                                uid: "uid_medico",
                                email: "medico.demo02@example.com")
        let resultado = RoleResolver.resolver(inputs)
        XCTAssertEqual(resultado.resolution.role, .patient)
        XCTAssertNil(resultado.reclamarFicha)
    }

    // 4 · Sin ficha y sin perfil ⇒ .patient
    func test_04_sinFichaNiPerfil() {
        let inputs = RoleInputs(doctors: [], uid: "uid_x", email: "nadie@example.com")
        let resultado = RoleResolver.resolver(inputs)
        XCTAssertEqual(resultado.resolution.role, .patient)
        XCTAssertFalse(resultado.escribirPerfil)
    }

    // 5 · role desconocido ⇒ .patient (normalización)
    func test_05_roleDesconocido() {
        XCTAssertEqual(UserRole(fromFirestore: "SUPERUSUARIO"), .patient)
        XCTAssertEqual(UserRole(fromFirestore: nil), .patient)
        XCTAssertEqual(UserRole(fromFirestore: "  ADMIN "), .admin)
        // Y aun llegando como texto, un admin sigue ganando:
        let inputs = RoleInputs(userRole: UserRole(fromFirestore: " ADmin "),
                                doctors: [],
                                uid: "u", email: "a@b.com")
        XCTAssertEqual(RoleResolver.resolver(inputs).resolution.role, .admin)
    }

    // 6 · Registro como médico sin ficha ⇒ aviso y .patient
    func test_06_registroMedicoSinFicha() {
        let inputs = RoleInputs(doctors: [], uid: "uid_nuevo",
                                email: "nuevo@example.com",
                                seRegistroComoMedico: true)
        let resultado = RoleResolver.resolver(inputs)
        XCTAssertEqual(resultado.resolution.role, .patient)
        XCTAssertEqual(resultado.aviso, RegisterUseCase.avisoMedicoSinFicha)
    }

    // Extra · Ficha ya reclamada por el mismo uid ⇒ no se vuelve a escribir
    func test_07_fichaYaReclamadaPorMi() {
        let inputs = RoleInputs(userRole: .doctor,
                                userDoctorId: "doc_medico_demo02_example_com",
                                doctors: [ficha(userId: "uid_medico")],
                                uid: "uid_medico",
                                email: "medico.demo02@example.com")
        let resultado = RoleResolver.resolver(inputs)
        XCTAssertEqual(resultado.resolution.role, .doctor)
        XCTAssertNil(resultado.reclamarFicha)
        XCTAssertFalse(resultado.escribirPerfil)
    }

    // Extra · Precedencia declarada
    func test_08_precedencia() {
        XCTAssertGreaterThan(UserRole.admin.precedence, UserRole.doctor.precedence)
        XCTAssertGreaterThan(UserRole.doctor.precedence, UserRole.patient.precedence)
    }
}
