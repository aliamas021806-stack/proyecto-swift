//
//  IdDeMedicoTests.swift
//  CitasMedicasCoreTests
//
//  §6.6 — El id de la ficha de médico tiene que ser el MISMO que genera la app
//  Android, o las dos apps ven fichas distintas para la misma persona.
//

import XCTest
@testable import CitasMedicasCore

final class IdDeMedicoTests: XCTestCase {

    /// La regla que usa Android: `doc_` + correo con `@` y `.` → `_`.
    func testIdReplicaElDeAndroid() {
        XCTAssertEqual(IdDeMedico.desdeCorreo("medico.demo02@example.com"),
                       "doc_medico_demo02_example_com")
        XCTAssertEqual(IdDeMedico.desdeCorreo("medico.demo01@example.com"),
                       "doc_medico_demo01_example_com")
    }

    /// Dos altas de la misma persona producen el mismo id (no duplica fichas).
    func testEsDeterminista() {
        let a = IdDeMedico.desdeCorreo("Doctora.Nueva@Clinica.es")
        let b = IdDeMedico.desdeCorreo("  DOCTORA.NUEVA@CLINICA.ES  ")
        XCTAssertEqual(a, b)
        XCTAssertEqual(a, "doc_doctora_nueva_clinica_es")
    }

    func testCorreoVacioNoGeneraId() {
        XCTAssertEqual(IdDeMedico.desdeCorreo(""), "")
        XCTAssertEqual(IdDeMedico.desdeCorreo("   "), "")
    }

    /// Nunca debe colarse un `@` ni un `.` en la ruta del documento.
    func testIdEsSeguroParaLaRuta() {
        let id = IdDeMedico.desdeCorreo("a.b+c@d.e.com")
        XCTAssertFalse(id.contains("@"))
        XCTAssertFalse(id.contains("."))
        XCTAssertTrue(IdDeMedico.pareceFichaDeMedico(id))
    }

    /// El id del médico NO es su uid: si lo fuera, una cuenta nueva no tendría
    /// ficha y su «Mi Agenda» saldría siempre vacía.
    func testElIdNoEsElUidDeAuth() {
        let uid = "alpg2mHdixT481hWSM15aD50YGq1"
        let id = IdDeMedico.desdeCorreo("medico.demo02@example.com")
        XCTAssertNotEqual(id, uid)
    }
}
