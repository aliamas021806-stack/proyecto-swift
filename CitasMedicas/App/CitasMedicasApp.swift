//
//  CitasMedicasApp.swift
//  §6.8 — Punto de entrada. Construye la raíz de composición (AppContainer),
//  inyecta el contenedor de SwiftData y el estado de sesión, y deja que
//  RootView decida entre Splash, Login o la app.
//
//  Sin `FirebaseFirestore` ni `FirebaseAuth`: toda la red es REST (§4).
//

import SwiftUI
import SwiftData
import CitasMedicasCore

@main
struct CitasMedicasApp: App {

    /// Raíz de composición única (§2). Decide REST vs Mock según Info.plist.
    @State private var container: AppContainer
    /// Estado de sesión observado por RootView.
    @State private var session: SessionModel

    @MainActor
    init() {
        let raiz = AppContainer.sharedIos
        _container = State(initialValue: raiz)
        _session = State(initialValue: SessionModel(container: raiz))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(container)
                .environment(session)
                .tint(Palette.primary)
        }
        // SwiftData es la fuente de verdad local (offline first, §12).
        .modelContainer(container.modelContainer)
    }
}
