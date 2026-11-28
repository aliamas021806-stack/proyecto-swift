//
//  Theme.swift
//  §7.2 / §7.3 — Espaciado y tipografía. Implementado con size class, no con
//  números sueltos en las vistas.
//

import SwiftUI

/// Escala de espaciado de `dimens.xml` (iPhone / iPad).
struct Spacing: Equatable {
    let xs: CGFloat
    let sm: CGFloat
    let md: CGFloat
    let lg: CGFloat
    let xl: CGFloat
    let cardRadius: CGFloat
    let avatarSize: CGFloat
    let gridSpacing: CGFloat

    static let phone = Spacing(xs: 4, sm: 8, md: 16, lg: 24, xl: 32,
                               cardRadius: 16, avatarSize: 56, gridSpacing: 0)
    static let pad = Spacing(xs: 6, sm: 12, md: 24, lg: 32, xl: 48,
                             cardRadius: 20, avatarSize: 64, gridSpacing: 8)

    static func from(_ sizeClass: UserInterfaceSizeClass?) -> Spacing {
        sizeClass == .regular ? .pad : .phone
    }
}

/// Tipografía de §7.3.
enum Typography {
    /// Título de tarjeta / nombre de médico: 16 bold textPrimary.
    static let cardTitle = Font.system(size: 16, weight: .bold)
    /// Título de sección: 16–18 semibold.
    static let sectionTitle = Font.system(size: 17, weight: .semibold)
    /// Subtítulo / especialidad en tarjeta: 13 regular primary.
    static let subtitle = Font.system(size: 13, weight: .regular)
    /// Metadatos (nota, edad, hospital): 12 regular textSecondary.
    static let metadata = Font.system(size: 12, weight: .regular)
    /// Tarifa: 15 bold primary.
    static let fee = Font.system(size: 15, weight: .bold)
    /// Cuerpo: 14–16.
    static let body = Font.system(size: 15, weight: .regular)
    /// Botón primario: 16 medium.
    static let button = Font.system(size: 16, weight: .medium)
    /// Chip de estado: 11–12 medium.
    static let chip = Font.system(size: 12, weight: .medium)
    /// Iniciales del avatar: 18 bold.
    static let avatar = Font.system(size: 18, weight: .bold)
    static let screenTitle = Font.system(size: 24, weight: .bold)
}

/// Constantes de forma (§7.3).
enum Metrics {
    static let buttonHeight: CGFloat = 52
    static let buttonRadius: CGFloat = 14
    static let cardRadius: CGFloat = 16
    static let iconCircle: CGFloat = 64
    /// Sombra de tarjeta: y=2, blur=4, negro 8 %.
    static let cardShadow = Color.black.opacity(0.08)
}

// MARK: - Modificadores de tarjeta

struct CardStyle: ViewModifier {
    var radius: CGFloat = Metrics.cardRadius

    func body(content: Content) -> some View {
        content
            .background(Palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .shadow(color: Metrics.cardShadow, radius: 4, x: 0, y: 2)
    }
}

extension View {
    func cardStyle(radius: CGFloat = Metrics.cardRadius) -> some View {
        modifier(CardStyle(radius: radius))
    }

    /// Fondo común de todas las pantallas.
    func screenBackground() -> some View {
        self.background(Palette.background.ignoresSafeArea())
    }
}
