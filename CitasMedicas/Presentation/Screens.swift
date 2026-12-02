//
//  Screens.swift
//  §6.2 – §6.8 — Pantallas de la app en SwiftUI.
//
//  Todas: fondo `background`, safeArea respetado, ScrollView donde hay contenido
//  largo y estados cargando / error / vacío explícitos (§10). Ninguna pantalla
//  en blanco.
//

import SwiftUI
import CitasMedicasCore

// MARK: - §6.8 MainTabView (el menú se construye según el rol)

struct MainTabView: View {
    let role: UserRole

    /// Pestañas por defecto: paciente → Doctores; médico → Mi Agenda; admin → Médicos.
    @State private var seleccion: String = ""

    var body: some View {
        // Un TabView por rol: así el menú no contiene las pestañas de los otros
        // roles (no hay pantallas ocultas con `if`, §6.8).
        Group {
            switch role {
            case .patient:
                TabView(selection: $seleccion) {
                    DoctorsView()
                        .tabItem { Label("Doctores", systemImage: "magnifyingglass") }
                        .tag("doctores")
                    AppointmentsView()
                        .tabItem { Label("Mis Citas", systemImage: "calendar") }
                        .tag("citas")
                    ProfileView()
                        .tabItem { Label("Perfil", systemImage: "person.crop.circle") }
                        .tag("perfil")
                }
            case .doctor:
                TabView(selection: $seleccion) {
                    AgendaView()
                        .tabItem { Label("Mi Agenda", systemImage: "calendar.badge.clock") }
                        .tag("agenda")
                    ProfileView()
                        .tabItem { Label("Perfil", systemImage: "person.crop.circle") }
                        .tag("perfil")
                }
            case .admin:
                TabView(selection: $seleccion) {
                    AdminDoctorsView()
                        .tabItem { Label("Médicos", systemImage: "person.badge.plus") }
                        .tag("medicos")
                    ProfileView()
                        .tabItem { Label("Perfil", systemImage: "person.crop.circle") }
                        .tag("perfil")
                }
            }
        }
        .tint(Palette.primary)
        .onAppear { if seleccion.isEmpty { seleccion = pestañaInicial } }
        .onChange(of: role) { _, _ in seleccion = pestañaInicial }
    }

    private var pestañaInicial: String {
        switch role {
        case .patient: return "doctores"
        case .doctor:  return "agenda"
        case .admin:   return "medicos"
        }
    }
}

// MARK: - §6.2 Doctores

struct DoctorsView: View {

    @Environment(SessionModel.self) private var session
    @Environment(AppContainer.self) private var container
    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var estado: Resource<[Doctor]> = .loading
    @State private var especialidades: [Specialty] = []
    @State private var buscador = ""
    @State private var especialidadSel: String?
    @State private var doctorSeleccionado: Doctor?

