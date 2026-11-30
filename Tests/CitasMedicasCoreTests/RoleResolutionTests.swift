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

    // 3 · Ficha con un `userId` viejo/ajeno, pero MISMO correo ⇒ sigue siendo mía.
    //
    // ⚠️ Este caso estaba escrito al revés. Antes se esperaba `.patient` porque
    // `matchesAccount` cortaba en `if isLinked { return userId == uid }`, así que
    // cualquier ficha que ya tuviera un `userId` escrito (aunque fuera un
    // marcador viejo como «111») dejaba de coincidir por correo PARA SIEMPRE.
    //
    // Ese era exactamente el bug del usuario: «me registré como médico con el
    // correo de mi ficha y la app me dice que soy paciente». El correo de la
    // cuenta de Authentication es único, así que el correo es la prueba fuerte
    // cuando el vínculo no coincide; y al no coincidir el `userId`, la ficha se
    // vuelve a reclamar para dejar el vínculo correcto.
    func test_03_fichaConUserIdAjenoMismoCorreo() {
        let inputs = RoleInputs(doctors: [ficha(userId: "uid_de_otra_persona")],
                                uid: "uid_medico",
                                email: "medico.demo02@example.com")
        let resultado = RoleResolver.resolver(inputs)
        XCTAssertEqual(resultado.resolution.role, .doctor)
        XCTAssertEqual(resultado.resolution.doctorId, "doc_medico_demo02_example_com")
        XCTAssertEqual(resultado.reclamarFicha, "doc_medico_demo02_example_com")
    }

    // 3b · Ni el correo ni el uid coinciden ⇒ ficha de otra persona ⇒ .patient.
    //
    // Es la garantía de seguridad que el caso 3 anterior intentaba expresar:
    // una ficha vinculada a otra cuenta y con OTRO correo no se toca.
    func test_03b_fichaDeOtraPersonaNoSeToca() {
        let inputs = RoleInputs(doctors: [ficha(userId: "uid_de_otra_persona")],
                                uid: "uid_medico",
                                email: "otra.persona@example.com")
        let resultado = RoleResolver.resolver(inputs)
        XCTAssertEqual(resultado.resolution.role, .patient)
        XCTAssertNil(resultado.reclamarFicha)
        XCTAssertFalse(resultado.escribirPerfil)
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

    // 9 · matchesAccount: el uid manda, el correo es el respaldo.
    func test_09_matchesAccountUidYCorreo() {
        let vinculada = ficha(userId: "uid_medico")
        XCTAssertTrue(vinculada.matchesAccount(uid: "uid_medico", email: nil))

        // Mismo correo, otro uid: sigue siendo suya (correo único en Auth).
        XCTAssertTrue(vinculada.matchesAccount(uid: "otro_uid",
                                               email: "medico.demo02@example.com"))

        // Ni uid ni correo: no es suya.
        XCTAssertFalse(vinculada.matchesAccount(uid: "otro_uid",
                                                email: "nadie@example.com"))

        // Sin correo en la ficha no se puede emparejar por correo.
        let sinCorreo = ficha(email: "", userId: "uid_medico")
        XCTAssertFalse(sinCorreo.matchesAccount(uid: "otro_uid", email: ""))
    }

    // 10 · Si hay dos fichas con el mismo correo, gana la ya vinculada al uid.
    func test_10_prefiereLaFichaVinculadaAlUid() {
        let vieja = ficha(id: "doc_vieja", userId: "")
        let buena = ficha(id: "doc_buena", userId: "uid_medico")
        let inputs = RoleInputs(doctors: [vieja, buena],
                                uid: "uid_medico",
                                email: "medico.demo02@example.com")
        let resultado = RoleResolver.resolver(inputs)
        XCTAssertEqual(resultado.resolution.doctorId, "doc_buena")
        XCTAssertNil(resultado.reclamarFicha)   // ya estaba vinculada
    }

    // 11 · El médico entra como médico aunque el perfil diga «patient».
    //
    // Es el caso literal del usuario: el registro siempre escribe
    // `role: \"patient\"` en /users/{uid} porque las reglas no dejan que una
    // cuenta se autootorgue otro rol; la ficha es la que manda.
    func test_11_perfilDicePatientPeroHayFicha() {
        let inputs = RoleInputs(userRole: .patient,
                                userDoctorId: "",
                                doctors: [ficha(email: "medico.demo02@example.com")],
                                uid: "uid_medico",
                                email: "medico.demo02@example.com")
        let resultado = RoleResolver.resolver(inputs)
        XCTAssertEqual(resultado.resolution.role, .doctor)
        XCTAssertTrue(resultado.escribirPerfil)   // hay que corregir el perfil
    }

    // 12 · El aviso de ficha no reclamada existe y es accionable.
    func test_12_avisoFichaNoReclamada() {
        let aviso = RoleResolver.avisoFichaNoReclamada
        XCTAssertTrue(aviso.localizedCaseInsensitiveContains("ficha"))
        XCTAssertTrue(aviso.localizedCaseInsensitiveContains("administrador"))
    }
}
