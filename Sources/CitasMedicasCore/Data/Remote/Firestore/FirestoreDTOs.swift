//
//  FirestoreDTOs.swift
//  CitasMedicasCore
//
//  §5.2 — Firestore no devuelve JSON plano: cada campo viene envuelto por tipo.
//  Todos los campos son `Optional` para distinguir «campo ausente» de «valor cero».
//

import Foundation

// MARK: - Valor tipado de Firestore

/// Un campo tal y como viaja en Firestore: exactamente una de estas claves.
public struct FirestoreValue: Codable, Sendable, Equatable {
    public var stringValue: String?
    public var integerValue: String?      // ← viaja como STRING
    public var doubleValue: Double?
    public var booleanValue: Bool?
    public var timestampValue: String?
    public var arrayValue: FirestoreArray?
    public var mapValue: FirestoreMap?
    public var nullValue: Bool?           // el JSON trae `null`; se decodifica aparte
    public var referenceValue: String?

    public init(stringValue: String? = nil,
                integerValue: String? = nil,
                doubleValue: Double? = nil,
                booleanValue: Bool? = nil,
                timestampValue: String? = nil,
                arrayValue: FirestoreArray? = nil,
                mapValue: FirestoreMap? = nil,
                nullValue: Bool? = nil,
                referenceValue: String? = nil) {
        self.stringValue = stringValue
        self.integerValue = integerValue
        self.doubleValue = doubleValue
        self.booleanValue = booleanValue
        self.timestampValue = timestampValue
        self.arrayValue = arrayValue
        self.mapValue = mapValue
        self.nullValue = nullValue
        self.referenceValue = referenceValue
    }

    // MARK: Azúcar de escritura

    public static func string(_ v: String) -> FirestoreValue {
        FirestoreValue(stringValue: v)
    }

    public static func integer(_ v: Int64) -> FirestoreValue {
        FirestoreValue(integerValue: String(v))
    }

    public static func integer(_ v: Int) -> FirestoreValue {
        FirestoreValue(integerValue: String(v))
    }

    public static func double(_ v: Double) -> FirestoreValue {
        FirestoreValue(doubleValue: v)
    }

    public static func bool(_ v: Bool) -> FirestoreValue {
        FirestoreValue(booleanValue: v)
    }

    // MARK: Lectura tolerante

    /// Texto del campo. Acepta `stringValue` y, por robustez, números como texto.
    public var text: String? {
        if let stringValue { return stringValue }
        if let integerValue { return integerValue }
        if let doubleValue { return String(doubleValue) }
        return nil
    }

    public var int: Int? {
        if let integerValue, let n = Int(integerValue) { return n }
        if let doubleValue { return Int(doubleValue) }
        if let stringValue, let n = Int(stringValue) { return n }
        return nil
    }

    public var int64: Int64? {
        if let integerValue, let n = Int64(integerValue) { return n }
        if let doubleValue { return Int64(doubleValue.rounded()) }
        if let stringValue, let n = Int64(stringValue) { return n }
        return nil
    }

    public var number: Double? {
        if let doubleValue { return doubleValue }
        if let integerValue, let n = Double(integerValue) { return n }
        if let stringValue, let n = Double(stringValue) { return n }
        return nil
    }

    public var flag: Bool? {
        if let booleanValue { return booleanValue }
        if let stringValue {
            let v = stringValue.lowercased()
            if v == "true" { return true }
            if v == "false" { return false }
        }
        return nil
    }

    /// El campo existe pero es nulo.
    public var isNull: Bool {
        nullValue != nil
    }
}

public struct FirestoreArray: Codable, Sendable, Equatable {
    public var values: [FirestoreValue]?
    public init(values: [FirestoreValue]? = nil) { self.values = values }
}

public struct FirestoreMap: Codable, Sendable, Equatable {
    public var fields: [String: FirestoreValue]?
    public init(fields: [String: FirestoreValue]? = nil) { self.fields = fields }
}

// MARK: - Documento

public struct FirestoreDocument: Codable, Sendable, Equatable {
    /// Ruta completa: `projects/p/databases/(default)/documents/doctors/doc_01`.
    public var name: String?
    public var fields: [String: FirestoreValue]?
    public var createTime: String?
    public var updateTime: String?
    public var readTime: String?      // los elementos vacíos de runQuery solo traen esto

    public init(name: String? = nil,
                fields: [String: FirestoreValue]? = nil,
                createTime: String? = nil,
                updateTime: String? = nil,
                readTime: String? = nil) {
        self.name = name
        self.fields = fields
        self.createTime = createTime
        self.updateTime = updateTime
        self.readTime = readTime
    }

    /// Último segmento de `name` — el id corto del documento.
    /// `doc_medico_demo02_example_com`, no la ruta completa.
    public var shortId: String {
        guard let name, !name.isEmpty else { return "" }
        return name.split(separator: "/").last.map(String.init) ?? ""
    }

    /// `true` si el elemento es un hueco de `runQuery` (solo `readTime`).
    public var isEmptyResult: Bool {
        fields == nil
    }
}

// MARK: - Respuestas de colección y consulta

public struct FirestoreListResponse: Codable, Sendable, Equatable {
    /// **Ausente** si la colección está vacía — no es un error.
    public var documents: [FirestoreDocument]?
    public var nextPageToken: String?

    public init(documents: [FirestoreDocument]? = nil, nextPageToken: String? = nil) {
        self.documents = documents
        self.nextPageToken = nextPageToken
    }

    public var safeDocuments: [FirestoreDocument] {
        (documents ?? []).filter { !$0.isEmptyResult }
    }
}

