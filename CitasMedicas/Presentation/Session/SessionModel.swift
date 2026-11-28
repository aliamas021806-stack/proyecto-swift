//
//  SessionModel.swift
//  §6.8 — Estado de sesión observado por RootView.
//

import SwiftUI
import Observation
import CitasMedicasCore

@Observable
@MainActor
final class SessionModel {

    enum Estado: Equatable {
        case checking
        case signedOut
        case signedIn(UserRole)
    }

    private(set) var estado: Estado = .checking
    private(set) var user: User?
    /// Aviso del registro como médico sin ficha (§6.1).
    var aviso: String?

    private let container: AppContainer

    init(container: AppContainer) {
        self.container = container
    }

    var role: UserRole { user?.role ?? .patient }

    /// Resuelve la sesión inicial desde UserDefaults.
    func restaurar() async {
        if let guardado = container.session.currentUser, guardado.id.hasContent {
            user = guardado
            estado = .signedIn(guardado.role)
            // Se refresca el rol contra el servidor, sin bloquear la UI.
            if container.usaFirebase {
                Task { await refrescarRol() }
            }
        } else {
            estado = .signedOut
        }
    }

    private func refrescarRol() async {
        guard let actual = user else { return }
        guard let resolucion = try? await container.roles.loadRole(uid: actual.id,
                                                                   email: actual.email) else { return }
        var actualizado = actual
        actualizado.role = resolucion.role
        if let doctorId = resolucion.doctorId, doctorId.hasContent {
            actualizado.doctorId = doctorId
        }
        container.session.saveSession(actualizado)
        container.session.updateRole(resolucion.role, doctorId: resolucion.doctorId)
        user = container.session.currentUser ?? actualizado
        estado = .signedIn(actualizado.role)
    }

    func entrar(email: String, password: String) async throws {
        let salida = try await container.login.call(email: email, password: password)
        user = salida.user
        aviso = salida.aviso
        estado = .signedIn(salida.user.role)
    }

    func registrar(_ request: RegisterRequest) async throws {
        let salida = try await container.register.call(request)
        user = salida.user
        aviso = salida.aviso
        estado = .signedIn(salida.user.role)
    }

    func salir() {
        container.signOut()
        user = nil
        aviso = nil
        estado = .signedOut
    }
}
