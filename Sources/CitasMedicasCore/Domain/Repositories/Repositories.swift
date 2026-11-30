//
//  Repositories.swift
//  CitasMedicasCore
//
//  §2 — Protocolos de repositorio. El dominio no conoce SwiftUI, ni URLSession,
//  ni SwiftData: solo estos contratos `async throws`.
//

import Foundation

public protocol AuthRepository: Sendable {
    func login(email: String, password: String) async throws -> User
    func register(_ request: RegisterRequest) async throws -> User
    func logout() async
}

public protocol DoctorRepository: Sendable {
    func specialties() async throws -> [Specialty]
    func doctors() async throws -> [Doctor]
    func doctors(specialtyId: String) async throws -> [Doctor]
    func doctor(id: String) async throws -> Doctor
    func availableSlots(doctorId: String) async throws -> [TimeSlot]
    func createDoctor(_ ficha: DoctorDraft) async throws -> Doctor
    /// El médico completa sus datos profesionales (sin tocar `email`).
    func updateDoctorProfile(doctorId: String, phone: String, hospital: String,
                             bio: String, fee: Double) async throws
    /// La edad solo se escribe al reclamar la ficha (el administrador no la sabe).
    func updateDoctorAge(doctorId: String, age: Int) async throws
}

public protocol AppointmentRepository: Sendable {
    /// Reactivo local (SwiftData en la app, en memoria en tests).
    func observeAll() -> AsyncStream<[Appointment]>
    func create(_ appointment: Appointment) async throws -> String
    func cancel(id: String) async throws
    func delete(_ appointment: Appointment) async throws
    func doctorAgenda(doctorId: String) async throws -> AgendaSnapshot
    func doctorAgenda(doctorId: String, dia: String) async throws -> AgendaSnapshot
    func updateStatus(appointmentId: String, status: AppointmentStatus) async throws
    /// Todas las citas del médico (para las cifras del Perfil, §11.6).
    func allForDoctor(doctorId: String) async throws -> [Appointment]
    /// Todas las citas del paciente (para las cifras del Perfil, §11.6).
    func allForOwner(ownerId: String) async throws -> [Appointment]
}

public protocol PatientRepository: Sendable {
    func patient(id: String) async throws -> Patient?
    func savePatient(_ patient: Patient) async throws
}

public protocol UserRoleRepository: Sendable {
    func loadRole(uid: String, email: String?) async throws -> RoleResolution
}

/// Servicio de token (§5.1): guardar, leer con margen de seguridad y refrescar.
public protocol TokenProviding: Sendable {
    func currentToken() async -> String?
    func forceRefresh() async -> String?
    func save(idToken: String?, refreshToken: String?, expiresIn: TimeInterval?)
    func clear()
}