    private var spacing: Spacing { Spacing.from(sizeClass) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: spacing.md) {
                    saludo
                    campoBuscador
                    seccionEspecialidades
                    seccionDoctores
                }
                .padding(.horizontal, spacing.md)
                .padding(.bottom, spacing.lg)
            }
            .screenBackground()
            .navigationDestination(item: $doctorSeleccionado) { doctor in
                DoctorDetailView(doctor: doctor)
            }
        }
        .task { await cargar() }
    }

    private var saludo: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(session.user?.fullName.hasContent == true
                 ? "Hola, \(session.user!.firstName) 👋"
                 : "Hola 👋")
                .font(Typography.screenTitle)
                .foregroundStyle(Palette.textPrimary)
            Text(session.user.map { "\($0.age) años · Encuentra a tu especialista" }
                 ?? "Encuentra a tu especialista")
                .font(Typography.subtitle)
                .foregroundStyle(Palette.textSecondary)
        }
        .padding(.top, spacing.sm)
    }

    private var campoBuscador: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(Palette.textSecondary)
            TextField("Buscar doctor o especialidad…", text: $buscador)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
        .padding(.horizontal, 14)
        .frame(height: 48)
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Palette.divider, lineWidth: 1)
        )
    }

    // Carrusel en iPhone, grilla en iPad (§6.2)
    private var seccionEspecialidades: some View {
        VStack(alignment: .leading, spacing: spacing.sm) {
            SectionHeader(title: "Especialidades Médicas")
            if sizeClass == .regular {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                          spacing: 8) {
                    chipsEspecialidad
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) { chipsEspecialidad }
                }
            }
        }
    }

    private var chipsEspecialidad: some View {
        ForEach(especialidades) { especialidad in
            let seleccionada = especialidadSel == especialidad.id
            Button {
                especialidadSel = seleccionada ? nil : especialidad.id
            } label: {
                Text("\(especialidad.iconEmoji) \(especialidad.name)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(seleccionada ? .white : Palette.textPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(seleccionada ? Palette.primary : Palette.surface)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(seleccionada ? Color.clear : Palette.divider, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
    }

    private var seccionDoctores: some View {
        VStack(alignment: .leading, spacing: spacing.sm) {
            SectionHeader(title: "Doctores destacados")
            switch estado {
            case .loading:
                ProgressView().frame(maxWidth: .infinity).padding(.vertical, 40)
            case .failure(let mensaje):
                ErrorState(message: mensaje) { Task { await cargar() } }
            case .success(let doctores):
                let lista = filtrar(doctores)
                if lista.isEmpty {
                    EmptyState(icon: "🔍",
                               title: "No se encontraron doctores",
                               actionTitle: "Reintentar") { Task { await cargar() } }
                } else {
                    ForEach(lista) { doctor in
                        Button { doctorSeleccionado = doctor } label: {
                            DoctorCard(doctor: doctor, avatarSize: spacing.avatarSize)
                        }
                        .buttonStyle(.plain)
                        .padding(.bottom, spacing.gridSpacing > 0 ? spacing.gridSpacing : 8)
                    }
                }
            }
        }
    }

    /// Filtro en memoria por nombre o especialidad, sin acentos ni mayúsculas.
    private func filtrar(_ doctores: [Doctor]) -> [Doctor] {
        let texto = buscador.trimmed.foldedForSearch
        return doctores.filter { doctor in
            let okEspecialidad = especialidadSel == nil || doctor.specialtyId == especialidadSel
            let okTexto = texto.isEmpty
                || doctor.fullName.foldedForSearch.contains(texto)
                || doctor.specialtyName.foldedForSearch.contains(texto)
            return okEspecialidad && okTexto
        }
    }

    private func cargar() async {
        estado = .loading
        do {
            async let docs = container.getDoctors.call(specialtyId: nil)
            async let esps = container.getSpecialties.call()
            estado = .success(try await docs)
            especialidades = (try? await esps) ?? MockData.especialidades
        } catch let apiError as APIError {
            estado = .failure(apiError.mensaje)
        } catch {
            estado = .failure("No se pudo conectar. Revisa tu conexión a internet")
        }
    }
}

// MARK: - Tarjeta de doctor

struct DoctorCard: View {
    let doctor: Doctor
    var avatarSize: CGFloat = 56

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(initials: doctor.initials, size: avatarSize)
            VStack(alignment: .leading, spacing: 2) {
                Text(doctor.fullName)
                    .font(Typography.cardTitle)
                    .foregroundStyle(Palette.textPrimary)
                    .lineLimit(1)
                Text(doctor.specialtyName)
                    .font(Typography.subtitle)
                    .foregroundStyle(Palette.primary)
                Text(doctor.metadataLine)
                    .font(Typography.metadata)
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Text(doctor.feeLabel)
                .font(Typography.fee)
                .foregroundStyle(Palette.primary)
        }
        .padding(16)
        .cardStyle()
    }
}

// MARK: - §6.3 Detalle del médico y reserva

struct DoctorDetailView: View {

    let doctor: Doctor

    @Environment(SessionModel.self) private var session
    @Environment(AppContainer.self) private var container
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var fechas: [String] = DateISO.getSelectableDates()
    @State private var fechaSel: String = ""
    @State private var slots: [TimeSlot] = []
    @State private var horaSel: String?
    @State private var motivo = ""
    @State private var confirmando = false
    @State private var toast: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                cabecera
                bloqueBio
                selectorFecha
                selectorHorario
                AppTextField(label: "Motivo de la consulta (opcional)", text: $motivo,
                             capitalize: .sentences)
                PrimaryButton(title: "Confirmar cita", isLoading: confirmando) {
                    Task { await confirmar() }
                }
            }
            .padding(16)
        }
        .screenBackground()
        .navigationTitle(doctor.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .overlay(alignment: .bottom) {
            if let toast { ToastView(message: toast).padding(.bottom, 24) }
        }
        .task {
            if fechaSel.isEmpty { fechaSel = fechas.first ?? DateISO.hoy() }
            await cargarSlots()
        }
    }

    private var cabecera: some View {
        VStack(spacing: 8) {
            AvatarView(initials: doctor.initials, size: 80)
            Text(doctor.displayName)
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(Palette.textPrimary)
            Text(doctor.specialtyName)
                .font(.system(size: 14))
                .foregroundStyle(Palette.primary)
            HStack(spacing: 14) {
                Text("⭐ \(String(format: "%.1f", doctor.rating))")
                Text("\(doctor.age) años")
                Text("🏥 \(doctor.hospital)")
            }
            .font(Typography.metadata)
            .foregroundStyle(Palette.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .cardStyle()
    }

    private var bloqueBio: some View {
        Text(doctor.bio)
            .font(.system(size: 14))
            .foregroundStyle(Palette.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .cardStyle()
    }

    private var selectorFecha: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Selecciona una fecha")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(fechas, id: \.self) { fecha in
                        let sel = fecha == fechaSel
                        Button {
                            fechaSel = fecha
                            horaSel = nil
                            Task { await cargarSlots() }
                        } label: {
                            VStack(spacing: 4) {
                                Text(DateISO.weekdayShort(fecha))
                                    .font(.system(size: 12))
                                    .foregroundStyle(sel ? .white.opacity(0.8) : Palette.textSecondary)
                                Text(DateISO.dayNumber(fecha))
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(sel ? .white : Palette.textPrimary)
                            }
                            .frame(width: 60, height: 64)
                            .background(sel ? Palette.primary : Palette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(sel ? Color.clear : Palette.divider, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var selectorHorario: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Horarios disponibles")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8),
                                     count: sizeClass == .regular ? 5 : 3),
                      spacing: 8) {
                ForEach(slotsDelDia) { slot in
                    let sel = horaSel == slot.time
                    VStack(spacing: 2) {
                        Text(slot.time)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(colorSlot(slot, seleccionado: sel))
                        Text(slot.available ? "Disponible" : "No disponible")
                            .font(.system(size: 9))
                            .foregroundStyle(colorSlot(slot, seleccionado: sel).opacity(0.85))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(sel ? Palette.primary : (slot.available ? Palette.surface : Palette.divider))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(sel ? Palette.primary : (slot.available ? Palette.primary : Palette.divider),
                                    lineWidth: slot.available ? 1.3 : 1)
                    )
                    .contentShape(Rectangle())
                    .onTapGesture {
                        guard slot.available else { return }
                        horaSel = slot.time
                    }
                }
            }
        }
    }

    private func colorSlot(_ slot: TimeSlot, seleccionado: Bool) -> Color {
        if !slot.available { return Color(hex: "#8A97A0") }
        return seleccionado ? .white : Palette.primary
    }

    private var slotsDelDia: [TimeSlot] {
        let delDia = slots.filter { $0.date == fechaSel }
        if !delDia.isEmpty { return delDia }
        // Si el servicio no devolvió nada, se generan las 9 horas para no dejar
        // la pantalla vacía.
        return HorarioConsulta.horas.map {
            TimeSlot(id: "\(doctor.id)_\(fechaSel)_\($0)", doctorId: doctor.id,
                     date: fechaSel, time: $0, available: true)
        }
    }

    private func cargarSlots() async {
        slots = (try? await container.getSlots.call(doctorId: doctor.id)) ?? []
    }

    private func confirmar() async {
        guard let hora = horaSel else {
            toast = "Selecciona un horario"
            limpiarToast()
            return
        }
        guard let user = session.user else { return }
        confirmando = true
        defer { confirmando = false }
        do {
            _ = try await container.createAppointment.call(
                doctor: doctor,
                ownerId: user.id,
                patientName: user.fullName.hasContent ? user.fullName : "Paciente",
                patientAge: user.age,
                date: fechaSel,
                time: hora,
                reason: motivo
            )
            toast = "¡Cita agendada correctamente!"
            limpiarToast()
            dismiss()
        } catch let apiError as APIError {
            toast = apiError.mensaje
            limpiarToast()
        } catch {
            toast = "No se pudo conectar. Revisa tu conexión a internet"
            limpiarToast()
        }
    }

    private func limpiarToast() {
        let actual = toast
        Task {
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            if toast == actual { toast = nil }
        }
    }
}

// MARK: - §6.4 Mis Citas (SOLO las del paciente conectado)

struct AppointmentsView: View {

    @Environment(SessionModel.self) private var session
    @Environment(AppContainer.self) private var container

    @State private var estado: Resource<[Appointment]> = .loading
    @State private var aCancelar: Appointment?
    @State private var toast: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    encabezado
                    switch estado {
                    case .loading:
                        ProgressView().frame(maxWidth: .infinity).padding(.vertical, 50)
                    case .failure(let mensaje):
                        ErrorState(message: mensaje) { Task { await cargar() } }
                    case .success(let citas):
                        if citas.isEmpty {
                            EmptyState(icon: "📅",
                                       title: "No tienes citas agendadas todavía",
                                       hint: "Explora los doctores y agenda una cita")
                        } else {
                            ForEach(citas) { cita in
                                AppointmentCard(appointment: cita) { aCancelar = cita }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .screenBackground()
            .refreshable { await cargar() }
            .overlay(alignment: .bottom) {
                if let toast { ToastView(message: toast).padding(.bottom, 24) }
            }
            .task { await cargar() }
            .alert("Cancelar cita",
                   isPresented: Binding(get: { aCancelar != nil },
                                        set: { if !$0 { aCancelar = nil } })) {
                Button("Cerrar", role: .cancel) { aCancelar = nil }
                Button("Confirmar", role: .destructive) {
                    if let cita = aCancelar { Task { await cancelar(cita) } }
                }
            } message: {
                Text("¿Estás seguro de que deseas cancelar esta cita?")
            }
        }
    }

    private var encabezado: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Mis Citas Médicas")
                .font(Typography.screenTitle)
                .foregroundStyle(Palette.textPrimary)
            Text("Consulta y gestiona tus citas")
                .font(Typography.subtitle)
                .foregroundStyle(Palette.textSecondary)
            // Deja explícito a quién pertenece la lista (§6.4).
            Text("Solo se muestran tus citas")
                .font(.system(size: 11))
                .foregroundStyle(Palette.primary)
        }
        .padding(.top, 8)
    }

    private func cargar() async {
        guard let uid = session.user?.id, !uid.isEmpty else {
            // Sin sesión no se muestra nada: nunca «todas las citas».
            estado = .success([])
            return
        }
        estado = .loading
        do {
            estado = .success(try await container.myAppointments.call(ownerId: uid))
        } catch let apiError as APIError {
            estado = .failure(apiError.mensaje)
        } catch {
            estado = .failure("No se pudo conectar. Revisa tu conexión a internet")
        }
    }

    private func cancelar(_ cita: Appointment) async {
        aCancelar = nil
        do {
            try await container.cancelAppointment.call(cita)
            toast = "Cita cancelada"
            await cargar()
        } catch let apiError as APIError {
            toast = apiError.mensaje
        } catch {
            toast = "No se pudo conectar. Revisa tu conexión a internet"
        }
        let actual = toast
        Task {
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            if toast == actual { toast = nil }
        }
    }
}

