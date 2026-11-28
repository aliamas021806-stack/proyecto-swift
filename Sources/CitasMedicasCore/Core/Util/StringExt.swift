//
//  StringExt.swift
//  CitasMedicasCore
//
//  Utilidades de texto puras (§9.2: la distinción «vacío» vs «con contenido» es
//  la base de la regla de oro «un valor vacío nunca sobrescribe uno existente»).
//

import Foundation

public extension String {
    /// Texto sin espacios (ni saltos de línea) al principio o al final.
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// `true` si al recortar espacios queda cadena vacía.
    var isBlank: Bool {
        trimmed.isEmpty
    }

    /// `true` si tiene contenido real.
    var hasContent: Bool {
        !isBlank
    }

    /// El valor recortado, o `nil` si no aporta contenido.
    var trimmedOrNil: String? {
        let valor = trimmed
        return valor.isEmpty ? nil : valor
    }
}

public extension Optional where Wrapped == String {
    /// Contenido real del opcional: `nil`, `""` y `"   "` son todos «ausente».
    var hasContent: Bool {
        guard let value = self else { return false }
        return !value.isBlank
    }

    /// El valor recortado, o `nil` si no aporta contenido.
    var trimmedOrNil: String? {
        guard let value = self?.trimmed, !value.isEmpty else { return nil }
        return value
    }
}

public extension String {
    /// Minúsculas y sin acentos: para buscar «María» escribiendo «maria».
    var foldedForSearch: String {
        folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es_ES"))
    }
}
