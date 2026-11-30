//
//  IdDeMedico.swift
//  CitasMedicasCore
//
//  §3.4 + §6.6 — Unicidad del id de la ficha de médico.
//
//  El id de `doctors/{id}` NO puede ser el uid de Authentication si se quiere
//  que las dos apps (Android y iOS) vean la misma ficha: Android lo deriva del
//  correo con una regla fija, y aquí se replica exactamente.
//
//  Regla: `"doc_"` + correo en minúsculas con `@` y `.` sustituidos por `_`.
//
//      medico.demo02@example.com  →  doc_medico_demo02_example_com
//
//  Lo importante es que sea **determinista**: dos altas de la misma persona
//  producen el mismo id, así que la segunda es un upsert y no un duplicado.
//

import Foundation

public enum IdDeMedico {

    /// Id determinista de la ficha a partir del correo.
    /// Devuelve cadena vacía si el correo no tiene contenido.
    public static func desdeCorreo(_ correo: String) -> String {
        let limpio = correo.trimmed.lowercased()
        guard !limpio.isEmpty else { return "" }
        let cuerpo = limpio
            .replacingOccurrences(of: "@", with: "_")
            .replacingOccurrences(of: ".", with: "_")
        return "doc_" + cuerpo
    }

    /// `true` si el id ya tiene la forma que usa Android (`doc_…`).
    public static func pareceFichaDeMedico(_ id: String) -> Bool {
        id.trimmed.hasPrefix("doc_")
    }
}
