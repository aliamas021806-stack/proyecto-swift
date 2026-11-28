//
//  ExpedienteTests.swift
//  §13.4 — 8 casos. Este es el bug que destruía el expediente con un solo login.
//

import XCTest
@testable import CitasMedicasCore

final class ExpedienteTests: XCTestCase {

    private func sesionCompleta() -> User {
        User(id: "uid_1",
             firstName: "Laura",
             lastName: "Jiménez",
             email: "laura@example.com",
             phone: "+34 611 220 331",
             age: 34,
             bloodType: "O+",
             insurance: "SaludPlus",
             allergies: "Penicilina")
    }

    // 1 · Fusionar NO reemplaza un valor remoto con contenido por uno vacío
    func test_01_remotoGanaSiTieneContenido() {
        let remoto = Patient(id: "uid_1", fullName: "Laura Jiménez",
                             email: "laura@example.com", phone: "+34 611 220 331",
                             age: 34, bloodType: "O+", insurance: "SaludPlus",
                             allergies: "Penicilina",
                             camposPresentes: ["fullName", "email", "phone", "age",
                                               "bloodType", "insurance", "allergies"])
        let sesionVacia = User(id: "uid_1", firstName: "", lastName: "", email: "laura@example.com")

        let fusionado = ExpedienteMerge.fusionar(remoto: remoto, sesion: sesionVacia)
        XCTAssertEqual(fusionado.phone, "+34 611 220 331")
        XCTAssertEqual(fusionado.bloodType, "O+")
        XCTAssertEqual(fusionado.age, 34)
    }

    // 2 · Fusionar SÍ rellena un hueco remoto con el dato de la sesión
    func test_02_sesionRellenaHueco() {
        let remoto = Patient(id: "uid_1", fullName: "Laura Jiménez",
                             camposPresentes: ["fullName"])
        let fusionado = ExpedienteMerge.fusionar(remoto: remoto, sesion: sesionCompleta())
        XCTAssertEqual(fusionado.phone, "+34 611 220 331")
        XCTAssertEqual(fusionado.insurance, "SaludPlus")
    }

    // 3 · hayQueGuardar == false cuando no aporta nada nuevo
    func test_03_noHayQueGuardarSiNadaNuevo() {
        let remoto = Patient(id: "uid_1", fullName: "Laura Jiménez",
                             email: "laura@example.com", phone: "+34 611 220 331",
                             age: 34, bloodType: "O+", insurance: "SaludPlus",
                             allergies: "Penicilina",
                             camposPresentes: ["fullName", "email", "phone", "age",
                                               "bloodType", "insurance", "allergies"])
        let fusionado = ExpedienteMerge.fusionar(remoto: remoto, sesion: sesionCompleta())
        XCTAssertFalse(ExpedienteMerge.hayQueGuardar(remoto: remoto, fusionado: fusionado))
    }

    // 4 · hayQueGuardar == true cuando aporta un campo nuevo
    func test_04_hayQueGuardarSiAporta() {
        let remoto = Patient(id: "uid_1", fullName: "Laura Jiménez",
                             camposPresentes: ["fullName"])
        let fusionado = ExpedienteMerge.fusionar(remoto: remoto, sesion: sesionCompleta())
        XCTAssertTrue(ExpedienteMerge.hayQueGuardar(remoto: remoto, fusionado: fusionado))
    }

    // 5 · saveSession con phone vacío NO borra el teléfono guardado
    func test_05_phoneVacioNoBorra() {
        let store = InMemoryKeyValueStore()
        let session = SessionStore(defaults: store)
        session.saveSession(sesionCompleta())
        XCTAssertEqual(store.string(forKey: SessionStore.Keys.phone), "+34 611 220 331")

        var sinTelefono = sesionCompleta()
        sinTelefono.phone = ""
        session.saveSession(sinTelefono)
        XCTAssertEqual(store.string(forKey: SessionStore.Keys.phone), "+34 611 220 331")
    }

    // 6 · 4 logins seguidos conservan todos los datos (el bug reportado)
    func test_06_cuatroLoginsConservanDatos() {
        let store = InMemoryKeyValueStore()
        let session = SessionStore(defaults: store)

        session.saveSession(sesionCompleta())

        // El login real de Firebase no trae expediente: llega todo vacío.
        for _ in 1...4 {
            let soloCredenciales = User(id: "uid_1", firstName: "", lastName: "",
                                        email: "laura@example.com")
            session.saveSession(soloCredenciales)
        }

        XCTAssertEqual(store.string(forKey: SessionStore.Keys.name), "Laura")
        XCTAssertEqual(store.string(forKey: SessionStore.Keys.lastName), "Jiménez")
        XCTAssertEqual(store.string(forKey: SessionStore.Keys.phone), "+34 611 220 331")
        XCTAssertEqual(store.string(forKey: SessionStore.Keys.bloodType), "O+")
        XCTAssertEqual(store.string(forKey: SessionStore.Keys.insurance), "SaludPlus")
        XCTAssertEqual(store.string(forKey: SessionStore.Keys.allergies), "Penicilina")
        XCTAssertEqual(store.integer(forKey: SessionStore.Keys.age), 34)
    }

    // 7 · age == 0 no sobrescribe una edad previa
    func test_07_edadCeroNoBorra() {
        let store = InMemoryKeyValueStore()
        let session = SessionStore(defaults: store)
        session.saveSession(sesionCompleta())

        var sinEdad = sesionCompleta()
        sinEdad.age = 0
        session.saveSession(sinEdad)
        XCTAssertEqual(store.integer(forKey: SessionStore.Keys.age), 34)
    }

    // 8 · Nombre vacío en el segundo login conserva el nombre del primero
    func test_08_nombreVacioConservaPrevio() {
        let store = InMemoryKeyValueStore()
        let session = SessionStore(defaults: store)
        session.saveSession(sesionCompleta())

        var sinNombre = sesionCompleta()
        sinNombre.firstName = "   "
        session.saveSession(sinNombre)
        XCTAssertEqual(store.string(forKey: SessionStore.Keys.name), "Laura")
    }
}
