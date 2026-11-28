//
//  ContadorDeCitasTests.swift
//  §13.1 — 12 casos obligatorios.
//

import XCTest
@testable import CitasMedicasCore

final class ContadorDeCitasTests: XCTestCase {

    let hoy    = "2026-11-27"
    let manana = "2026-11-28"
    let ayer   = "2026-11-26"

    private func cita(_ fecha: String,
                      _ estado: AppointmentStatus,
                      doctorId: String = "doc_01",
                      ownerId: String = "uid_1") -> Appointment {
        Appointment(ownerId: ownerId,
                    doctorId: doctorId,
                    doctorName: "Carlos Ramírez",
                    specialtyName: "Cardiología",
                    patientName: "Laura Jiménez",
                    patientAge: 34,
                    date: fecha,
                    time: "16:00",
                    status: estado)
    }

    // 1 · Una cita mañana + una hoy cancelada ⇒ 1 / 0  ← el caso reportado
    func test_01_mananaMasHoyCancelada() {
        let citas = [cita(manana, .cancelled), cita(manana, .confirmed)]
        let r = ContadorDeCitas.resumir(citas, hoy: hoy)
        XCTAssertEqual(r, ContadorDeCitas.Resumen(proximas: 1, deHoy: 0))
    }

    // 2 · Una cita pendiente de hoy ⇒ 0 / 1
    func test_02_pendienteDeHoy() {
        let r = ContadorDeCitas.resumir([cita(hoy, .confirmed)], hoy: hoy)
        XCTAssertEqual(r, ContadorDeCitas.Resumen(proximas: 0, deHoy: 1))
    }

    // 3 · Tres citas futuras pendientes ⇒ 3 / 0
    func test_03_tresFuturas() {
        let citas = [cita("2026-12-01", .confirmed),
                     cita("2026-12-02", .pending),
                     cita("2026-12-03", .noShow)]
        let r = ContadorDeCitas.resumir(citas, hoy: hoy)
        XCTAssertEqual(r, ContadorDeCitas.Resumen(proximas: 3, deHoy: 0))
    }

    // 4 · Una cancelada futura ⇒ 0 / 0
    func test_04_canceladaFutura() {
        let r = ContadorDeCitas.resumir([cita(manana, .cancelled)], hoy: hoy)
        XCTAssertEqual(r, .cero)
    }

    // 5 · Una atendida de hoy ⇒ 0 / 0
    func test_05_atendidaDeHoy() {
        let r = ContadorDeCitas.resumir([cita(hoy, .attended)], hoy: hoy)
        XCTAssertEqual(r, .cero)
    }

    // 6 · Una pendiente de ayer ⇒ 0 / 0
    func test_06_pendienteDeAyer() {
        let r = ContadorDeCitas.resumir([cita(ayer, .confirmed)], hoy: hoy)
        XCTAssertEqual(r, .cero)
    }

    // 7 · Lista vacía ⇒ 0 / 0
    func test_07_listaVacia() {
        XCTAssertEqual(ContadorDeCitas.resumir([], hoy: hoy), .cero)
    }

    // 8 · Lista nil ⇒ 0 / 0 sin crash
    func test_08_listaNil() {
        XCTAssertEqual(ContadorDeCitas.resumir(nil, hoy: hoy), .cero)
    }

    // 9 · Cita sin fecha ⇒ no cuenta
    func test_09_sinFecha() {
        let r = ContadorDeCitas.resumir([cita("", .confirmed)], hoy: hoy)
        XCTAssertEqual(r, .cero)
    }

    // 10 · Una cancelada de hoy ⇒ 0 / 0
    func test_10_canceladaDeHoy() {
        let r = ContadorDeCitas.resumir([cita(hoy, .cancelled)], hoy: hoy)
        XCTAssertEqual(r, .cero)
    }

    // 11 · Un noShow de hoy ⇒ 0 / 1 (cuenta como pendiente)
    func test_11_noShowDeHoy() {
        let r = ContadorDeCitas.resumir([cita(hoy, .noShow)], hoy: hoy)
        XCTAssertEqual(r, ContadorDeCitas.Resumen(proximas: 0, deHoy: 1))
    }

    // 12 · hoy() con formato yyyy-MM-dd
    func test_12_formatoDeHoy() {
        let valor = ContadorDeCitas.hoy()
        XCTAssertEqual(valor.count, 10)
        let chars = Array(valor)
        XCTAssertEqual(chars[4], "-")
        XCTAssertEqual(chars[7], "-")
    }
}
