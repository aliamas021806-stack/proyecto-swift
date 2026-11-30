//
//  Common.swift
//  §7.5 — Componentes reutilizables de Presentation/Common.
//

import SwiftUI
import CitasMedicasCore

// MARK: - Avatar

/// Círculo con degradado diagonal e iniciales en blanco (§7.4).
struct AvatarView: View {
    let initials: String
    var size: CGFloat = 56

    var body: some View {
        ZStack {
            Circle().fill(Palette.avatarGradient)
            Text(initials.isEmpty ? "?" : initials)
                .font(.system(size: size * 0.32, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

// MARK: - Chip de estado

/// Píldora con el color y la etiqueta del estado. Si `isFuture` y confirmada,
/// pinta **«Programada»** en ámbar (§7.1).
struct StatusChip: View {
    let status: AppointmentStatus
    var isFuture: Bool = false

    private var color: Color { status.color(isFuture: isFuture) }
    private var label: String { status.label(isFuture: isFuture) }

    var body: some View {
        Text(label)
            .font(Typography.chip)
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.14))
            .clipShape(Capsule())
            .fixedSize()
            // §13.8 — permite a las pruebas de UI leer la etiqueta del chip.
            .accessibilityIdentifier("chip_estado")
            .accessibilityValue(label)
    }
}

// MARK: - Botones

/// Alto 52, radio 14, spinner integrado, deshabilitado al 40 % de opacidad.
struct PrimaryButton: View {
    let title: String
    var isLoading: Bool = false
    var isEnabled: Bool = true
    /// Identificador estable para los tests de UI (§13.8).
    var accessibilityId: String? = nil
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                if isLoading {
                    ProgressView().tint(.white)
                } else {
                    Text(title)
                        .font(Typography.button)
                        .foregroundStyle(.white)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: Metrics.buttonHeight)
            .background(isEnabled && !isLoading ? Palette.primary : Palette.primary.opacity(0.4))
            .clipShape(RoundedRectangle(cornerRadius: Metrics.buttonRadius, style: .continuous))
        }
        .disabled(!isEnabled || isLoading)
        .buttonStyle(.plain)
        .accessibilityIdentifier(accessibilityId ?? "boton_\(title)")
    }
}

/// Contorno `primary`, mismo alto que el primario.
struct SecondaryButton: View {
    let title: String
    var tint: Color = Palette.primary
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Typography.button)
                .foregroundStyle(tint)
                .frame(maxWidth: .infinity)
                .frame(height: Metrics.buttonHeight)
                .background(
                    RoundedRectangle(cornerRadius: Metrics.buttonRadius, style: .continuous)
                        .stroke(tint, lineWidth: 1.4)
                )
        }
        .buttonStyle(.plain)
    }
}

/// Botón compacto de las tarjetas de agenda (§6.5).
struct CompactButton: View {
    let title: String
    var tint: Color
    var filled: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(filled ? .white : tint)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(filled ? tint : tint.opacity(0.10))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(filled ? Color.clear : tint.opacity(0.35), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Estados

struct SectionHeader: View {
    let title: String
    var body: some View {
        Text(title)
            .font(Typography.sectionTitle)
            .foregroundStyle(Palette.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 8)
    }
}

struct EmptyState: View {
    let icon: String
    let title: String
    var hint: String = ""
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 12) {
            Text(icon).font(.system(size: 46))
            Text(title)
                .font(Typography.cardTitle)
                .foregroundStyle(Palette.textPrimary)
                .multilineTextAlignment(.center)
            if !hint.isEmpty {
                Text(hint)
                    .font(Typography.body)
                    .foregroundStyle(Palette.textSecondary)
                    .multilineTextAlignment(.center)
            }
            if let actionTitle, let action {
                SecondaryButton(title: actionTitle, action: action)
                    .frame(maxWidth: 220)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .padding(.horizontal, 24)
    }
}

struct ErrorState: View {
    let message: String
    var retry: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 40))
                .foregroundStyle(Palette.error)
            Text(message)
                .font(Typography.body)
                .foregroundStyle(Palette.textSecondary)
                .multilineTextAlignment(.center)
            if let retry {
                SecondaryButton(title: "Reintentar", action: retry)
                    .frame(maxWidth: 220)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .padding(.horizontal, 24)
    }
}

/// Fila `label` + `value` para expedientes; `value` vacío ⇒ `—`.
struct FieldRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(label)
                .font(Typography.body)
                .foregroundStyle(Palette.textSecondary)
            Spacer(minLength: 8)
            Text(value.hasContent ? value : "—")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Palette.textPrimary)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 7)
    }
}

struct LoadingOverlay: View {
    var body: some View {
        ZStack {
            Color.black.opacity(0.06).ignoresSafeArea()
            ProgressView()
                .padding(18)
                .background(Palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}

// MARK: - Toast

/// Toast sencillo en español (sustituye al Snackbar de Android).
struct ToastView: View {
    let message: String
    var body: some View {
        Text(message)
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Palette.textPrimary.opacity(0.94))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .padding(.horizontal, 20)
            .shadow(color: Metrics.cardShadow, radius: 6, y: 3)
    }
}

/// Vista de entrada de texto con el estilo del sistema de diseño.
struct AppTextField: View {
    let label: String
    var placeholder: String = ""
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var contentType: UITextContentType? = nil
    var capitalize: TextInputAutocapitalization = .never
    /// Identificador estable para los tests de UI (§13.8).
    var accessibilityId: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            TextField(placeholder.isEmpty ? label : placeholder, text: $text)
                .font(Typography.body)
                .foregroundStyle(Palette.textPrimary)
                .keyboardType(keyboard)
                .textContentType(contentType)
                .textInputAutocapitalization(capitalize)
                .autocorrectionDisabled()
                .accessibilityIdentifier(accessibilityId ?? "campo_\(label)")
                .padding(.horizontal, 14)
                .frame(height: 48)
                .background(Palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Palette.divider, lineWidth: 1)
                )
        }
    }
}

struct AppSecureField: View {
    let label: String
    @Binding var text: String
    /// Identificador estable para los tests de UI (§13.8).
    var accessibilityId: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            SecureField(label, text: $text)
                .font(Typography.body)
                .textContentType(.password)
                .accessibilityIdentifier(accessibilityId ?? "campo_\(label)")
                .padding(.horizontal, 14)
                .frame(height: 48)
                .background(Palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Palette.divider, lineWidth: 1)
                )
        }
    }
}
