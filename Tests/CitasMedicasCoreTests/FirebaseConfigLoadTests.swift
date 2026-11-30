//
//  FirebaseConfigLoadTests.swift
//  CitasMedicasCoreTests
//
//  §4 — La app debe degradar a MODO DEMO si faltan credenciales, y activar
//  Firebase si están. Aquí se prueba la carga desde un `.plist` real en disco,
//  incluido el caso de un build setting sin resolver (`$(FIREBASE_API_KEY)`).
//

import XCTest
@testable import CitasMedicasCore

final class FirebaseConfigLoadTests: XCTestCase {

    private var carpeta: URL!
    private var bundle: Bundle!

    override func setUpWithError() throws {
        FirebaseConfig.reset()
        carpeta = FileManager.default.temporaryDirectory
            .appendingPathComponent("cfg-\(UUID().uuidString).bundle")
        try FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
        bundle = Bundle(url: carpeta)
        XCTAssertNotNil(bundle, "No se pudo crear el bundle de prueba.")
    }

    override func tearDownWithError() throws {
        FirebaseConfig.reset()
        try? FileManager.default.removeItem(at: carpeta)
    }

    private func escribirPlist(_ valores: [String: String]) throws {
        let datos = try PropertyListSerialization.data(fromPropertyList: valores,
                                                       format: .xml,
                                                       options: 0)
        try datos.write(to: carpeta.appendingPathComponent("FirebaseCredentials.plist"))
    }

    func testPlisCompletoActivaFirebase() throws {
        try escribirPlist([
            "FIREBASE_PROJECT_ID": "citas-medicas-e19ca",
            "FIREBASE_API_KEY": "AIzaSyClaveReal",
            "FIREBASE_APP_ID": "1:123:ios:abc",
            "FIREBASE_DATABASE_ID": "(default)",
        ])

        let cargado = FirebaseConfig.load(from: bundle)

        XCTAssertTrue(cargado)
        XCTAssertTrue(FirebaseConfig.isEnabled, "Con projectId y apiKey debe activarse Firebase.")
        XCTAssertEqual(FirebaseConfig.projectId, "citas-medicas-e19ca")
        XCTAssertEqual(FirebaseConfig.apiKey, "AIzaSyClaveReal")
        XCTAssertEqual(FirebaseConfig.appId, "1:123:ios:abc")
        XCTAssertEqual(FirebaseConfig.describeModeLabel, "Conectado a Firebase (citas-medicas-e19ca)")
    }

    func testPlaceholderSinResolverDegradaAModoDemo() throws {
        // Es lo que deja Xcode si el xcconfig no está aplicado.
        try escribirPlist([
            "FIREBASE_PROJECT_ID": "$(FIREBASE_PROJECT_ID)",
            "FIREBASE_API_KEY": "$(FIREBASE_API_KEY)",
        ])

        XCTAssertFalse(FirebaseConfig.load(from: bundle),
                       "Un placeholder no es una credencial válida.")
        XCTAssertFalse(FirebaseConfig.isEnabled, "Debe quedarse en modo demo (no romperse).")
        XCTAssertEqual(FirebaseConfig.apiKey, "")
    }

    func testSinPlistDegradaAModoDemo() {
        XCTAssertFalse(FirebaseConfig.load(from: bundle))
        XCTAssertFalse(FirebaseConfig.isEnabled)
    }

    func testDatabaseIdVacioSeNormalizaAlDefault() throws {
        try escribirPlist([
            "FIREBASE_PROJECT_ID": "p",
            "FIREBASE_API_KEY": "k",
            "FIREBASE_DATABASE_ID": "",
        ])

        XCTAssertTrue(FirebaseConfig.load(from: bundle))
        XCTAssertEqual(FirebaseConfig.databaseId, "(default)")
        XCTAssertTrue(FirebaseConfig.runQueryURL.absoluteString
            .contains("/databases/(default)/documents:runQuery"),
            "§11.1: runQuery debe colgar de la base, no de una colección.")
    }

    func testURLDeRunQueryEsLaQueExigeEl11_1() {
        FirebaseConfig.configure(projectId: "p", apiKey: "k")
        let url = FirebaseConfig.runQueryURL.absoluteString

        XCTAssertTrue(url.hasSuffix("/documents:runQuery"))
        XCTAssertFalse(url.contains("/documents/appointments"),
                       "§11.1: nunca debe construirse como /documents/{coleccion}:runQuery")
    }
}
