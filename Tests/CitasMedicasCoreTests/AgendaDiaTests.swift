//
//  AgendaDiaTests.swift
//  §13.2 — 14 casos: la agenda del médico solo muestra el día consultado.
//

import XCTest
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import CitasMedicasCore

final class AgendaDiaTests: XCTestCase {

    let hoy = "2026-11-27"
    let manana = "2026-11-28"
    let ayer = "2026-11-26"

    private func cita(_ fecha: String, _ estado: AppointmentStatus, hora: String = "16:00",
                      paciente: String = "Sofia Campos", id: String = UUID().uuidString) -> Appointment {
        Appointment(id: id,
                    ownerId: "uid_paciente",
                    doctorId: "doc_medico_demo02_example_com",
                    doctorName: "Ana Suá rez",
                    specialtyName: "Cardiología",
                    patientName: paciente,
                    patientAge: 34,
                    date: fecha,
                    time: hora,
                    status: estado)
    }

    // 1 · Una cita cancelada el 27 no aparece en ningún grupo del 27
    func test_01_canceladaNoAparece() {
        let citas = [cita(hoy, .cancelled)]
        XCTAssertTrue(AgendaDia.pendientes(citas, dia: hoy).isEmpty)
        XCTAssertTrue(AgendaDia.atendidas(citas, dia: hoy).isEmpty)
        XCTAssertEqual(AgendaDia.canceladas(citas, dia: hoy).count, 1)
    }

    // 2 · Una cita del 28 no aparece al consultar el 27
    func test_02_mananaNoApareceHoy() {
        let citas = [cita(manana, .confirmed)]
        XCTAssertTrue(AgendaDia.pendientes(citas, dia: hoy).isEmpty)
    }

    // 3 · Una cita del 28 sí aparece al consultar el 28
    func test_03_mananaApareceManana() {
        let citas = [cita(manana, .confirmed)]
        XCTAssertEqual(AgendaDia.pendientes(citas, dia: manana).count, 1)
    }

    // 4 · pendientes(27) excluye attended y cancelled
    func test_04_pendientesExcluyeCerradas() {
        let citas = [cita(hoy, .attended), cita(hoy, .cancelled), cita(hoy, .confirmed)]
        let pendientes = AgendaDia.pendientes(citas, dia: hoy)
        XCTAssertEqual(pendientes.count, 1)
        XCTAssertEqual(pendientes.first?.status, .confirmed)
    }

    // 5 · atendidas(27) solo devuelve .attended del 27
    func test_05_atendidasSoloDelDia() {
        let citas = [cita(hoy, .attended), cita(manana, .attended)]
        let atendidas = AgendaDia.atendidas(citas, dia: hoy)
        XCTAssertEqual(atendidas.count, 1)
        XCTAssertEqual(atendidas.first?.date, hoy)
    }

    // 6 · canceladas(27) solo devuelve .cancelled del 27
    func test_06_canceladasSoloDelDia() {
        let citas = [cita(hoy, .cancelled), cita(manana, .cancelled)]
        XCTAssertEqual(AgendaDia.canceladas(citas, dia: hoy).count, 1)
    }

    // 7 · Una pendiente de ayer no se cuela en la agenda de hoy
    func test_07_ayerNoSeCuela() {
        let citas = [cita(ayer, .confirmed)]
        XCTAssertTrue(AgendaDia.pendientes(citas, dia: hoy).isEmpty)
    }

    // 8 · noShow aparece en pendientes
    func test_08_noShowEsPendiente() {
        let citas = [cita(hoy, .noShow)]
        XCTAssertEqual(AgendaDia.pendientes(citas, dia: hoy).count, 1)
    }

    // 9 · Orden ascendente por hora dentro del día
    func test_09_ordenAscendente() {
        let citas = [cita(hoy, .confirmed, hora: "16:00"),
                     cita(hoy, .confirmed, hora: "08:00"),
                     cita(hoy, .confirmed, hora: "12:00")]
        let horas = AgendaDia.pendientes(citas, dia: hoy).map(\.time)
        XCTAssertEqual(horas, ["08:00", "12:00", "16:00"])
    }

    // 10 · La sugerencia de otras fechas ignora canceladas y atendidas
    func test_10_sugerenciaIgnoraCerradas() {
        let citas = [cita(manana, .cancelled), cita(manana, .attended)]
        XCTAssertTrue(AgendaDia.pendientesEnOtrasFechas(citas, dia: hoy).isEmpty)
    }

    // 11 · La sugerencia ignora las del mismo día consultado
    func test_11_sugerenciaIgnoraMismoDia() {
        let citas = [cita(hoy, .confirmed)]
        XCTAssertTrue(AgendaDia.pendientesEnOtrasFechas(citas, dia: hoy).isEmpty)
    }

