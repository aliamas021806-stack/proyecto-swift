//
//  HTTPClient.swift
//  CitasMedicasCore
//
//  §2/§5 — `URLSession` + async/await + Codable. Un token opcional por petición.
//

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public enum HTTPMethod: String, Sendable {
    case get = "GET"
    case post = "POST"
    case patch = "PATCH"
    case delete = "DELETE"
}

public struct HTTPResponse: Sendable {
    public let status: Int
    public let data: Data

    public init(status: Int, data: Data) {
        self.status = status
        self.data = data
    }

    public var isSuccess: Bool { (200...299).contains(status) }
}

public protocol HTTPClient: Sendable {
    func send(_ request: URLRequest) async throws -> HTTPResponse
}

/// Cliente real sobre `URLSession`.
public final class URLSessionHTTPClient: HTTPClient, @unchecked Sendable {

    private let session: URLSession
    private let timeout: TimeInterval

    public init(session: URLSession = .shared, timeout: TimeInterval = 20) {
        self.session = session
        self.timeout = timeout
    }

    public func send(_ request: URLRequest) async throws -> HTTPResponse {
        var peticion = request
        if peticion.timeoutInterval <= 0 || peticion.timeoutInterval > 120 {
            peticion.timeoutInterval = timeout
        }
        peticion.setValue("application/json", forHTTPHeaderField: "Content-Type")
        peticion.setValue("application/json", forHTTPHeaderField: "Accept")

        do {
            let (data, respuesta) = try await session.data(for: peticion)
            guard let http = respuesta as? HTTPURLResponse else {
                throw APIError.red
            }
            return HTTPResponse(status: http.statusCode, data: data)
        } catch let error as APIError {
            throw error
        } catch {
            throw APIError.red
        }
    }
}

// MARK: - Construcción de peticiones

public enum RequestFactory {

    /// JSON encoder/decoder sin estrategias especiales (Firestore ya usa String).
    public static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        return d
    }()

    public static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        return e
    }()

    public static func make(url: URL,
                            method: HTTPMethod,
                            body: Data? = nil,
                            bearer: String? = nil) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let bearer, !bearer.isEmpty {
            request.setValue("Bearer \(bearer)", forHTTPHeaderField: "Authorization")
        }
        return request
    }

    public static func make<T: Encodable>(url: URL,
                                          method: HTTPMethod,
                                          encodable: T,
                                          bearer: String? = nil) throws -> URLRequest {
        let data = try encoder.encode(encodable)
        return make(url: url, method: method, body: data, bearer: bearer)
    }

    /// Formulario `x-www-form-urlencoded` para `securetoken`.
    public static func form(_ pares: [(String, String)]) -> Data {
        let cadena = pares
            .map { "\($0.0)=\($0.1.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? $0.1)" }
            .joined(separator: "&")
        return Data(cadena.utf8)
    }
}