struct AppointmentCard: View {
    let appointment: Appointment
    let onCancelar: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                Text("Dr. \(appointment.doctorName)")
                    .font(Typography.cardTitle)
                    .foregroundStyle(Palette.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: 8)
                StatusChip(status: appointment.status,
                           isFuture: appointment.esFutura())
            }
            Text(appointment.specialtyName)
                .font(Typography.subtitle)
                .foregroundStyle(Palette.primary)
            Text("📅 \(DateISO.display(appointment.date))   🕒 \(appointment.time)")
                .font(.system(size: 13))
                .foregroundStyle(Palette.textSecondary)
            Text("🎂 Paciente: \(appointment.patientName) · \(appointment.patientAge) años")
                .font(.system(size: 13))
                .foregroundStyle(Palette.textSecondary)
            if appointment.reason.hasContent {
                Text("Motivo: \(appointment.reason)")
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.textSecondary)
            }
            // §6.4 — solo en confirmadas o pendientes.
            if appointment.sePuedeCancelar {
                SecondaryButton(title: "Cancelar cita", tint: Palette.error, action: onCancelar)
                    .frame(height: 42)
                    .padding(.top, 8)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

// MARK: - §6.5 Mi Agenda (médico)

struct AgendaView: View {

    @Environment(SessionModel.self) private var session
    @Environment(AppContainer.self) private var container

    @State private var dia: String
    @State private var estado: Resource<AgendaSnapshot> = .loading
    @State private var toast: String?

    /// Permite abrir la agenda en otra fecha (pruebas de UI y depuración).
    init(diaInicial: String? = nil) {
        _dia = State(initialValue: diaInicial ?? DateISO.hoy())
    }

    private var hoy: String { DateISO.hoy() }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    encabezado
                    cabeceraDia
                    contenido
                }
                .padding(16)
            }
            .screenBackground()
            .refreshable { await cargar() }
            .overlay(alignment: .bottom) {
                if let toast { ToastView(message: toast).padding(.bottom, 24) }
            }
            .task { await cargar() }
        }
    }

    private var encabezado: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Mi Agenda")
                .font(Typography.screenTitle)
                .foregroundStyle(Palette.textPrimary)
            Text(subtitulo)
                .font(Typography.subtitle)
                .foregroundStyle(Palette.textSecondary)
        }
        .padding(.top, 8)
    }

    private var subtitulo: String {
        if case .success(let snap) = estado, snap.desdeRespaldoLocal {
            return "Sin conexión: mostrando las citas guardadas en este teléfono"
        }
        return "Citas de hoy, en tiempo real desde Firestore"
    }

    private var cabeceraDia: some View {
        VStack(spacing: 6) {
            HStack {
                Button { cambiarDia(-1) } label: {
                    Image(systemName: "chevron.left").font(.system(size: 17, weight: .semibold))
                }
                .accessibilityIdentifier("dia_anterior")
                .accessibilityLabel("Día anterior")
                .foregroundStyle(Palette.primary)
                Spacer()
                Text(DateISO.displayConHoy(dia, hoy: hoy))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Palette.textPrimary)
                Spacer()
                Button { cambiarDia(1) } label: {
                    Image(systemName: "chevron.right").font(.system(size: 17, weight: .semibold))
                }
                .accessibilityIdentifier("dia_siguiente")
                .accessibilityLabel("Día siguiente")
                .foregroundStyle(Palette.primary)
            }
            if dia != hoy {
                Button("Volver a hoy") { dia = hoy; Task { await cargar() } }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Palette.primary)
            }
        }
        .padding(14)
        .cardStyle()
    }

    @ViewBuilder
    private var contenido: some View {
        switch estado {
        case .loading:
            ProgressView().frame(maxWidth: .infinity).padding(.vertical, 50)
        case .failure(let mensaje):
            ErrorState(message: mensaje) { Task { await cargar() } }
        case .success(let snap):
            let vacio = AgendaDia.estadoVacio(snap)
            if vacio != .nada {
                EmptyState(icon: "📅", title: vacio.titulo, hint: vacio.detalle)
                if case .errorDeLectura = vacio {
                    SecondaryButton(title: "Reintentar") { Task { await cargar() } }
                }
            } else {
                resumen(snap)
                if !snap.pendientes.isEmpty {
                    seccion("Pendientes de atender", snap.pendientes)
                }
                if !snap.atendidas.isEmpty {
                    seccion("Ya atendidas", snap.atendidas)
                }
                // El médico también necesita ver las que se cayeron del día,
                // sin botones: una cita cancelada ya no se puede cerrar (§11.4).
                if !snap.canceladas.isEmpty {
                    seccionCanceladas(snap.canceladas)
                }
                if snap.pendientes.isEmpty && !snap.atendidas.isEmpty {
                    EmptyState(icon: "✅",
                               title: "No queda nada pendiente hoy",
                               hint: "Todas las citas de este día están atendidas")
                }
            }
        }
    }

    private func resumen(_ snap: AgendaSnapshot) -> some View {
        HStack(spacing: 8) {
            Text("\(snap.activas)")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Palette.primary)
            Text("\(snap.activas == 1 ? "cita activa" : "citas activas") de \(snap.total) en total")
                .font(Typography.subtitle)
                .foregroundStyle(Palette.textSecondary)
            Spacer()
        }
        .padding(14)
        .cardStyle()
    }

    private func seccion(_ titulo: String, _ citas: [Appointment]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: titulo)
            ForEach(citas) { cita in
                AgendaCard(appointment: cita) { nuevo in
                    Task { await cerrar(cita, nuevo) }
                }
            }
        }
    }

    /// Canceladas del día: se muestran en modo lectura, sin acciones.
    private func seccionCanceladas(_ citas: [Appointment]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Canceladas (\(citas.count))")
            ForEach(citas) { cita in
                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 0) {
                        Text(cita.time)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Palette.textSecondary)
                        Text("hs").font(.system(size: 10))
                            .foregroundStyle(Palette.textSecondary)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(cita.patientName) · \(cita.patientAge) años")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.textPrimary)
                        Text(cita.specialtyName)
                            .font(Typography.subtitle)
                            .foregroundStyle(Palette.textSecondary)
                    }
                    Spacer(minLength: 6)
                    StatusChip(status: cita.status, isFuture: cita.esFutura())
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()
            }
        }
    }

    private func cambiarDia(_ delta: Int) {
        dia = DateISO.adding(days: delta, to: dia)
        Task { await cargar() }
    }

    private func cargar() async {
        guard let doctorId = session.user?.doctorId, doctorId.hasContent else {
            estado = .failure("Tu cuenta no está vinculada a ninguna ficha de médico")
            return
        }
        estado = .loading
        do {
            estado = .success(try await container.loadAgenda.call(doctorId: doctorId, dia: dia))
        } catch let apiError as APIError {
            estado = .failure(apiError.mensaje)
        } catch {
            estado = .failure("No se pudo conectar. Revisa tu conexión a internet")
        }
    }

    private func cerrar(_ cita: Appointment, _ nuevo: AppointmentStatus) async {
        do {
            try await container.updateStatus.call(appointment: cita, status: nuevo)
            toast = nuevo == .attended ? "Cita marcada como atendida" : "Registrado: no acudió"
            await cargar()
        } catch let apiError as APIError {
            toast = apiError.mensaje
        } catch {
            toast = "No se pudo conectar. Revisa tu conexión a internet"
        }
        let actual = toast
        Task {
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            if toast == actual { toast = nil }
        }
    }
}

