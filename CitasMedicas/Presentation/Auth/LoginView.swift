//
//  LoginView.swift
//  §6.1 — Login y registro en la misma pantalla.
//

import SwiftUI
import CitasMedicasCore

struct LoginView: View {

    @Environment(SessionModel.self) private var session
    @State private var vm = LoginViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                encabezado
                    .padding(.top, 24)

                if vm.esRegistro {
                    formularioRegistro
                } else {
                    formularioLogin
                }

                if let error = vm.error {
                    Text(error)
                        .font(.system(size: 13))
                        .foregroundStyle(Palette.error)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 10)
                }

                PrimaryButton(title: vm.esRegistro ? "Crear cuenta" : "Iniciar sesión",
                              isLoading: vm.enviando) {
                    Task { await vm.enviar(session: session) }
                }
                .padding(.top, 18)

                Button {
                    vm.alternarModo()
                } label: {
                    Text(vm.esRegistro ? "¿Ya tienes cuenta? Inicia sesión"
                                       : "¿No tienes cuenta? Regístrate")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Palette.primary)
                }
                .padding(.top, 16)

                Text("Primera vez? Pulsa «Regístrate» y crea tu cuenta")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 22)

                cuentasDePrueba
                    .padding(.top, 26)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 32)
        }
        .screenBackground()
    }

    // MARK: - Encabezado

    private var encabezado: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle().fill(Palette.primary).frame(width: 72, height: 72)
                Text("➕").font(.system(size: 30))
            }
            Text("Bienvenido")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Palette.textPrimary)
            Text("Inicia sesión para agendar tus citas médicas")
                .font(.system(size: 14))
                .foregroundStyle(Palette.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.bottom, 28)
    }

    // MARK: - Login

    private var formularioLogin: some View {
        VStack(spacing: 14) {
            AppTextField(label: "Correo electrónico",
                         text: $vm.email,
                         keyboard: .emailAddress,
                         contentType: .emailAddress)
            AppSecureField(label: "Contraseña", text: $vm.password)
        }
    }

    // MARK: - Registro

    private var formularioRegistro: some View {
        VStack(spacing: 14) {
            selectorTipoCuenta

            AppTextField(label: "Nombre", text: $vm.nombre, capitalize: .words)
            AppTextField(label: "Apellidos", text: $vm.apellidos, capitalize: .words)
            AppTextField(label: "Edad", text: $vm.edad, keyboard: .numberPad)
            AppTextField(label: "Teléfono", text: $vm.telefono, keyboard: .phonePad)
            AppTextField(label: "Grupo sanguíneo (ej. O+)", text: $vm.grupoSanguineo)
            AppTextField(label: "Aseguradora", text: $vm.aseguradora, capitalize: .words)
            AppTextField(label: "Alergias", text: $vm.alergias, capitalize: .sentences)
            AppTextField(label: "Correo electrónico",
                         text: $vm.email,
                         keyboard: .emailAddress,
                         contentType: .emailAddress)
            AppSecureField(label: "Contraseña", text: $vm.password)
        }
    }

    private var selectorTipoCuenta: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("¿Qué tipo de cuenta estás creando?")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Palette.textSecondary)

            HStack(spacing: 8) {
                ForEach([UserRole.patient, UserRole.doctor], id: \.self) { rol in
                    Button {
                        vm.rolElegido = rol
                    } label: {
                        Text(rol.label)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(vm.rolElegido == rol ? .white : Palette.textPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(vm.rolElegido == rol ? Palette.primary : Palette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(vm.rolElegido == rol ? Color.clear : Palette.divider, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            Text(vm.rolElegido == .doctor
                 ? "Verás Mi Agenda y Perfil. Tu cuenta se vinculará a la ficha que el administrador haya creado con este mismo correo."
                 : "Verás Doctores, Mis Citas y Perfil. Podrás reservar citas.")
                .font(.system(size: 12))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Cuentas de prueba

    private var cuentasDePrueba: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Cuentas de prueba (§15)")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.textPrimary)
            // ⚠️ Solo se listan las cuentas cuya contraseña está VERIFICADA
            // contra Firebase. La antigua `paciente.demo01@example.com` ya no
            // acepta `PacienteDemo#2026!` (se probaron 6 variantes y todas
            // fueron rechazadas), así que no se anuncia una clave falsa: para
            // entrar como paciente se usa «Regístrate», que además crea su
            // expediente en `patients`.
            Text("admin.demo01@example.com · 123456")
                .font(.system(size: 12)).foregroundStyle(Palette.textSecondary)
            Text("medico.demo02@example.com · 111111")
                .font(.system(size: 12)).foregroundStyle(Palette.textSecondary)
            Text("Paciente: pulsa «Regístrate» para crear tu cuenta y tu expediente")
                .font(.system(size: 12)).foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Palette.divider, lineWidth: 1)
        )
    }
}

// MARK: - ViewModel

@Observable
@MainActor
final class LoginViewModel {

    var esRegistro = false
    var email = ""
    var password = ""
    var nombre = ""
    var apellidos = ""
    var edad = ""
    var telefono = ""
    var grupoSanguineo = ""
    var aseguradora = ""
    var alergias = ""
    var rolElegido: UserRole = .patient
    var enviando = false
    var error: String?

    func alternarModo() {
        esRegistro.toggle()
        error = nil
    }

    func enviar(session: SessionModel) async {
        error = nil

        let validacion: String? = esRegistro
            ? AuthValidator.validateRegister(peticion())
            : AuthValidator.validateLogin(email: email, password: password)
        if let validacion {
            error = validacion
            return
        }

        enviando = true
        defer { enviando = false }

        do {
            if esRegistro {
                try await session.registrar(peticion())
            } else {
                try await session.entrar(email: email, password: password)
            }
        } catch let apiError as APIError {
            error = apiError.mensaje
        } catch let desconocido {
            error = (desconocido as? APIError)?.mensaje
                ?? "No se pudo conectar. Revisa tu conexión a internet"
        }
    }

    private func peticion() -> RegisterRequest {
        RegisterRequest(firstName: nombre,
                        lastName: apellidos,
                        email: email,
                        password: password,
                        age: Int(edad.trimmed) ?? 0,
                        phone: telefono,
                        bloodType: grupoSanguineo,
                        insurance: aseguradora,
                        allergies: alergias,
                        rolElegido: rolElegido)
    }
}
