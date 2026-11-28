//
//  AuthValidatorTests.swift
//  §13.5 — 8 casos con mensajes exactos en español.
//

import XCTest
@testable import CitasMedicasCore

final class AuthValidatorTests: XCTestCase {

    func test_01_emailValido() {
        XCTAssertTrue(AuthValidator.isValidEmail("admin.demo01@example.com"))
        XCTAssertNil(AuthValidator.validateEmail("admin.demo01@example.com"))
    }

    func test_02_emailInvalido() {
        XCTAssertFalse(AuthValidator.isValidEmail("sin-arroba.com"))
        XCTAssertFalse(AuthValidator.isValidEmail("sin@dominio"))
        XCTAssertFalse(AuthValidator.isValidEmail("@example.com"))
        XCTAssertEqual(AuthValidator.validateEmail("sin@dominio"),
                       "El correo no tiene un formato válido")
    }

    func test_03_passwordCorta() {
        XCTAssertFalse(AuthValidator.isValidPassword("123"))
        XCTAssertEqual(AuthValidator.validatePassword("123"),
                       "La contraseña debe tener al menos 4 caracteres")
        XCTAssertTrue(AuthValidator.isValidPassword("1234"))
    }

    func test_04_edadLimites() {
        XCTAssertFalse(AuthValidator.isValidAge(0))
        XCTAssertTrue(AuthValidator.isValidAge(1))
        XCTAssertTrue(AuthValidator.isValidAge(120))
        XCTAssertFalse(AuthValidator.isValidAge(121))
        XCTAssertEqual(AuthValidator.validateAge(0),
                       "Ingresa una edad válida (entre 1 y 120 años)")
    }

    func test_05_nombreCorto() {
        XCTAssertFalse(AuthValidator.isValidName("La"))
        XCTAssertEqual(AuthValidator.validateName("La"), "Ingresa tu nombre completo")
        XCTAssertTrue(AuthValidator.isValidName("Laura"))
    }

    func test_06_telefonoCorto() {
        XCTAssertFalse(AuthValidator.isValidPhone("123456"))
        XCTAssertTrue(AuthValidator.isValidPhone("611 220 331"))
        XCTAssertEqual(AuthValidator.validatePhone("123456"),
                       "Ingresa un teléfono de contacto válido")
    }

    func test_07_loginCompleto() {
        XCTAssertNil(AuthValidator.validateLogin(email: "a@b.com", password: "123456"))
        XCTAssertEqual(AuthValidator.validateLogin(email: "mal", password: "123456"),
                       "El correo no tiene un formato válido")
    }

    func test_08_registroCompleto() {
        let valido = RegisterRequest(firstName: "Laura", lastName: "Jiménez",
                                     email: "laura@example.com", password: "123456",
                                     age: 34, phone: "+34 611 220 331",
                                     bloodType: "O+", insurance: "SaludPlus",
                                     allergies: "Penicilina")
        XCTAssertNil(AuthValidator.validateRegister(valido))

        var sinApellidos = valido
        sinApellidos.lastName = " "
        XCTAssertEqual(AuthValidator.validateRegister(sinApellidos), "Ingresa tus apellidos")
    }
}