public struct FirestoreQueryResult: Codable, Sendable, Equatable {
    public var document: FirestoreDocument?
    public var readTime: String?

    public init(document: FirestoreDocument? = nil, readTime: String? = nil) {
        self.document = document
        self.readTime = readTime
    }
}

/// Cuerpo de creación/actualización: `{ "fields": { ... } }`.
public struct FirestoreWriteBody: Codable, Sendable, Equatable {
    public var fields: [String: FirestoreValue]

    public init(fields: [String: FirestoreValue]) {
        self.fields = fields
    }
}

// MARK: - Cuerpo de runQuery

public struct StructuredQuery: Codable, Sendable, Equatable {
    public var from: [CollectionSelector]
    public var `where`: QueryFilter?
    public var limit: Int?
    public var orderBy: [OrderBy]?

    public init(from: [CollectionSelector], where: QueryFilter? = nil, limit: Int? = 200) {
        self.from = from
        self.where = `where`
        self.limit = limit
    }

    public struct CollectionSelector: Codable, Sendable, Equatable {
        public var collectionId: String
        public init(collectionId: String) { self.collectionId = collectionId }
    }

    public struct OrderBy: Codable, Sendable, Equatable {
        public var field: FieldReference
        public var direction: String        // "ASCENDING" | "DESCENDING"
        public init(field: FieldReference, direction: String = "ASCENDING") {
            self.field = field
            self.direction = direction
        }
    }

    // §11.1 — Un `fieldFilter` suelto provoca HTTP 400. Siempre dentro de
    // `compositeFilter` con `op: "AND"`, aunque haya un solo filtro.
    public struct QueryFilter: Codable, Sendable, Equatable {
        public var compositeFilter: CompositeFilter?
        public var fieldFilter: FieldFilter?

        public init(compositeFilter: CompositeFilter) {
            self.compositeFilter = compositeFilter
        }

        public init(fieldFilter: FieldFilter) {
            self.fieldFilter = fieldFilter
        }

        public static func and(_ filters: [FieldFilter]) -> QueryFilter {
            QueryFilter(compositeFilter: CompositeFilter(op: "AND", filters: filters))
        }

        /// Un único filtro, sin envolver en `compositeFilter`: `where: .single(...)`.
        public static func single(_ filter: FieldFilter) -> QueryFilter {
            QueryFilter(fieldFilter: filter)
        }
    }

    public struct CompositeFilter: Codable, Sendable, Equatable {
        public var op: String               // "AND"
        /// ⚠️ BUG REAL CORREGIDO: cada elemento de `filters` debe ser un
        /// `QueryFilter` (`{"fieldFilter": {...}}`). Antes el array era de
        /// `FieldFilter`, así que se serializaba `{"field":..., "op":...}`
        /// suelto y Firestore respondía
        /// 400 «Unknown name "field" at filters[0]» → la app lo disfrazaba de
        /// «no hay citas» y Mis Citas salía vacía aunque hubiera datos.
        public var filters: [QueryFilter]

        public init(op: String = "AND", filters: [FieldFilter]) {
            self.op = op
            self.filters = filters.map { QueryFilter(fieldFilter: $0) }
        }
    }

    public struct FieldFilter: Codable, Sendable, Equatable {
        public var field: FieldReference
        public var op: String               // "EQUAL" | "LESS_THAN_OR_EQUAL"...
        public var value: FirestoreValue

        public init(field: FieldReference, op: String, value: FirestoreValue) {
            self.field = field
            self.op = op
            self.value = value
        }

        public static func equal(_ path: String, _ value: String) -> FieldFilter {
            FieldFilter(field: FieldReference(fieldPath: path),
                        op: "EQUAL",
                        value: .string(value))
        }
    }

    public struct FieldReference: Codable, Sendable, Equatable {
        public var fieldPath: String
        public init(fieldPath: String) { self.fieldPath = fieldPath }
    }

    public struct QueryBody: Codable, Sendable, Equatable {
        public var structuredQuery: StructuredQuery
        public init(structuredQuery: StructuredQuery) {
            self.structuredQuery = structuredQuery
        }
    }
}

// MARK: - Identity Toolkit

public struct AuthResponse: Codable, Sendable {
    public let localId: String?          // = uid
    public let email: String?
    public let idToken: String?
    public let refreshToken: String?
    public let expiresIn: String?        // segundos, como STRING
    public let displayName: String?
    public let error: AuthErrorBody?

    public init(localId: String? = nil,
                email: String? = nil,
                idToken: String? = nil,
                refreshToken: String? = nil,
                expiresIn: String? = nil,
                displayName: String? = nil,
                error: AuthErrorBody? = nil) {
        self.localId = localId
        self.email = email
        self.idToken = idToken
        self.refreshToken = refreshToken
        self.expiresIn = expiresIn
        self.displayName = displayName
        self.error = error
    }
}

public struct AuthErrorBody: Codable, Sendable, Equatable {
    public let code: Int?
    public let message: String?
    public init(code: Int? = nil, message: String? = nil) {
        self.code = code
        self.message = message
    }

    /// `"EMAIL_NOT_FOUND"` a partir de `"INVALID_LOGIN_CREDENTIALS : ..."`.
    public var codeString: String {
        (message ?? "").uppercased()
    }
}

/// Respuesta de `securetoken` (snake_case).
public struct RefreshTokenResponse: Codable, Sendable {
    public let idToken: String?
    public let refreshToken: String?
    public let expiresIn: String?
    public let error: AuthErrorBody?

    enum CodingKeys: String, CodingKey {
        case idToken = "id_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
        case error
    }
}
