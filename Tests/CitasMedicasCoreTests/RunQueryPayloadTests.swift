//
//  RunQueryPayloadTests.swift
//  CitasMedicasCoreTests
//
//  Regresión de los DOS bugs que impedían leer citas reales de Firestore:
//
//   · BUG A — el payload de `:runQuery` mandaba cada filtro suelto
//     (`{"field":…,"op":…}`) en vez de envuelto en `{"fieldFilter":{…}}`.
//     Firestore respondía 400 y el servicio lo devolvía como lista vacía,
//     así que «Mis Citas» salía vacía aunque hubiera citas (§6.4/§11.1).
//   · BUG B — Android escribe `status: "Completed"` y aquí no existía ese
//     alias: la cita se leía como `confirmed` (pendiente) y se podía cerrar
//     dos veces (§11.4).
//

import XCTest
@testable import CitasMedicasCore

final class RunQueryPayloadTests: XCTestCase {

    private func jsonDeLaConsulta(_ filtros: [StructuredQuery.FieldFilter]) throws -> String {
        let query = StructuredQuery(
            from: [.init(collectionId: "appointments")],
            where: .and(filtros),
            limit: 200
        )
        let data = try RequestFactory.encoder.encode(StructuredQuery.QueryBody(structuredQuery: query))
        return String(data: data, encoding: .utf8) ?? ""
    }

    // MARK: - BUG A: forma del payload

    func testFiltroVaEnvueltoEnFieldFilter() throws {
        let json = try jsonDeLaConsulta([.equal("ownerId", "uid_123")])

        XCTAssertTrue(json.contains("\"fieldFilter\""),
                      "Cada filtro debe ir dentro de `fieldFilter`, si no Firestore da 400.")
        XCTAssertTrue(json.contains("\"fieldPath\":\"ownerId\""))
        XCTAssertTrue(json.contains("\"op\":\"EQUAL\""))
        // La forma que Firestore rechazaba: `field` en la raíz del filtro.
        XCTAssertFalse(json.contains("filters\":[{\"field\":"),
                       "El filtro NO puede ir suelto en el array `filters`.")
    }

    func testFiltroSueltoUsaFieldFilterDirecto() throws {
        let query = StructuredQuery(
            from: [.init(collectionId: "appointments")],
            where: .single(.equal("doctorId", "doc_01")),
            limit: 10
        )
        let data = try RequestFactory.encoder.encode(StructuredQuery.QueryBody(structuredQuery: query))
        let json = String(data: data, encoding: .utf8) ?? ""

        XCTAssertTrue(json.contains("\"fieldFilter\""))
        XCTAssertFalse(json.contains("\"compositeFilter\""),
                       "Un solo filtro no necesita compositeFilter.")
    }

    func testLimiteYColeccionViajanEnElCuerpo() throws {
        let json = try jsonDeLaConsulta([.equal("ownerId", "x")])
        XCTAssertTrue(json.contains("\"collectionId\":\"appointments\""))
        XCTAssertTrue(json.contains("\"limit\":200"))
    }

    func testUrlDeRunQuerySinColeccionEnLaRuta() {
        let url = FirestoreURLBuilder(projectId: "p", apiKey: "k").runQuery()!.absoluteString
        XCTAssertTrue(url.hasSuffix("/documents:runQuery?key=k"),
                      "§11.1: runQuery cuelga de la base, nunca de /documents/{coleccion}.")
    }

    // MARK: - BUG B: estados que escribe Android

    func testCompletedDeAndroidSeLeeComoAtendida() {
        XCTAssertEqual(AppointmentStatus(fromFirestore: "Completed"), .attended)
        XCTAssertEqual(AppointmentStatus(fromFirestore: "COMPLETED"), .attended)
        XCTAssertEqual(AppointmentStatus(fromFirestore: "complete"), .attended)
        XCTAssertEqual(AppointmentStatus(fromFirestore: "Done"), .attended)
    }

    func testUnaCitaCompletedYaNoEsPendienteYSoloSeCierraUnaVez() {
        let atendida = AppointmentStatus(fromFirestore: "Completed")
        XCTAssertFalse(atendida.esPendiente,
                       "Una cita ya atendida no puede seguir contando como pendiente.")
        XCTAssertFalse(atendida.sePuedeAtenderElDia(fechaCita: "2026-11-28",
                                                    hoy: "2026-11-28"),
                       "§11.4: no se puede volver a cerrar una cita ya cerrada.")
    }

    func testEstadosDeAndroidQueYaExistianSiguenIgual() {
        XCTAssertEqual(AppointmentStatus(fromFirestore: "Confirmed"), .confirmed)
        XCTAssertEqual(AppointmentStatus(fromFirestore: "Cancelled"), .cancelled)
        XCTAssertEqual(AppointmentStatus(fromFirestore: "canceled"), .cancelled)
        XCTAssertEqual(AppointmentStatus(fromFirestore: "NoShow"), .noShow)
        XCTAssertEqual(AppointmentStatus(fromFirestore: "no_show"), .noShow)
    }

    func testValorDesconocidoNuncaSeDaPorAtendido() {
        // Aunque llegue basura, jamás se asume «atendida».
        XCTAssertEqual(AppointmentStatus(fromFirestore: "loquesea"), .confirmed)
        XCTAssertEqual(AppointmentStatus(fromFirestore: nil), .confirmed)
        XCTAssertNotEqual(AppointmentStatus(fromFirestore: "x"), .attended)
    }
}
