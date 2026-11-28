//
//  ExpedienteMerge.swift
//  CitasMedicasCore
//
//  §9.3 — Fusionar Firestore + sesión sin destruir datos.
//  §11.3 — Un campo vacío NUNCA sobrescribe un valor existente.
//

import Foundation

public enum ExpedienteMerge {

    private enum Campo {
        static let fullName = "fullName"
        static let email = "email"
        static let phone = "phone"
        static let age = "age"
        static let bloodType = "bloodType"
        static let insurance = "insurance"
        static let allergies = "allergies"
        static let gender = "gender"
        static let address = "address"
        static let chronicConditions = "chronicConditions"
        static let emergencyContact = "emergencyContact"
        static let heightCm = "heightCm"
        static let weightKg = "weightKg"
    }

    /// Por **cada** campo:
    /// 1. Si existía con contenido en Firestore (`camposPresentes`) ⇒ gana el remoto.
    /// 2. Si no existía y la sesión sí tiene contenido ⇒ gana la sesión.
    /// 3. Si ninguno tiene ⇒ queda vacío (y no se escribirá).
    public static func fusionar(remoto: Patient?, sesion: User) -> Patient {
        guard let remoto else { return desdeSesion(sesion) }

        var fusionado = remoto

        if !remoto.tiene(Campo.fullName) {
            if let valor = sesion.fullName.trimmedOrNil { fusionado.fullName = valor }
        }
        if !remoto.tiene(Campo.email) {
            if let valor = sesion.email.trimmedOrNil { fusionado.email = valor }
        }
        if !remoto.tiene(Campo.phone) {
            if let valor = sesion.phone.trimmedOrNil { fusionado.phone = valor }
        }
        if !remoto.tiene(Campo.age) && remoto.age <= 0 {
            if sesion.age > 0 { fusionado.age = sesion.age }
        }
        if !remoto.tiene(Campo.bloodType) {
            if let valor = sesion.bloodType.trimmedOrNil { fusionado.bloodType = valor }
        }
        if !remoto.tiene(Campo.insurance) {
            if let valor = sesion.insurance.trimmedOrNil { fusionado.insurance = valor }
        }
        if !remoto.tiene(Campo.allergies) {
            if let valor = sesion.allergies.trimmedOrNil { fusionado.allergies = valor }
        }

        // `id` siempre es el uid de la sesión.
        fusionado.id = sesion.id.trimmed.isEmpty ? remoto.id : sesion.id
        return fusionado
    }

    /// Construye un expediente desde cero a partir de la sesión.
    public static func desdeSesion(_ sesion: User) -> Patient {
        var campos: Set<String> = []
        func marcar(_ campo: String, _ valor: String) {
            if valor.hasContent { campos.insert(campo) }
        }
        marcar(Campo.fullName, sesion.fullName)
        marcar(Campo.email, sesion.email)
        marcar(Campo.phone, sesion.phone)
        marcar(Campo.bloodType, sesion.bloodType)
        marcar(Campo.insurance, sesion.insurance)
        marcar(Campo.allergies, sesion.allergies)
        if sesion.age > 0 { campos.insert(Campo.age) }

        return Patient(id: sesion.id,
                       fullName: sesion.fullName.trimmed,
                       email: sesion.email.trimmed,
                       phone: sesion.phone.trimmed,
                       age: sesion.age,
                       bloodType: sesion.bloodType.trimmed,
                       insurance: sesion.insurance.trimmed,
                       allergies: sesion.allergies.trimmed,
                       camposPresentes: campos)
    }

    /// `true` si el fusionado aporta algún dato que el remoto no tenía.
    /// Se usa antes de escribir en `patients`, para no provocar escrituras inútiles
    /// en cada visita al perfil.
    public static func hayQueGuardar(remoto: Patient?, fusionado: Patient) -> Bool {
        guard let remoto else {
            // Sin documento remoto: solo merece la pena escribir si hay algo.
            return !fusionado.estaVacio
        }
        if remoto.estaVacio && !fusionado.estaVacio { return true }

        if remoto.fullName.trimmed != fusionado.fullName.trimmed && fusionado.fullName.hasContent {
            return true
        }
        if remoto.email.trimmed != fusionado.email.trimmed && fusionado.email.hasContent {
            return true
        }
        if remoto.phone.trimmed != fusionado.phone.trimmed && fusionado.phone.hasContent {
            return true
        }
        if remoto.age != fusionado.age && fusionado.age > 0 {
            return true
        }
        if remoto.bloodType.trimmed != fusionado.bloodType.trimmed && fusionado.bloodType.hasContent {
            return true
        }
        if remoto.insurance.trimmed != fusionado.insurance.trimmed && fusionado.insurance.hasContent {
            return true
        }
        if remoto.allergies.trimmed != fusionado.allergies.trimmed && fusionado.allergies.hasContent {
            return true
        }
        return false
    }
}