struct AgendaCard: View {
    let appointment: Appointment
    let onAccion: (AppointmentStatus) -> Void

    private var futura: Bool { appointment.esFutura() }

    /// §11.4 — la misma guarda que el caso de uso, aplicada también en la vista.
    private var puedeCerrar: Bool {
        appointment.status.sePuedeAtenderElDia(fechaCita: appointment.date, hoy: DateISO.hoy())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 0) {
                    Text(appointment.time)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Palette.primary)
                    Text("hs").font(.system(size: 10)).foregroundStyle(Palette.textSecondary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(appointment.patientName) · \(appointment.patientAge) años")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Palette.textPrimary)
                    Text(appointment.specialtyName)
                        .font(Typography.subtitle)
                        .foregroundStyle(Palette.primary)
                    if appointment.reason.hasContent {
                        Text("Motivo: \(appointment.reason)")
                            .font(Typography.metadata)
                            .foregroundStyle(Palette.textSecondary)
                    }
                }
                Spacer(minLength: 6)
                StatusChip(status: appointment.status, isFuture: futura)
            }

            // Si es de un día futuro, estos botones NO existen.
            if puedeCerrar {
                HStack(spacing: 8) {
                    CompactButton(title: "El paciente no acudió",
                                  tint: Palette.statusNoShow) {
                        onAccion(.noShow)
                    }
                    .accessibilityIdentifier("agenda_no_acudio")
                    CompactButton(title: "Marcar como atendida",
                                  tint: Palette.primary, filled: true) {
                        onAccion(.attended)
                    }
                    .accessibilityIdentifier("agenda_atendida")
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

// MARK: - §6.6 Admin: alta de médicos

struct AdminDoctorsView: View {

    @Environment(AppContainer.self) private var container

    @State private var nombre = ""
    @State private var correo = ""
    @State private var especialidad = ""
    @State private var hospital = ""
    @State private var edad = ""
    @State private var experiencia = ""
    @State private var tarifa = ""
    @State private var bio = ""
    @State private var especialidades: [Specialty] = MockData.especialidades
    @State private var registrados: [Doctor] = []
    @State private var guardando = false
    @State private var error: String?
    @State private var toast: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    encabezado
                    if !container.usaFirebase { avisoModoDemo }
                    formulario
                    listaRegistrados
                }
                .padding(16)
            }
            .screenBackground()
            .overlay(alignment: .bottom) {
                if let toast { ToastView(message: toast).padding(.bottom, 24) }
            }
            .task { await cargar() }
        }
    }

    private var encabezado: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Alta de médicos")
                .font(Typography.screenTitle)
                .foregroundStyle(Palette.textPrimary)
            Text("Registra un médico con su correo y entrará en la app con su propia cuenta")
                .font(Typography.subtitle)
                .foregroundStyle(Palette.textSecondary)
        }
        .padding(.top, 8)
    }

    private var avisoModoDemo: some View {
        Text("El alta de médicos necesita Firebase configurado y conexión. En modo sin conexión la lista de médicos viene de los datos de prueba y no se puede ampliar.")
            .font(.system(size: 12))
            .foregroundStyle(Palette.statusPending)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.statusPending.opacity(0.10))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var formulario: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Nuevo médico")
                .font(Typography.cardTitle)
                .foregroundStyle(Palette.textPrimary)
            AppTextField(label: "Nombre y apellidos", text: $nombre, capitalize: .words)
            AppTextField(label: "Correo del médico", text: $correo,
                         keyboard: .emailAddress, contentType: .emailAddress)
            especialidadPicker
            AppTextField(label: "Hospital o clínica", text: $hospital, capitalize: .words)
            AppTextField(label: "Edad", text: $edad, keyboard: .numberPad)
            AppTextField(label: "Años de experiencia", text: $experiencia, keyboard: .numberPad)
            AppTextField(label: "Tarifa de consulta", text: $tarifa, keyboard: .decimalPad)
            AppTextField(label: "Reseña profesional (opcional)", text: $bio, capitalize: .sentences)
            if let error {
                Text(error).font(.system(size: 13)).foregroundStyle(Palette.error)
            }
            PrimaryButton(title: "Registrar médico", isLoading: guardando) {
                Task { await registrar() }
            }
        }
        .padding(16)
        .cardStyle()
    }

    private var especialidadPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Especialidad")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            // Autocompletado sobre la lista de especialidades.
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(especialidades) { esp in
                        let sel = especialidad == esp.name
                        Button { especialidad = esp.name } label: {
                            Text("\(esp.iconEmoji) \(esp.name)")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(sel ? .white : Palette.textPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(sel ? Palette.primary : Palette.surface)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(sel ? Color.clear : Palette.divider, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var listaRegistrados: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Médicos registrados")
            if registrados.isEmpty {
                EmptyState(icon: "🩺", title: "Todavía no hay médicos registrados")
            } else {
                ForEach(registrados) { doctor in
                    AdminDoctorRow(doctor: doctor)
                }
            }
        }
    }

    private func cargar() async {
        registrados = (try? await container.getDoctors.call()) ?? []
        especialidades = (try? await container.getSpecialties.call()) ?? MockData.especialidades
    }

    private func registrar() async {
        error = nil
        guard nombre.trimmed.count >= 3 else {
            error = "Ingresa el nombre completo del médico"
            return
        }
        guard AuthValidator.isValidEmail(correo) else {
            error = "El correo no tiene un formato válido"
            return
        }
        guard especialidad.hasContent else {
            error = "Selecciona una especialidad"
            return
        }
        guard let tarifaValor = Double(tarifa.replacingOccurrences(of: ",", with: ".")
            .trimmed) ?? Double("0") else {
            error = "La tarifa debe ser un número"
            return
        }

        guardando = true
        defer { guardando = false }

        let draft = DoctorDraft(fullName: nombre,
                                email: correo,
                                specialtyName: especialidad,
                                hospital: hospital,
                                age: Int(edad) ?? 0,
                                yearsExperience: Int(experiencia) ?? 0,
                                consultationFee: tarifaValor,
                                bio: bio)
        do {
            let creado = try await container.registerDoctor.call(draft)
            registrados.insert(creado, at: 0)
            toast = "Médico registrado. Ya puede entrar con \(correo.trimmed)"
            nombre = ""; correo = ""; especialidad = ""; hospital = ""
            edad = ""; experiencia = ""; tarifa = ""; bio = ""
        } catch let apiError as APIError {
            error = apiError.mensaje
        } catch let desconocido {
            error = (desconocido as? APIError)?.mensaje
                ?? "No se pudo conectar. Revisa tu conexión a internet"
        }
        let actual = toast
        Task {
            try? await Task.sleep(nanoseconds: 3_200_000_000)
            if toast == actual { toast = nil }
        }
    }
}

struct AdminDoctorRow: View {
    let doctor: Doctor

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(initials: doctor.initials, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(doctor.fullName)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Palette.textPrimary)
                Text(doctor.specialtyName)
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.primary)
                Text(doctor.email)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            Text(doctor.isLinked ? "Cuenta vinculada" : "Esperando que entre con su correo")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(doctor.isLinked ? Palette.statusConfirmed : Palette.statusPending)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background((doctor.isLinked ? Palette.statusConfirmed : Palette.statusPending)
                    .opacity(0.14))
                .clipShape(Capsule())
                .multilineTextAlignment(.center)
        }
        .padding(14)
        .cardStyle()
    }
}