    // 12 · Día sin citas ⇒ 0 en los tres grupos
    func test_12_diaSinCitas() {
        let snap = AgendaDia.snapshot([], dia: hoy)
        XCTAssertEqual(snap.pendientes.count, 0)
        XCTAssertEqual(snap.atendidas.count, 0)
        XCTAssertEqual(snap.canceladas.count, 0)
    }

    // 13 · Día con solo canceladas ⇒ canceladas == 1, pendientes == 0
    func test_13_diaSoloCanceladas() {
        let snap = AgendaDia.snapshot([cita(hoy, .cancelled)], dia: hoy)
        XCTAssertEqual(snap.canceladas.count, 1)
        XCTAssertEqual(snap.pendientes.count, 0)
        XCTAssertEqual(AgendaDia.estadoVacio(snap), .todasCanceladas(1))
    }

    // 14 · runQuery con [] ⇒ lista vacía, no error
    func test_14_runQueryVacioNoEsError() async throws {
        let servicio = FirestoreRestService(
            client: StubHTTPClient(status: 200, body: Data("[]".utf8)),
            urls: FirestoreURLBuilder(projectId: "p", apiKey: "k"),
            tokenStore: nil
        )
        let docs = try await servicio.runQuery(collection: "appointments")
        XCTAssertTrue(docs.isEmpty)
    }

    // Extra · La URL de runQuery cuelga de la base, nunca de la colección (§11.1)
    func test_15_runQueryURLNoIncluyeColeccion() {
        let builder = FirestoreURLBuilder(projectId: "citas-medicas-e19ca", apiKey: "k")
        let url = builder.runQuery()?.absoluteString ?? ""
        XCTAssertTrue(url.contains("/documents:runQuery"))
        XCTAssertFalse(url.contains("/documents/appointments:runQuery"))
        XCTAssertTrue(url.contains("projects/citas-medicas-e19ca"))
    }
}

// MARK: - Stub de red compartido

struct StubHTTPClient: HTTPClient {
    let status: Int
    let body: Data
    var error: Error?

    init(status: Int, body: Data, error: Error? = nil) {
        self.status = status
        self.body = body
        self.error = error
    }

    func send(_ request: URLRequest) async throws -> HTTPResponse {
        if let error { throw error }
        return HTTPResponse(status: status, data: body)
    }
}

// MARK: - §13.9 Refuerzo: más casos que deben romperse si se quita el filtro de fecha

extension AgendaDiaTests {

    private func citaExtra(_ fecha: String, _ estado: AppointmentStatus,
                           hora: String, paciente: String) -> Appointment {
        Appointment(ownerId: "uid_paciente",
                    doctorId: "doc_medico_demo02_example_com",
                    doctorName: "Ana Suárez",
                    specialtyName: "Cardiología",
                    patientName: paciente,
                    patientAge: 34,
                    date: fecha,
                    time: hora,
                    status: estado)
    }

    func test_16_snapshotDel27NoIncluyeEl28() {
        let citas = [citaExtra(hoy, .confirmed, hora: "10:00", paciente: "A"),
                     citaExtra(manana, .confirmed, hora: "16:00", paciente: "Sofia Campos")]
        let snap = AgendaDia.snapshot(citas, dia: hoy)
        XCTAssertEqual(snap.pendientes.count, 1)
        XCTAssertEqual(snap.pendientes.first?.patientName, "A")
        XCTAssertEqual(snap.total, 1, "El 28 no debe contar en el día 27")
    }

    func test_17_noShowDeOtroDiaNoEntraEnHoy() {
        let citas = [citaExtra(manana, .noShow, hora: "09:00", paciente: "B")]
        XCTAssertTrue(AgendaDia.pendientes(citas, dia: hoy).isEmpty)
    }

    func test_18_pendienteYSoloEseDia() {
        let citas = [citaExtra(hoy, .pending, hora: "11:00", paciente: "C"),
                     citaExtra(ayer, .pending, hora: "11:00", paciente: "D"),
                     citaExtra(manana, .pending, hora: "11:00", paciente: "E")]
        let pendientes = AgendaDia.pendientes(citas, dia: hoy)
        XCTAssertEqual(pendientes.count, 1)
        XCTAssertEqual(pendientes.first?.patientName, "C")
    }

    func test_19_estadoVacioDiaSinCitasConProximaEnOtraFecha() {
        let citas = [citaExtra(manana, .confirmed, hora: "16:00", paciente: "Sofia Campos")]
        let snap = AgendaDia.snapshot(citas, dia: hoy)
        let estado = AgendaDia.estadoVacio(snap)
        guard case .proximaEnOtraFecha = estado else {
            return XCTFail("Se esperaba .proximaEnOtraFecha y llegó \(estado)")
        }
    }

    func test_20_estadoVacioSinNada() {
        let snap = AgendaDia.snapshot([], dia: hoy)
        XCTAssertEqual(AgendaDia.estadoVacio(snap), .sinCitas)
    }
}
