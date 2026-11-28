//
//  Palette.swift
//  §7.1 — Copiada literalmente de colors.xml.
//

import SwiftUI
import CitasMedicasCore

extension Color {
    /// `Color(hex: "#0E7C7B")`
    init(hex: String) {
        let limpio = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var valor: UInt64 = 0
        Scanner(string: limpio).scanHexInt64(&valor)
        let r, g, b, a: UInt64
        switch limpio.count {
        case 6:
            r = (valor & 0xFF0000) >> 16
            g = (valor & 0x00FF00) >> 8
            b = valor & 0x0000FF
            a = 255
        case 8:
            r = (valor & 0xFF000000) >> 24
            g = (valor & 0x00FF0000) >> 16
            b = (valor & 0x0000FF00) >> 8
            a = valor & 0x000000FF
        default:
            r = 0; g = 0; b = 0; a = 255
        }
        self.init(.sRGB,
                  red: Double(r) / 255,
                  green: Double(g) / 255,
                  blue: Double(b) / 255,
                  opacity: Double(a) / 255)
    }
}

enum Palette {
    // Marca
    static let primary      = Color(hex: "#0E7C7B")   // verde azulado
    static let primaryDark  = Color(hex: "#0A5C5B")
    static let primaryLight = Color(hex: "#4FB3B2")
    static let secondary    = Color(hex: "#1F6FEB")   // azul
    static let accent       = Color(hex: "#25D0A8")

    // Superficies
    static let background = Color(hex: "#F4F7F9")
    static let surface    = Color(hex: "#FFFFFF")

    // Texto
    static let textPrimary   = Color(hex: "#12232E")
    static let textSecondary = Color(hex: "#5C6B73")
    static let divider       = Color(hex: "#E2E8EC")

    // Estados
    static let statusConfirmed = Color(hex: "#14917A")
    static let statusCancelled = Color(hex: "#D64545")
    static let statusPending   = Color(hex: "#E0A106")
    static let statusAttended  = Color(hex: "#4E7B72")   // verde apagado
    static let statusNoShow    = Color(hex: "#8A97A0")   // gris

    static let error = Color(hex: "#D64545")

    /// Degradado diagonal del avatar (primary → primary_light).
    static let avatarGradient = LinearGradient(
        colors: [primary, primaryLight],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

extension AppointmentStatus {
    /// Color del chip en pantalla. `isFuture` pinta «Programada» en ámbar.
    func color(isFuture: Bool = false) -> Color {
        switch self {
        case .confirmed: return isFuture ? Palette.statusPending : Palette.statusConfirmed
        case .pending:   return Palette.statusPending
        case .cancelled: return Palette.statusCancelled
        case .attended:  return Palette.statusAttended
        case .noShow:    return Palette.statusNoShow
        }
    }
}