// MARK: - §6.7 Perfil (los tres roles)

struct ProfileView: View {

    @Environment(SessionModel.self) private var session
    @Environment(AppContainer.self) private var container

    @State private var resumen: ContadorDeCitas.Resumen = .cero
    @State private var expediente: Patient?
    @State private var cargandoPaciente = false
    @State private var fichaDoctor: Doctor?
    @State private var mostrandoFicha = false
    @State private var toast: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    cabecera
                    tarjetasContables
                    switch session.role {
                    case .patient: tarjetaPaciente
                    case .doctor: tarjetaMedico
                    case .admin: tarjetaAdmin
                    }
                    botonSalir
                }
                .padding(16)
            }
            .screenBackground()
            .overlay(alignment: .bottom) {
                if let toast { ToastView(message: toast).padding(.bottom, 24) }
            }
            .task { await cargar() }
            .refreshable { await cargar() }
            .sheet(isPresented: $mostrandoFicha) {
                DoctorFichaSheet(doctor: fichaDoctor) { nuevo in
                    fichaDoctor = nuevo
                    toast = "Ficha actualizada"
                }
            }
        }
    }

    private var cabecera: some View {
        VStack(spacing: 8) {
            AvatarView(initials: session.user?.initials ?? "?", size: 64)
            Text(session.user?.fullName.hasContent == true ? session.user!.fullName : "Sin nombre")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Palette.textPrimary)
            Text(session.user?.email ?? "")
                .font(.system(size: 13))
                .foregroundStyle(Palette.textSecondary)
            Text((session.user?.age ?? 0) > 0 ? "\(session.user!.age) años" : "Edad no registrada")
                .font(.system(size: 12))
                .foregroundStyle(Palette.textSecondary)
            Text(container.modoLabel)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Palette.primary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Palette.primary.opacity(0.12))
                .clipShape(Capsule())
            Text("Sesión iniciada como \(session.role.label)")
                .font(.system(size: 12))
                .foregroundStyle(Palette.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .cardStyle()
    }

    /// §11.6 — «Citas próximas» = pendientes futuras; «Citas totales» = pendientes de hoy.
    private var tarjetasContables: some View {
        HStack(spacing: 12) {
            contador("Citas próximas", resumen.proximas, Palette.primary, "pendientes futuras")
            contador("Citas totales", resumen.deHoy, Palette.secondary, "pendientes de hoy")
        }
    }

    private func contador(_ titulo: String, _ valor: Int, _ color: Color, _ pista: String) -> some View {
        VStack(spacing: 2) {
            Text("\(valor)")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(color)
            Text(titulo)
                .font(.system(size: 12))
                .foregroundStyle(Palette.textSecondary)
            Text(pista)
                .font(.system(size: 10))
                .foregroundStyle(Palette.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(14)
        .cardStyle()
    }

    private var tarjetaPaciente: some View {
        VStack(alignment: .leading, spacing: 4) {
            SectionHeader(title: "Expediente del paciente")
            if cargandoPaciente {
                Text("Cargando información del paciente…")
                    .font(Typography.body)
                    .foregroundStyle(Palette.textSecondary)
                    .padding(.vertical, 8)
            } else if let expediente {
                FieldRow(label: "🎂 Edad", value: expediente.age > 0 ? "\(expediente.age) años" : "")
                FieldRow(label: "📱 Teléfono", value: expediente.phone)
                FieldRow(label: "🩸 Grupo sanguíneo", value: expediente.bloodType)
                FieldRow(label: "🏥 Aseguradora", value: expediente.insurance)
                FieldRow(label: "⚠️ Alergias", value: expediente.allergies)
            } else {
                Text("No hay datos del expediente todavía")
                    .font(Typography.body)
                    .foregroundStyle(Palette.textSecondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var tarjetaMedico: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHeader(title: "Ficha profesional")
            if let ficha = fichaDoctor {
                FieldRow(label: "🩺 Especialidad", value: ficha.specialtyName)
                FieldRow(label: "🏥 Hospital", value: ficha.hospital)
                FieldRow(label: "📱 Teléfono", value: ficha.phone)
                SecondaryButton(title: ficha.necesitaCompletarDatos
                                ? "Completar mi ficha"
                                : "Editar mis datos profesionales") {
                    mostrandoFicha = true
                }
                .frame(height: 46)
                .padding(.top, 6)
            } else {
                Text("Tu cuenta no está vinculada a ninguna ficha de médico")
                    .font(Typography.body)
                    .foregroundStyle(Palette.textSecondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var tarjetaAdmin: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHeader(title: "Panel de administración")
            Text("Da de alta médicos con su correo. El médico entra con ese mismo correo y su agenda se vincula automáticamente.")
                .font(Typography.body)
                .foregroundStyle(Palette.textSecondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var botonSalir: some View {
        SecondaryButton(title: "Cerrar sesión", tint: Palette.error) {
            session.salir()
        }
        .padding(.top, 8)
    }

    private func cargar() async {
        guard let user = session.user else { return }

        // §11.6 — también para médicos: se cuentan sobre SU agenda.
        resumen = (try? await container.profileCounters.call(user: user)) ?? .cero

        if user.role == .patient {
            cargandoPaciente = true
            expediente = try? await container.loadPatientRecord.call(uid: user.id)
            cargandoPaciente = false
        } else if user.role == .doctor {
            let todos = (try? await container.getDoctors.call()) ?? []
            let equivalencias = (try? await container.getDoctors.call(specialtyId: nil)) ?? []
            fichaDoctor = todos.first { $0.id == user.doctorId }
                ?? equivalencias.first { $0.matchesAccount(uid: user.id, email: user.email) }
        }
    }
}

// MARK: - §6.7 Hoja «Completar ficha profesional»

struct DoctorFichaSheet: View {

    let doctor: Doctor?
    let onGuardado: (Doctor) -> Void

    @Environment(AppContainer.self) private var container
    @Environment(\.dismiss) private var dismiss

    @State private var telefono = ""
    @State private var hospital = ""
    @State private var bio = ""
    @State private var tarifa = ""
    @State private var guardando = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Estos datos los rellenas tú: el administrador sólo dio de alta tu nombre, correo y especialidad. Los pacientes los verán en tu perfil.")
                        .font(.system(size: 13))
                        .foregroundStyle(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    AppTextField(label: "Teléfono del consultorio", text: $telefono,
                                 keyboard: .phonePad)
                    AppTextField(label: "Hospital o clínica", text: $hospital, capitalize: .words)
                    AppTextField(label: "Reseña profesional (opcional)", text: $bio,
                                 capitalize: .sentences)
                    AppTextField(label: "Tarifa de consulta (opcional)", text: $tarifa,
                                 keyboard: .decimalPad)

                    if let error {
                        Text(error).font(.system(size: 13)).foregroundStyle(Palette.error)
                    }

                    PrimaryButton(title: "Guardar mi ficha", isLoading: guardando) {
                        Task { await guardar() }
                    }
                }
                .padding(16)
            }
            .screenBackground()
            .navigationTitle("Completar ficha profesional")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
        .onAppear {
            telefono = doctor?.phone ?? ""
            hospital = doctor?.hospital ?? ""
            bio = doctor?.bio ?? ""
            tarifa = doctor.map { $0.consultationFee > 0 ? String(Int($0.consultationFee)) : "" } ?? ""
        }
    }

    private func guardar() async {
        error = nil
        guard AuthValidator.isValidPhone(telefono) else {
            error = "Escribe un teléfono de contacto válido"
            return
        }
        guard let doctor else {
            error = "Tu cuenta no está vinculada a ninguna ficha de médico"
            return
        }
        guardando = true
        defer { guardando = false }
        do {
            let valorTarifa = Double(tarifa.replacingOccurrences(of: ",", with: ".")
                .trimmed) ?? 0
            try await container.doctors.updateDoctorProfile(
                doctorId: doctor.id,
                phone: telefono,
                hospital: hospital,
                bio: bio,
                fee: valorTarifa
            )
            var actualizado = doctor
            actualizado.phone = telefono.trimmed
            if hospital.hasContent { actualizado.hospital = hospital.trimmed }
            if bio.hasContent { actualizado.bio = bio.trimmed }
            if valorTarifa > 0 { actualizado.consultationFee = valorTarifa }
            onGuardado(actualizado)
            dismiss()
        } catch let apiError as APIError {
            // Mensaje literal de §6.7 para el fallo de permisos.
            if apiError.mensaje.contains("Reglas") {
                error = "No se pudo guardar: esta cuenta no tiene permiso sobre esa ficha. Pide al administrador que la dé de alta con tu mismo correo."
            } else {
                error = apiError.mensaje
            }
        } catch let desconocido {
            if let apiError = desconocido as? APIError {
                error = apiError.mensaje
            } else {
                error = "No se pudo guardar: esta cuenta no tiene permiso sobre esa ficha. Pide al administrador que la dé de alta con tu mismo correo."
            }
        }
    }
}
