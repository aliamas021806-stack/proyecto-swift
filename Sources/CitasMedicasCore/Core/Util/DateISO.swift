//
//  DateISO.swift
//  CitasMedicasCore
//
//  §11.5 — En el dominio las fechas son String `yyyy-MM-dd` y se comparan como
//  texto. Este es el único punto donde se convive con `Date`.
//

import Foundation

public enum DateISO {

    /// Formateador de máquina. `en_US_POSIX` es **obligatorio**: con un locale
    /// árabe o tailandés `DateFormatter` produce otro calendario y las fechas
    /// dejan de compararse bien.
    public static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone.current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    /// Formateador de presentación: «27 nov 2026».
    public static let displayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_ES")
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone.current
        f.dateFormat = "d MMM yyyy"
        return f
    }()

    /// Nombre corto del día («lun», «mar»…).
    public static let weekdayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_ES")
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone.current
        f.dateFormat = "EEE"
        return f
    }()

    public static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone.current
        c.locale = Locale(identifier: "es_ES")
        return c
    }

    /// Fecha de hoy como `yyyy-MM-dd`.
    public static func hoy() -> String {
        formatter.string(from: Date())
    }

    /// `Date` → `yyyy-MM-dd`.
    public static func string(from date: Date) -> String {
        formatter.string(from: date)
    }

    /// `yyyy-MM-dd` → `Date` (interpretado al mediodía local para esquivar los
    /// saltos de horario de verano al sumar días).
    public static func date(from iso: String) -> Date? {
        let limpio = iso.trimmed
        guard !limpio.isEmpty else { return nil }
        guard let base = formatter.date(from: limpio) else { return nil }
        return calendar.date(bySettingHour: 12, minute: 0, second: 0, of: base) ?? base
    }

    /// Para MOSTRAR: «27 nov 2026».
    public static func display(_ iso: String) -> String {
        guard let fecha = date(from: iso) else { return iso.trimmed.isEmpty ? "—" : iso }
        return displayFormatter.string(from: fecha)
    }

    /// «Hoy · 27 nov 2026» — cabecera de la agenda (§6.5).
    public static func displayConHoy(_ iso: String, hoy: String = DateISO.hoy()) -> String {
        let texto = display(iso)
        if iso.trimmed == hoy.trimmed { return "Hoy · \(texto)" }
        return texto
    }

    /// «lun» para la franja de 7 días del detalle del médico.
    public static func weekdayShort(_ iso: String) -> String {
        guard let fecha = date(from: iso) else { return "" }
        let texto = weekdayFormatter.string(from: fecha)
        return texto.replacingOccurrences(of: ".", with: "").lowercased()
    }

    /// Número del día («27»).
    public static func dayNumber(_ iso: String) -> String {
        guard let fecha = date(from: iso) else { return "" }
        return String(calendar.component(.day, from: fecha))
    }

    /// Suma (o resta) días a una fecha ISO, devolviendo ISO.
    public static func adding(days: Int, to iso: String) -> String {
        guard let fecha = date(from: iso),
              let nueva = calendar.date(byAdding: .day, value: days, to: fecha) else {
            return iso
        }
        return string(from: nueva)
    }

    /// `true` si la fecha ISO cae en domingo (los domingos están cerrados).
    public static func esDomingo(_ iso: String) -> Bool {
        guard let fecha = date(from: iso) else { return false }
        return calendar.component(.weekday, from: fecha) == 1
    }

    /// §8.4 — 7 fechas desde hoy (`yyyy-MM-dd`) **saltando domingos**.
    public static func getSelectableDates(from hoy: String = DateISO.hoy()) -> [String] {
        var resultado: [String] = []
        var cursor = hoy.trimmed
        var guardas = 0
        while resultado.count < 7 && guardas < 30 {
            guardas += 1
            if !esDomingo(cursor) {
                resultado.append(cursor)
            }
            cursor = adding(days: 1, to: cursor)
        }
        return resultado
    }

    /// Pluraliza «cita/citas» correctamente.
    public static func plural(_ cantidad: Int, singular: String, plural: String) -> String {
        "\(cantidad) \(cantidad == 1 ? singular : plural)"
    }
}

public enum HorarioConsulta {
    /// Horas exactas de consulta: sin 13:00 ni 14:00 (pausa de comida).
    public static let horas = ["08:00", "09:00", "10:00", "11:00", "12:00",
                               "15:00", "16:00", "17:00", "18:00"]
}
