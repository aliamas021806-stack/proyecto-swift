//
//  Resource.swift
//  CitasMedicasCore
//
//  §10 — Nunca una pantalla en blanco: siempre uno de los tres estados.
//

import Foundation

public enum Resource<Value: Sendable>: Sendable {
    case loading
    case success(Value)
    case failure(String)      // mensaje YA traducido al español

    public var value: Value? {
        if case .success(let v) = self { return v }
        return nil
    }

    public var errorMessage: String? {
        if case .failure(let m) = self { return m }
        return nil
    }

    public var isLoading: Bool {
        if case .loading = self { return true }
        return false
    }
}
