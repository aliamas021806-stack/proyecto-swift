//
//  FirestoreURLBuilder.swift
//  CitasMedicasCore
//
//  §11.1 — Construcción de URLs con `URLComponents`.
//
//  Los dos bugs reales que costaron una versión entera en Android:
//  1. `documents:runQuery` cuelga de la BASE DE DATOS, no de la colección:
//     la colección viaja en el cuerpo (`structuredQuery.from[].collectionId`).
//  2. `PATCH` sin `updateMask` REEMPLAZA el documento entero y borra los campos
//     que no se envían.
//

import Foundation

public struct FirestoreURLBuilder: Sendable {

    public let projectId: String
    public let databaseId: String
    public let apiKey: String

    public init(projectId: String, databaseId: String = "(default)", apiKey: String) {
        self.projectId = projectId
        self.databaseId = databaseId
        self.apiKey = apiKey
    }

    public init(config: FirebaseConfig.Type = FirebaseConfig.self) {
        self.projectId = FirebaseConfig.projectId
        self.databaseId = FirebaseConfig.databaseId
        self.apiKey = FirebaseConfig.apiKey
    }

    // MARK: - Base

    /// `.../documents/` — con barra final, para colgar la colección detrás.
    public var baseDocumentsURL: String {
        let db = databaseId.isEmpty ? "(default)" : databaseId
        return "https://firestore.googleapis.com/v1/projects/\(projectId)/databases/\(db)/documents/"
    }

    // MARK: - Operaciones

    /// `.../documents/{coleccion}` — listar o crear.
    public func collection(_ name: String) -> URL? {
        guard let url = URL(string: baseDocumentsURL + name) else { return nil }
        return authorize(url)
    }

    /// `.../documents/{coleccion}/{id}` — leer, PATCH o DELETE.
    public func document(_ collection: String, _ id: String) -> URL? {
        guard !id.trimmed.isEmpty else { return nil }
        guard let url = URL(string: baseDocumentsURL + collection + "/" + id) else { return nil }
        return authorize(url)
    }

    /// `.../documents/{coleccion}/{id}?updateMask.fieldPaths=a&updateMask.fieldPaths=b`
    ///
    /// §11.2 — La máscara es **obligatoria** y solo puede contener los campos que
    /// las reglas permiten tocar (`status` y `reason` en `appointments`).
    public func documentForUpdate(_ collection: String,
                                  _ id: String,
                                  fieldPaths: [String]) -> URL? {
        guard !fieldPaths.isEmpty else { return nil }
        guard var comps = URLComponents(string: baseDocumentsURL + collection + "/" + id) else {
            return nil
        }
        var items = comps.queryItems ?? []
        // Firebase exige `?key=`; la máscara va como parámetros repetidos.
        for path in fieldPaths where !path.trimmed.isEmpty {
            items.append(URLQueryItem(name: "updateMask.fieldPaths", value: path))
        }
        if !apiKey.isEmpty {
            items.append(URLQueryItem(name: "key", value: apiKey))
        }
        comps.queryItems = items
        return comps.url
    }

    /// §11.1 — `.../documents:runQuery` (nótese: **sin** `/{coleccion}` delante).
    public func runQuery() -> URL? {
        let db = databaseId.isEmpty ? "(default)" : databaseId
        let raw = "https://firestore.googleapis.com/v1/projects/\(projectId)/databases/\(db)/documents:runQuery"
        guard var comps = URLComponents(string: raw) else { return nil }
        if !apiKey.isEmpty {
            comps.queryItems = [URLQueryItem(name: "key", value: apiKey)]
        }
        return comps.url
    }

    // MARK: - Autorización

    /// Añade `?key={API_KEY}` **si la URL no lo lleva ya**.
    /// El `Authorization: Bearer` lo pone el cliente HTTP.
    public func authorize(_ url: URL) -> URL {
        guard !apiKey.isEmpty else { return url }
        guard var comps = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return url }
        var items = comps.queryItems ?? []
        if items.contains(where: { $0.name == "key" }) { return url }
        items.append(URLQueryItem(name: "key", value: apiKey))
        comps.queryItems = items
        return comps.url ?? url
    }
}
