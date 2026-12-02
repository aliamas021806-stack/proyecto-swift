//
//  AppContainer.swift
//  §2 — Raíz de composición (DI manual). La ÚNICA clase que decide qué
//  implementación se inyecta: REST si hay credenciales, Mock si no (§4).
//

import Foundation
import Observation
import SwiftData
import CitasMedicasCore

/// `@Observable` para poder inyectarse con `.environment(container)` y que las
/// vistas lo lean con `@Environment(AppContainer.self)`.
@Observable
@MainActor
final class AppContainer {

    static let sharedIos: AppContainer = {
        // §4 — Las credenciales se leen de Info.plist / FirebaseCredentials.plist,
        // nunca del código. Si no están (o son placeholders sin resolver),
        // `load` devuelve false y la app arranca en MODO DEMO.
        if !FirebaseConfig.load() {
            // Último intento: leerlas directamente de Info.plist, por si el
            // proyecto antiguo las inyectaba ahí con build settings.
            func valor(_ clave: String) -> String {
                let crudo = (Bundle.main.infoDictionary?[clave] as? String) ?? ""
                let limpio = crudo.trimmingCharacters(in: .whitespacesAndNewlines)
                // Si el build setting no existe, Info.plist guarda el literal
                // "$(FIREBASE_API_KEY)": eso NO es una credencial válida.
                if limpio.contains("$(") { return "" }
                return limpio
            }

            let projectId = valor("FIREBASE_PROJECT_ID")
            let apiKey = valor("FIREBASE_API_KEY")
            if !projectId.isEmpty, !apiKey.isEmpty {
                FirebaseConfig.configure(
                    projectId: projectId,
                    apiKey: apiKey,
                    appId: valor("FIREBASE_APP_ID"),
                    databaseId: valor("FIREBASE_DATABASE_ID").isEmpty
                        ? "(default)"
                        : valor("FIREBASE_DATABASE_ID")
                )
            }
        }
        return AppContainer(container: PersistenceController.makeContainer())
    }()

    // MARK: - Infraestructura

    let modelContainer: ModelContainer
    let context: ModelContext
    let session: SessionStore
    let tokenStore: KeychainTokenStore

    private let firestore: FirestoreRestService?
    private let identity: IdentityToolkitService?

    // MARK: - Repositorios

    let auth: AuthRepository
    let doctors: DoctorRepository
    let patients: PatientRepository
    let roles: UserRoleRepository
    let appointments: AppointmentRepositoryImpl

    /// `true` si la app está conectada a Firebase real.
    var usaFirebase: Bool { FirebaseConfig.isEnabled }

    var modoLabel: String { FirebaseConfig.describeModeLabel }

    init(container: ModelContainer, sesionEnMemoria: Bool = false) {
        self.modelContainer = container
        self.context = ModelContext(container)
        self.session = SessionStore(defaults: UserDefaults.standard)

        if FirebaseConfig.isEnabled {
            // ⚠️ BUG REAL CORREGIDO — «no se comunica con la base de datos».
            // Antes: `IdentityToolkitService()` se creaba SIN `tokenStore`, así
            // que `tokenStore?.save(...)` era un no-op: el idToken NUNCA se
            // guardaba, `FirestoreRestService` salía sin Bearer y todas las
            // lecturas/escrituras caían en 403. La app seguía en modo demo
            // (MockData) y por eso «no pasaba nada».
            //
            // El orden importa: primero los tokens, luego el servicio de auth
            // ya conectado al llavero.
            let tokenProvider = KeychainTokenStore()
            self.tokenStore = tokenProvider

            let identityService = IdentityToolkitService(tokenStore: tokenProvider)
            tokenProvider.conectar(identityToolkit: identityService)

            let firestore = FirestoreRestService(tokenStore: tokenProvider)
            self.firestore = firestore
            self.identity = identityService

            self.auth = AuthRepositoryImpl(service: identityService,
                                           session: session,
                                           tokenStore: tokenProvider)
            self.doctors = FirestoreDoctorRepository(service: firestore)
            self.patients = FirestorePatientRepository(service: firestore)
            self.roles = FirestoreRoleRepository(service: firestore)
            self.appointments = AppointmentRepositoryImpl(context: context,
                                                          remote: firestore,
                                                          tokenStore: tokenProvider)
        } else {
            // MODO DEMO (§4): sin credenciales la app es totalmente navegable.
            self.tokenStore = KeychainTokenStore()
            self.firestore = nil
            self.identity = nil

            self.auth = MockAuthRepository(session: session)
            self.doctors = MockDoctorRepository()
            self.patients = MockPatientRepository()
            self.roles = MockRoleRepository(session: session)
            self.appointments = AppointmentRepositoryImpl(context: context, remote: nil)
            // Semilla del modo demo, una sola vez: cada cita con su ownerId.
            self.appointments.sembrarDemoSiHaceFalta()
        }
    }

    // MARK: - Casos de uso

    var login: LoginUseCase {
        LoginUseCase(auth: auth, roles: roles, patients: patients,
                     session: session, tokenStore: tokenStore)
    }

    var register: RegisterUseCase {
        RegisterUseCase(auth: auth, roles: roles, patients: patients,
                        doctors: doctors, session: session)
    }

    var getDoctors: GetDoctorsUseCase { GetDoctorsUseCase(repository: doctors) }
    var getSpecialties: GetSpecialtiesUseCase { GetSpecialtiesUseCase(repository: doctors) }
    var getSlots: GetAvailableSlotsUseCase { GetAvailableSlotsUseCase(repository: doctors) }
    var registerDoctor: RegisterDoctorUseCase { RegisterDoctorUseCase(repository: doctors) }
    var createAppointment: CreateAppointmentUseCase { CreateAppointmentUseCase(repository: appointments) }
    var cancelAppointment: CancelAppointmentUseCase { CancelAppointmentUseCase(repository: appointments) }
    var updateStatus: UpdateAppointmentStatusUseCase { UpdateAppointmentStatusUseCase(repository: appointments) }
    var loadAgenda: LoadDoctorAgendaUseCase { LoadDoctorAgendaUseCase(repository: appointments) }
    var myAppointments: LoadMyAppointmentsUseCase { LoadMyAppointmentsUseCase(repository: appointments) }
    var profileCounters: LoadProfileCountersUseCase { LoadProfileCountersUseCase(appointments: appointments) }

    var loadPatientRecord: LoadPatientRecordUseCase {
        LoadPatientRecordUseCase(patients: patients, session: session)
    }

    // MARK: - Cierre de sesión

    func signOut() {
        tokenStore.clear()     // Keychain completo
        session.clear()        // UserDefaults
    }

    /// Borra el rastro de la sesión anterior ANTES de leerla.
    ///
    /// Las pruebas de interfaz (§13.8) necesitan arrancar siempre en el login:
    /// `UserDefaults` y el Keychain sobreviven al cierre de la app en el mismo
    /// simulador, así que sin esto la sesión del test anterior se restauraba y
    /// los tests 4-6 nunca veían la pantalla de login.
    func reiniciarSesionPersistida() {
        tokenStore.clear()
        session.clear()
    }
}
