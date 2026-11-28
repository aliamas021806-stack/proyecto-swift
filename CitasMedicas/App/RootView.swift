//
//  RootView.swift
//  §6.8 — Splash mientras se resuelve la sesión, Login si no hay sesión y
//  MainTabView si la hay. El menú se construye según el rol.
//

import SwiftUI
import CitasMedicasCore

struct RootView: View {

    @Environment(SessionModel.self) private var session

    /// La restauración se lanza una sola vez, no en cada redibujado.
    @State private var arrancado = false

    var body: some View {
        Group {
            switch session.estado {
            case .checking:
                SplashView()
            case .signedOut:
                LoginView()
            case .signedIn(let rol):
                MainTabView(role: rol)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: session.estado)
        .task {
            guard !arrancado else { return }
            arrancado = true
            await session.restaurar()
        }
        // Aviso del registro como médico sin ficha (§6.1): nunca en silencio.
        .alert("Aviso",
               isPresented: Binding(get: { session.aviso != nil },
                                    set: { if !$0 { session.aviso = nil } })) {
            Button("Entendido", role: .cancel) { session.aviso = nil }
        } message: {
            Text(session.aviso ?? "")
        }
    }
}

// MARK: - Splash (§6.8)

struct SplashView: View {

    var body: some View {
        ZStack {
            Palette.background.ignoresSafeArea()
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Palette.avatarGradient)
                        .frame(width: 96, height: 96)
                    Text("➕")
                        .font(.system(size: 40))
                }
                Text("Citas Médicas")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(Palette.textPrimary)
                Text("Comprobando tu sesión…")
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.textSecondary)
                ProgressView()
                    .tint(Palette.primary)
                    .padding(.top, 4)
            }
        }
    }
}

#Preview("Splash") {
    SplashView()
}
