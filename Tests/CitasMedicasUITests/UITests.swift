//
//  UITests.swift
//  CitasMedicasUITests
//
//  §13.8 — Seis pruebas de interfaz mínimas, ejecutables en un simulador de
//  iOS (por ejemplo, el runner macOS de GitHub Actions).
//
//  Estas pruebas arrancan la app en MODO DEMO (sin Firebase.xcconfig), porque
//  el runner no tiene credenciales. Con eso se comprueban navegación, estados
//  y las reglas §11 que se reflejan en la interfaz.
//
//  Local (Mac):
//      xcodegen generate
//      xcodebuild test -scheme CitasMedicas \
//        -destination 'platform=iOS Simulator,name=iPhone 15'
//
//  En GitHub Actions lo hace ci/ios.yml automáticamente (hay que moverlo antes
//  a .github/workflows/ios.yml desde tu cuenta, que sí tiene permiso workflows).
//

import XCTest

final class UITests: XCTestCase {

    private var app: XCUIApplication!

    // Cuentas de prueba de §15 (MockAuth acepta cualquier clave de 4+ letras).
    private let clave = "123456"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        // Cada test arranca sin la sesión que dejó el anterior: `UserDefaults` y el
        // Keychain persisten entre lanzamientos en el mismo simulador, y sin esto
        // el test que entraba como paciente dejaba al resto sin pantalla de login.
        app.launchArguments += ["--reiniciar-sesion"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - Utilidades

    private var campoCorreo: XCUIElement { app.textFields["campo_Correo electrónico"] }
    private var campoClave: XCUIElement { app.secureTextFields["campo_Contraseña"] }
    private var botonEntrar: XCUIElement { app.buttons["boton_Iniciar sesión"] }

    /// Espera a que la app salga del Splash y muestre el login.
    @discardableResult
    private func esperarLogin(_ segundos: TimeInterval = 30) -> Bool {
        botonEntrar.waitForExistence(timeout: segundos)
    }

    private func iniciarSesion(_ correo: String) {
        XCTAssertTrue(esperarLogin(), "La app no llegó a la pantalla de login.")
        XCTAssertTrue(campoCorreo.waitForExistence(timeout: 10), "Falta el campo de correo.")
        campoCorreo.tap()
        campoCorreo.typeText(correo)

        XCTAssertTrue(campoClave.waitForExistence(timeout: 10), "Falta el campo de contraseña.")
        campoClave.tap()
        campoClave.typeText(clave)

        botonEntrar.tap()
    }

    // MARK: - 1. Arranque: login en español

    func test01_ArranqueMuestraLoginEnEspanol() throws {
        XCTAssertTrue(esperarLogin(), "Debe aparecer el login al arrancar.")
        XCTAssertTrue(app.staticTexts["Bienvenido"].exists,
                      "La bienvenida debe estar en español.")
        XCTAssertTrue(botonEntrar.exists)
    }

    // MARK: - 2. Validación con campos vacíos

    func test02_LoginVacioMuestraErrorDeValidacion() throws {
        XCTAssertTrue(esperarLogin())
        botonEntrar.tap()

        // El ViewModel valida ANTES de llamar a la red: debe verse un mensaje.
        let error = app.staticTexts.containing(
            NSPredicate(format: "label CONTAINS[c] 'correo' OR label CONTAINS[c] 'contraseña'")
        ).firstMatch
        XCTAssertTrue(error.waitForExistence(timeout: 10),
                      "Con los campos vacíos debe mostrarse un mensaje de validación.")
    }

    // MARK: - 3. §6.4 — el paciente sólo ve SUS citas (bug reportado)

    func test03_PacienteSoloVeSusCitas() throws {
        iniciarSesion("paciente.demo01@example.com")

        // Pestaña «Mis Citas».
        let pestana = app.tabBars.buttons["Mis Citas"]
        XCTAssertTrue(pestana.waitForExistence(timeout: 30),
                      "El paciente debe tener la pestaña «Mis Citas» (§6.8).")
        pestana.tap()

        let nota = app.staticTexts["Solo se muestran tus citas"]
        XCTAssertTrue(nota.waitForExistence(timeout: 25),
                      "Mis Citas debe declarar a quién pertenece la lista (§6.4).")

        // Ninguna cita de otro paciente demo debe aparecer.
        for ajena in ["Andrés Molina", "Carmen"] {
            let coincidencias = app.staticTexts.containing(
                NSPredicate(format: "label CONTAINS[c] %@", ajena)
            )
            XCTAssertEqual(coincidencias.count, 0,
                           "El paciente demo no debe ver citas de «\(ajena)» (bug reportado).")
        }
    }

    // MARK: - 4. §6.8 — el médico aterriza en su agenda de HOY

    func test04_MedicoAbreAgendaDeHoy() throws {
        iniciarSesion("medico.demo02@example.com")

        let pestana = app.tabBars.buttons["Mi Agenda"]
        XCTAssertTrue(pestana.waitForExistence(timeout: 30),
                      "El médico debe tener «Mi Agenda» como primera pestaña (§6.8).")

        let hoy = app.staticTexts.containing(
            NSPredicate(format: "label CONTAINS[c] 'Hoy'")
        ).firstMatch
        XCTAssertTrue(hoy.waitForExistence(timeout: 15),
                      "La agenda debe estar centrada en HOY.")
    }

    // MARK: - 5. §11.4 — una cita futura no se puede cerrar
    //             §11.7 — la agenda es estricta por día

    func test05_CitaFuturaNoSePuedeCerrar() throws {
        iniciarSesion("medico.demo02@example.com")
        XCTAssertTrue(app.tabBars.buttons["Mi Agenda"].waitForExistence(timeout: 30))

        let siguiente = app.buttons["dia_siguiente"]
        XCTAssertTrue(siguiente.waitForExistence(timeout: 15),
                      "Debe existir la flecha de día siguiente.")
        siguiente.tap()

        // En un día futuro no debe haber botones para cerrar la cita.
        XCTAssertFalse(app.buttons["agenda_atendida"].exists,
                       "§11.4: no puede haber «Marcar como atendida» en un día futuro.")
        XCTAssertFalse(app.buttons["agenda_no_acudio"].exists,
                       "§11.4: no puede haber «El paciente no acudió» en un día futuro.")

        // Y debe existir la vuelta a hoy (§11.7).
        let volver = app.buttons["Volver a hoy"]
        XCTAssertTrue(volver.waitForExistence(timeout: 10),
                      "Al salir de hoy debe ofrecerse «Volver a hoy».")
    }

    // MARK: - 6. §6.8 — el admin puede dar de alta médicos

    func test06_AdminPuedeDarDeAltaMedicos() throws {
        iniciarSesion("admin.demo01@example.com")

        XCTAssertTrue(app.tabBars.buttons["Médicos"].waitForExistence(timeout: 30),
                      "El administrador debe ver la pestaña «Médicos» (§6.8).")

        XCTAssertTrue(app.staticTexts["Alta de médicos"].waitForExistence(timeout: 15),
                      "Debe verse el título «Alta de médicos».")
        XCTAssertTrue(app.textFields["campo_Nombre y apellidos"].exists,
                      "Debe existir el campo de nombre del médico.")
        XCTAssertTrue(app.buttons["boton_Registrar médico"].exists,
                      "Debe existir el botón «Registrar médico».")
    }
}
