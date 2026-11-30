//
//  FirestoreRestService.swift
//  CitasMedicasCore
//
//  §5.2 — Cliente Firestore REST. CERO SDK. Cada qué se hace y por qué:
//
//  · Listar colección        GET    {base}{coleccion}?key=…
//  · Leer documento          GET    {base}{coleccion}/{id}
//  · Crear (id autogenerado) POST   {base}{coleccion}
//  · Actualizar parcial      PATCH  {base}{coleccion}/{id}?updateMask.fieldPaths=…
//  · Borrar                  DELETE {base}{coleccion}/{id}
//  · Consulta estructurada   POST   {base}:runQuery     ← cuelga de la BASE
//

import Foundation

public final class FirestoreRestService: @unchecked Sendable {

    private let client: HTTPClient
    private let urls: FirestoreURLBuilder
    private let tokenStore: TokenProviding?

    public init(client: HTTPClient = URLSessionHTTPClient(),
                urls: FirestoreURLBuilder = FirestoreURLBuilder(),
                tokenStore: TokenProviding? = nil) {
        self.client = client
        self.urls = urls
        self.tokenStore = tokenStore
    }

    // MARK: - Lectura

    /// Lista una colección. `documents` ausente ⇒ `[]` (no es un error).
    public func list(_ collection: String, limit: Int? = nil) async throws -> [FirestoreDocument] {
        guard var url = urls.collection(collection) else { throw APIError.urlInvalida }
        if let limit, limit > 0,
           var comps = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            var items = comps.queryItems ?? []
            items.append(URLQueryItem(name: "pageSize", value: String(limit)))
            comps.queryItems = items
            if let nueva = comps.url { url = nueva }
        }
        let respuesta = try await send(url: url, method: .get, body: nil)
        let decoded: FirestoreListResponse = try decode(respuesta)
        return decoded.safeDocuments
    }

    /// Lee un documento. Devuelve `nil` en 404 (no es error: «no hay perfil» §9.4).
    public func get(_ collection: String, _ id: String) async throws -> FirestoreDocument? {
        guard let url = urls.document(collection, id) else { throw APIError.urlInvalida }
        let respuesta = try await send(url: url, method: .get, body: nil)
        if respuesta.status == 404 { return nil }
        return try decode(respuesta)
    }

    // MARK: - Escritura

    /// Crea un documento en una ruta concreta (`POST .../{coleccion}?documentId=`).
    @discardableResult
    public func create(_ collection: String,
                       id: String? = nil,
                       fields: [String: FirestoreValue]) async throws -> FirestoreDocument {
        guard var url = urls.collection(collection) else { throw APIError.urlInvalida }
        if let id, id.hasContent,
           var comps = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            var items = comps.queryItems ?? []
            items.append(URLQueryItem(name: "documentId", value: id))
            comps.queryItems = items
            if let nueva = comps.url { url = nueva }
        }
        let body = try RequestFactory.encoder.encode(FirestoreWriteBody(fields: fields))
        let respuesta = try await send(url: url, method: .post, body: body)
        let decoded: FirestoreDocument = try decode(respuesta)
        return decoded
    }

    /// Crea un documento con **id autogenerado** (el id está al final de `name`).
    @discardableResult
    public func createWithAutoId(_ collection: String,
                                 fields: [String: FirestoreValue]) async throws -> FirestoreDocument {
        try await create(collection, id: nil, fields: fields)
    }

    /// §11.2 — `PATCH` **siempre con `updateMask`**. Sin máscara Firestore
    /// reemplaza el documento entero y borra fecha, hora, doctor, dueño, motivo…
    public func update(_ collection: String,
                       id: String,
                       fields: [String: FirestoreValue]) async throws {
        let paths = fields.keys.sorted()
        guard let url = urls.documentForUpdate(collection, id, fieldPaths: paths) else {
            throw APIError.urlInvalida
        }
        let body = try RequestFactory.encoder.encode(FirestoreWriteBody(fields: fields))
        _ = try await send(url: url, method: .patch, body: body)
    }

    public func delete(_ collection: String, id: String) async throws {
        guard let url = urls.document(collection, id) else { throw APIError.urlInvalida }
        _ = try await send(url: url, method: .delete, body: nil)
    }

    // MARK: - Crear o actualizar (upsert)

    /// Escribe un documento con id conocido creándolo si aún no existe.
    ///
    /// ⚠️ BUG REAL CORREGIDO — «no se crea nada en `patients` / `users`».
    ///
    /// Las reglas del proyecto solo permiten **`create`** (`POST`) sobre
    /// `users/{uid}` y `patients/{uid}` cuando el documento todavía no existe;
    /// un `PATCH` sobre un documento inexistente devuelve **403
    /// PERMISSION_DENIED**, no 404. Comprobado contra el proyecto real:
    ///
    ///     POST  users/{uid}      → 200 (lo crea)
    ///     PATCH users/{uid}      → 403 (no existe todavía)
    ///     GET   users/{uid}      → 200
    ///     PATCH users/{uid}      → 200 (ya existe)
    ///
    /// Como el registro usaba `PATCH`, el expediente del paciente NUNCA se
    /// creaba. Ahora se prueba `POST` primero y, si el documento ya existía
    /// (409 ALREADY_EXISTS o si el `GET` lo encuentra), se hace `PATCH`.
    @discardableResult
    public func upsert(_ collection: String,
                       id: String,
                       fields: [String: FirestoreValue]) async throws -> FirestoreDocument? {
        guard id.hasContent, !fields.isEmpty else { return nil }
        do {
            return try await create(collection, id: id, fields: fields)
        } catch {
            // 409 = ya existía; cualquier otro error se comprueba con un GET
            // para no enmascarar un problema de permisos real.
            _ = error
        }
        guard let actual = try await get(collection, id) else {
            // No se pudo crear y tampoco existe: el fallo era de permisos.
            throw APIError.firestore(status: 403,
                                     message: "No tienes permiso para escribir en \(collection)")
        }
        let nuevos = camposQueCambian(actual: actual, deseados: fields)
        guard !nuevos.isEmpty else { return actual }
        try await update(collection, id: id, fields: nuevos)
        return try await get(collection, id) ?? actual
    }

    /// Solo los campos cuyo valor difiere del que ya hay (§11.3: nunca se
    /// reescribe con vacío lo que ya tenía contenido).
    private func camposQueCambian(actual: FirestoreDocument,
                                  deseados: [String: FirestoreValue]) -> [String: FirestoreValue] {
        let existentes = actual.fields ?? [:]
        var out: [String: FirestoreValue] = [:]
        for (clave, valor) in deseados {
            let previo = existentes[clave]
            let textoNuevo = (valor.text ?? "").trimmed
            let textoPrevio = (previo?.text ?? "").trimmed
            if textoNuevo.isEmpty && !textoPrevio.isEmpty { continue }
            if previo == nil || previo?.text != valor.text { out[clave] = valor }
        }
        return out
    }

    // MARK: - §11.1 runQuery

    /// Consulta estructurada. La colección va **en el cuerpo**.
    /// `runQuery` sin coincidencias ⇒ 200 con `[]` (lista vacía, **no** error).
    public func runQuery(collection: String,
                         filters: [StructuredQuery.FieldFilter] = [],
                         limit: Int = 200) async throws -> [FirestoreDocument] {
        guard let url = urls.runQuery() else { throw APIError.urlInvalida }

        let query = StructuredQuery(
            from: [.init(collectionId: collection)],
            where: filters.isEmpty ? nil : .and(filters),
            limit: limit
        )
        let body = try RequestFactory.encoder.encode(StructuredQuery.QueryBody(structuredQuery: query))
        let respuesta = try await send(url: url, method: .post, body: body)

        // 200 con cuerpo `[]`: es una lista vacía.
        let resultados: [FirestoreQueryResult]
        do {
            resultados = try RequestFactory.decoder.decode([FirestoreQueryResult].self,
                                                           from: respuesta.data)
        } catch {
            if respuesta.status == 404 { return [] }
            // ⚠️ BUG REAL CORREGIDO: antes cualquier respuesta no decodificable
            // se devolvía como lista vacía, así que un HTTP 400 (payload mal
            // formado) se disfrazaba de «no hay citas» y rompía §6.4 sin que
            // nadie se enterara. Ahora se propaga el error de Firestore.
            throw APIError.firestore(status: respuesta.status,
                                     message: Self.errorMessage(from: respuesta.data))
        }
        return resultados.compactMap { $0.document }.filter { !$0.isEmptyResult }
    }

    // MARK: - Interno

    private func send(url: URL, method: HTTPMethod, body: Data?) async throws -> HTTPResponse {
        let token = await tokenStore?.currentToken()
        let request = RequestFactory.make(url: url, method: method, body: body, bearer: token)
        var respuesta = try await client.send(request)

        // Si Firestore rechaza el token, se fuerza una renovación y se reintenta
        // una sola vez (el reloj del dispositivo pudo adelantarse, §5.1).
        if (respuesta.status == 401 || respuesta.status == 403),
           let tokenStore,
           !(token ?? "").isEmpty,
           let nuevo = await tokenStore.forceRefresh(),
           nuevo != token {
            let reintento = RequestFactory.make(url: url, method: method, body: body, bearer: nuevo)
            respuesta = try await client.send(reintento)
        }
        return respuesta
    }

    private func decode<T: Decodable>(_ respuesta: HTTPResponse) throws -> T {
        guard respuesta.isSuccess else {
            throw APIError.firestore(status: respuesta.status,
                                     message: Self.errorMessage(from: respuesta.data))
        }
        do {
            return try RequestFactory.decoder.decode(T.self, from: respuesta.data)
        } catch {
            throw APIError.decodificacion
        }
    }

    static func errorMessage(from data: Data) -> String? {
        struct Envelope: Decodable {
            struct Inner: Decodable { let message: String? }
            let error: Inner?
        }
        return (try? JSONDecoder().decode(Envelope.self, from: data))?.error?.message
    }
}
