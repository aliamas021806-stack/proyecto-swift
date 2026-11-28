//
//  FirestoreContractTests.swift
//  §13.6 — 8 casos de contrato sobre los DTO, sin red.
//

import XCTest
@testable import CitasMedicasCore

final class FirestoreContractTests: XCTestCase {

    private func doc(_ fields: [String: FirestoreValue],
                     name: String = "projects/p/databases/(default)/documents/appointments/abc123") -> FirestoreDocument {
        FirestoreDocument(name: name, fields: fields)
    }

    // 1 · integerValue "34" ⇒ patientAge == 34 (viaja como String)
    func test_01_integerValueComoTexto() {
        let documento = doc([
            "patientAge": .init(integerValue: "34"),
            "doctorId": .string("doc_01")
        ])
        let cita = FirestoreMappers.appointment(from: documento)
        XCTAssertEqual(cita.patientAge, 34)
    }

    // 2 · Campo ausente ⇒ valor por defecto, NO crash ni nil inesperado
    func test_02_campoAusente() {
        let documento = doc(["doctorId": .string("doc_01")])
        let cita = FirestoreMappers.appointment(from: documento)
        XCTAssertEqual(cita.patientAge, 0)
        XCTAssertEqual(cita.reason, "")
        XCTAssertEqual(cita.status, .confirmed)   // estado neutro
    }

    // 3 · `documents` ausente ⇒ [], no error
    func test_03_documentsAusente() throws {
        let json = Data("{}".utf8)
        let respuesta = try JSONDecoder().decode(FirestoreListResponse.self, from: json)
        XCTAssertTrue(respuesta.safeDocuments.isEmpty)
    }

    // 4 · QueryResult sin `document` ⇒ se filtra y no rompe
    func test_04_queryResultSinDocumento() throws {
        let json = Data("""
        [{"readTime":"2026-11-27T10:00:00Z"},
         {"document":{"name":"projects/p/databases/(default)/documents/appointments/a1",
                      "fields":{"doctorId":{"stringValue":"doc_01"}}}}]
        """.utf8)
        let resultados = try JSONDecoder().decode([FirestoreQueryResult].self, from: json)
        let docs = resultados.compactMap { $0.document }.filter { !$0.isEmptyResult }
        XCTAssertEqual(docs.count, 1)
    }

    // 5 · status "no_show" ⇒ .noShow
    func test_05_statusNoShowNormalizado() {
        XCTAssertEqual(AppointmentStatus(fromFirestore: "no_show"), .noShow)
        XCTAssertEqual(AppointmentStatus(fromFirestore: "No Show"), .noShow)
        XCTAssertEqual(AppointmentStatus(fromFirestore: "NoShow"), .noShow)
    }

    // 6 · status desconocido ⇒ .confirmed (nunca attended por accidente)
    func test_06_statusDesconocido() {
        XCTAssertEqual(AppointmentStatus(fromFirestore: "DESCONOCIDO"), .confirmed)
        XCTAssertEqual(AppointmentStatus(fromFirestore: ""), .confirmed)
        XCTAssertEqual(AppointmentStatus(fromFirestore: nil), .confirmed)
    }

    // 7 · `name` completo ⇒ se extrae el id corto
    func test_07_idCortoDesdeName() {
        let documento = doc([:],
            name: "projects/citas-medicas-e19ca/databases/(default)/documents/doctors/doc_medico_demo02_example_com")
        XCTAssertEqual(documento.shortId, "doc_medico_demo02_example_com")
    }

    // 8 · toDocument emite EXACTAMENTE los 11 campos de §3.3
    func test_08_toDocumentCamposExactos() {
        let cita = Appointment(id: "local1",
                               remoteId: "remoto1",
                               ownerId: "uid_paciente",
                               doctorId: "doc_medico_demo02_example_com",
                               doctorName: "Ana Suárez",
                               specialtyName: "Cardiología",
                               patientName: "Sofia Campos",
                               patientAge: 34,
                               date: "2026-11-27",
                               time: "16:00",
                               status: .cancelled,
                               reason: "Revisión",
                               createdAt: 1764000000000)

        let campos = FirestoreMappers.toDocument(cita)
        let esperados: Set<String> = ["ownerId", "doctorId", "doctorName", "specialtyName",
                                     "patientName", "patientAge", "date", "time",
                                     "status", "reason", "createdAt"]
        XCTAssertEqual(Set(campos.keys), esperados)
        XCTAssertEqual(campos.count, 11)
        XCTAssertNil(campos["id"], "El id no se escribe: es la ruta del documento")
        XCTAssertEqual(campos["patientAge"]?.integerValue, "34")
        XCTAssertEqual(campos["status"]?.stringValue, "Cancelled")
        XCTAssertEqual(campos["createdAt"]?.integerValue, "1764000000000")
    }

    // Extra · PATCH siempre lleva updateMask (§11.2)
    func test_09_patchConUpdateMask() {
        let builder = FirestoreURLBuilder(projectId: "p", apiKey: "k")
        let url = builder.documentForUpdate("appointments", "abc",
                                            fieldPaths: ["status", "reason"])?.absoluteString ?? ""
        XCTAssertTrue(url.contains("updateMask.fieldPaths=status"))
        XCTAssertTrue(url.contains("updateMask.fieldPaths=reason"))
    }

    // Extra · Un PATCH sin campos no se construye (falla en vez de borrar todo)
    func test_10_patchSinCamposEsInvalido() {
        let builder = FirestoreURLBuilder(projectId: "p", apiKey: "k")
        XCTAssertNil(builder.documentForUpdate("appointments", "abc", fieldPaths: []))
    }

    // Extra · Alias aceptados en doctors (`name`, `icon`/`emoji`)
    func test_11_aliasDeCampos() {
        let doctor = FirestoreMappers.doctor(from: FirestoreDocument(
            name: "projects/p/databases/(default)/documents/doctors/doc_01",
            fields: ["name": .string("Carlos Ramírez")]
        ))
        XCTAssertEqual(doctor.fullName, "Carlos Ramírez")

        let especialidad = FirestoreMappers.specialty(from: FirestoreDocument(
            name: "projects/p/databases/(default)/documents/specialties/esp_01",
            fields: ["name": .string("Cardiología"), "emoji": .string("🫀")]
        ))
        XCTAssertEqual(especialidad.iconEmoji, "🫀")
    }

    // Extra · Los errores de Firestore se traducen, nunca el código crudo
    func test_12_erroresTraducidos() {
        XCTAssertEqual(APIError.firestore(status: 403, message: "PERMISSION_DENIED").mensaje,
                       "Las Reglas de seguridad de Firestore bloquean la lectura.")
        XCTAssertFalse(APIError.firestore(status: 403, message: "PERMISSION_DENIED").mensaje.contains("PERMISSION_DENIED"))
        XCTAssertEqual(APIError.auth("EMAIL_NOT_FOUND").mensaje,
                       "No hay ninguna cuenta con ese correo")
        XCTAssertEqual(APIError.auth("INVALID_PASSWORD").mensaje,
                       "La contraseña no es correcta")
    }
}
