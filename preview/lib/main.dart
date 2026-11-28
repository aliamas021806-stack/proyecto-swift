// preview/lib/main.dart
// PREVIEW INTERACTIVA EN FLUTTER WEB — espejo fiel del proyecto iOS Swift.
// Sirve para probar en la laptop (sin Mac) las pantallas y las 7 reglas críticas.
// La app real es la de CitasMedicas/ (SwiftUI + SwiftData + REST puro).

import 'package:flutter/material.dart';
import 'core.dart';

void main() => runApp(const PreviewApp());

class PreviewApp extends StatelessWidget {
  const PreviewApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Citas Médicas · Preview',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: P.background,
        colorScheme: ColorScheme.fromSeed(seedColor: P.primary),
        fontFamily: 'Roboto',
      ),
      home: const RootPage(),
    );
  }
}

// ─────────────────────────── Estado global de la demo ───────────────────────────
class Demo extends ChangeNotifier {
  Demo._();
  static final Demo i = Demo._();

  Role role = Role.patient;
  /// uid del paciente conectado: «Mis Citas» filtra por él.
  String uid = 'uid_laura';
  String nombre = 'Laura';
  String email = 'paciente.demo01@example.com';
  int edad = 34;
  final List<Appointment> citas = [];
  final List<Doctor> doctores = doctoresDemo();
  final Set<String> pendientesSync = {};
  String toast = '';

  /// Datos de ejemplo reales del backend (§15).
  void seed() {
    final hoy = DateISO.hoy();
    final ayer = DateISO.addDays(hoy, -1);
    final manana = DateISO.addDays(hoy, 1);
    citas
      ..clear()
      ..addAll([
        // ── Paciente conectado: Laura Jiménez (uid_laura) ──
        // AYER cancelada → la agenda del médico NO debe pintarla como tarjeta
        Appointment(id: 'c1', ownerId: 'uid_sofia', doctorId: 'doc_02', doctorName: 'María González', specialtyName: 'Pediatría', patientName: 'Sofia Campos', patientAge: 34, date: ayer, time: '16:00', status: Status.cancelled, reason: 'Revisión'),
        // MAÑANA confirmada → chip «Programada» y sin botones
        Appointment(id: 'c2', ownerId: 'uid_sofia', doctorId: 'doc_02', doctorName: 'María González', specialtyName: 'Pediatría', patientName: 'Sofia Campos', patientAge: 34, date: manana, time: '16:00', status: Status.confirmed, reason: 'Control'),
        // Hoy: una pendiente (mía) y una atendida (de otro paciente)
        Appointment(id: 'c3', ownerId: 'uid_laura', doctorId: 'doc_02', doctorName: 'María González', specialtyName: 'Pediatría', patientName: 'Laura Jiménez', patientAge: 34, date: hoy, time: '09:00', status: Status.confirmed, reason: 'Dolor de cabeza'),
        Appointment(id: 'c4', ownerId: 'uid_andres', doctorId: 'doc_02', doctorName: 'María González', specialtyName: 'Pediatría', patientName: 'Andrés Molina', patientAge: 47, date: hoy, time: '10:00', status: Status.attended),
        // Otra mía, con un segundo médico
        Appointment(id: 'c5', ownerId: 'uid_laura', doctorId: 'doc_01', doctorName: 'Carlos Ramírez', specialtyName: 'Cardiología', patientName: 'Laura Jiménez', patientAge: 34, date: hoy, time: '12:00', status: Status.noShow),
        // Cita de OTRO paciente (Carmen) → no debe aparecer en «Mis Citas» de Laura
        Appointment(id: 'c6', ownerId: 'uid_carmen', doctorId: 'doc_01', doctorName: 'Carlos Ramírez', specialtyName: 'Cardiología', patientName: 'Carmen Delgado', patientAge: 29, date: manana, time: '10:00', status: Status.confirmed, reason: 'Chequeo'),
      ]);
  }

  Resumen get resumen => contarCitas(
        role == Role.doctor ? citas.where((c) => c.doctorId == 'doc_02').toList() : citas,
      );

  /// §6.4 — SOLO las citas del paciente conectado (`ownerId == uid`),
  /// orden fecha y hora descendente. Nunca «todas».
  List<Appointment> get misCitas {
    final mias = role == Role.doctor
        ? citas.where((c) => c.doctorId == 'doc_02').toList()
        : citas.where((c) => c.ownerId == uid).toList();
    return mias..sort((a, b) => Appointment.comparar(b, a));
  }

  /// Cifras del Perfil contadas sobre lo que corresponde a cada rol.
  Resumen get resumenPerfil {
    if (role == Role.doctor) {
      return contarCitas(citas.where((c) => c.doctorId == 'doc_02').toList());
    }
    return contarCitas(citas.where((c) => c.ownerId == uid).toList());
  }

  void avisar(String m) {
    toast = m;
    notifyListeners();
    Future.delayed(const Duration(seconds: 3), () {
      if (toast == m) {
        toast = '';
        notifyListeners();
      }
    });
  }

  void cancelar(String id) {
    final i = citas.indexWhere((c) => c.id == id);
    if (i < 0) return;
    citas[i] = citas[i].copyWith(status: Status.cancelled);
    pendientesSync.add(id);
    avisar('Cita cancelada');
  }

  void cerrar(String id, Status nuevo) {
    final i = citas.indexWhere((c) => c.id == id);
    if (i < 0) return;
    // §11.4 — guarda real, no solo visual.
    if (!nuevo.sePuedeAtenderElDia(citas[i].date, DateISO.hoy())) {
      avisar('No puedes cerrar una cita de un día futuro');
      return;
    }
    citas[i] = citas[i].copyWith(status: nuevo);
    avisar(nuevo == Status.attended ? 'Cita marcada como atendida' : 'Registrado: no acudió');
  }

  void agendar(Doctor d, String fecha, String hora, String motivo) {
    citas.add(Appointment(
      id: 'c${DateTime.now().microsecondsSinceEpoch}',
      ownerId: uid,
      doctorId: d.id,
      doctorName: d.fullName,
      specialtyName: d.specialtyName,
      patientName: '${nombre.trim().isEmpty ? "Paciente" : nombre} Demo',
      patientAge: edad,
      date: fecha,
      time: hora,
      status: Status.confirmed,
      reason: motivo,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));
    avisar('¡Cita agendada correctamente!');
  }

  void entrarComo(Role r) {
    role = r;
    if (r == Role.doctor) {
      nombre = 'María';
      email = 'medico.demo02@example.com';
      uid = 'uid_maria_medico';
    } else if (r == Role.admin) {
      nombre = 'Admin';
      email = 'admin.demo01@example.com';
      uid = 'uid_admin';
    } else {
      nombre = 'Laura';
      email = 'paciente.demo01@example.com';
      uid = 'uid_laura';
    }
    notifyListeners();
  }
}

// ─────────────────────────── Raíz: TabView por rol (§6.8) ───────────────────────────
class RootPage extends StatefulWidget {
  const RootPage({super.key});
  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  int tab = 0;
  bool login = true;

  @override
  void initState() {
    super.initState();
    Demo.i.seed();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Demo.i,
      builder: (context, _) {
        if (login) {
          return LoginView(
            onEntrar: (r) {
              Demo.i.entrarComo(r);
              setState(() {
                login = false;
                tab = 0;
              });
            },
          );
        }

        final role = Demo.i.role;
        // §6.8 — el menú se CONSTRUYE según el rol: no hay pestañas ocultas.
        final items = <({String label, IconData icon, Widget page})>[
          if (role == Role.patient)
            (label: 'Doctores', icon: Icons.search, page: const DoctorsView()),
          if (role == Role.patient)
            (label: 'Mis Citas', icon: Icons.calendar_today, page: const AppointmentsView()),
          if (role == Role.doctor)
            (label: 'Mi Agenda', icon: Icons.calendar_month, page: const AgendaView()),
          if (role == Role.admin)
            (label: 'Médicos', icon: Icons.person_add, page: const AdminView()),
          (label: 'Perfil', icon: Icons.person, page: const ProfileView()),
        ];
        if (tab >= items.length) tab = 0;

        return Scaffold(
          body: SafeArea(
            child: Stack(
              children: [
                items[tab].page,
                if (Demo.i.toast.isNotEmpty)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 90,
                    child: Center(child: _Toast(Demo.i.toast)),
                  ),
              ],
            ),
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: P.surface,
              border: Border(top: BorderSide(color: P.divider)),
            ),
            child: SafeArea(
              top: false,
              child: NavigationBar(
                backgroundColor: P.surface,
                indicatorColor: P.primary.withValues(alpha: 0.12),
                selectedIndex: tab,
                height: 64,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                onDestinationSelected: (i) => setState(() => tab = i),
                destinations: [
                  for (final it in items)
                    NavigationDestination(
                      icon: Icon(it.icon, color: P.textSecondary),
                      selectedIcon: Icon(it.icon, color: P.primary),
                      label: it.label,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void salir() => setState(() {
        login = true;
        tab = 0;
      });
}

class _Toast extends StatelessWidget {
  final String message;
  const _Toast(this.message);
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: P.textPrimary.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(message, style: const TextStyle(color: Colors.white, fontSize: 14)),
    );
  }
}

// ─────────────────────────── Componentes comunes ───────────────────────────
class Avatar extends StatelessWidget {
  final String initials;
  final double size;
  const Avatar(this.initials, {super.key, this.size = 56});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [P.primary, P.primaryLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Text(
        initials.isEmpty ? '?' : initials,
        style: TextStyle(color: Colors.white, fontSize: size * 0.32, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final Status status;
  final bool isFuture;
  const StatusChip(this.status, {super.key, this.isFuture = false});
  @override
  Widget build(BuildContext context) {
    final c = status.color(isFuture: isFuture);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(99)),
      child: Text(status.label(isFuture: isFuture),
          style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w500)),
    );
  }
}

Card _card({required Widget child, EdgeInsets? pad}) => Card(
      elevation: 0,
      color: P.surface,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 4, offset: const Offset(0, 2))],
        ),
        padding: pad ?? const EdgeInsets.all(16),
        child: child,
      ),
    );

Widget _boton(String t, VoidCallback f, {bool primary = true, bool enabled = true}) => SizedBox(
      height: 52,
      width: double.infinity,
      child: FilledButton(
        onPressed: enabled ? f : null,
        style: FilledButton.styleFrom(
          backgroundColor: primary ? P.primary : P.surface,
          foregroundColor: primary ? Colors.white : P.primary,
          disabledBackgroundColor: P.primary.withValues(alpha: 0.4),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: primary ? BorderSide.none : const BorderSide(color: P.primary, width: 1.4),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        child: Text(t),
      ),
    );

Widget _campo(String label, TextEditingController c,
        {bool obscure = false, TextInputType? kb}) =>
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 13, color: P.textSecondary, fontWeight: FontWeight.w500)),
      const SizedBox(height: 6),
      TextField(
        controller: c,
        obscureText: obscure,
        keyboardType: kb,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: P.surface,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: P.divider)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: P.primary)),
        ),
      ),
      const SizedBox(height: 12),
    ]);

// ─────────────────────────── §6.1 Login ───────────────────────────
class LoginView extends StatefulWidget {
  final void Function(Role) onEntrar;
  const LoginView({super.key, required this.onEntrar});
  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final email = TextEditingController(text: 'paciente.demo01@example.com');
  final pass = TextEditingController(text: 'PacienteDemo#2026!');
  String? error;
  bool cargando = false;

  void _entrar() {
    setState(() {
      error = null;
      cargando = true;
    });
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      final e = email.text.trim().toLowerCase();
      if (!e.contains('@') || !e.split('@').last.contains('.')) {
        setState(() {
          error = 'El correo no tiene un formato válido';
          cargando = false;
        });
        return;
      }
      if (pass.text.length < 4) {
        setState(() {
          error = 'La contraseña debe tener al menos 4 caracteres';
          cargando = false;
        });
        return;
      }
      Role r = Role.patient;
      if (e.contains('admin')) r = Role.admin;
      if (e.contains('medico')) r = Role.doctor;
      setState(() => cargando = false);
      widget.onEntrar(r);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: P.primary),
                  child: const Icon(Icons.add, color: Colors.white, size: 36),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Bienvenido',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: P.textPrimary)),
              const SizedBox(height: 6),
              const Text('Inicia sesión para agendar tus citas médicas',
                  textAlign: TextAlign.center, style: TextStyle(color: P.textSecondary)),
              const SizedBox(height: 28),
              _campo('Correo electrónico', email, kb: TextInputType.emailAddress),
              _campo('Contraseña', pass, obscure: true),
              if (error != null) ...[
                Text(error!, style: const TextStyle(color: P.error, fontSize: 13)),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 8),
              _boton(cargando ? 'Entrando…' : 'Iniciar sesión', _entrar, enabled: !cargando),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: P.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: P.divider)),
                child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Cuentas de prueba (§15) — escribe el correo:',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: P.textPrimary)),
                  SizedBox(height: 6),
                  Text('paciente.demo01@example.com  →  Paciente',
                      style: TextStyle(fontSize: 12, color: P.textSecondary)),
                  Text('medico.demo02@example.com  →  Médico',
                      style: TextStyle(fontSize: 12, color: P.textSecondary)),
                  Text('admin.demo01@example.com  →  Administrador',
                      style: TextStyle(fontSize: 12, color: P.textSecondary)),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────── §6.2 Doctores ───────────────────────────
class DoctorsView extends StatefulWidget {
  const DoctorsView({super.key});
  @override
  State<DoctorsView> createState() => _DoctorsViewState();
}

class _DoctorsViewState extends State<DoctorsView> {
  final buscador = TextEditingController();
  String? espSel;

  List<Doctor> get filtrados {
    final q = buscador.text.trim().toLowerCase();
    return Demo.i.doctores.where((d) {
      final okEsp = espSel == null || d.specialtyId == espSel;
      final okQ = q.isEmpty ||
          d.fullName.toLowerCase().contains(q) ||
          d.specialtyName.toLowerCase().contains(q);
      return okEsp && okQ;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Demo.i,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        children: [
          Text('Hola, ${Demo.i.nombre} 👋',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: P.textPrimary)),
          const SizedBox(height: 4),
          Text('${Demo.i.edad} años · Encuentra a tu especialista',
              style: const TextStyle(color: P.textSecondary)),
          const SizedBox(height: 16),
          TextField(
            controller: buscador,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Buscar doctor o especialidad…',
              prefixIcon: const Icon(Icons.search, color: P.textSecondary),
              filled: true,
              fillColor: P.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: P.divider)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: P.primary)),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Especialidades Médicas',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: P.textPrimary)),
          const SizedBox(height: 12),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: especialidades.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final s = especialidades[i];
                final sel = espSel == s.id;
                return GestureDetector(
                  onTap: () => setState(() => espSel = sel ? null : s.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: sel ? P.primary : P.surface,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: sel ? P.primary : P.divider),
                    ),
                    child: Text('${s.emoji} ${s.name}',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: sel ? Colors.white : P.textPrimary)),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          const Text('Doctores destacados',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: P.textPrimary)),
          const SizedBox(height: 12),
          if (filtrados.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Column(children: [
                Text('🔍', style: TextStyle(fontSize: 44)),
                SizedBox(height: 10),
                Text('No se encontraron doctores',
                    style: TextStyle(fontWeight: FontWeight.bold, color: P.textPrimary)),
              ]),
            )
          else
            for (final d in filtrados) ...[
              _DoctorCard(d, () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => DoctorDetailView(doctor: d)))),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _DoctorCard extends StatelessWidget {
  final Doctor d;
  final VoidCallback onTap;
  const _DoctorCard(this.d, this.onTap);
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: _card(
        child: Row(children: [
          Avatar(d.initials),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: P.textPrimary)),
              const SizedBox(height: 2),
              Text(d.specialtyName, style: const TextStyle(fontSize: 13, color: P.primary)),
              const SizedBox(height: 4),
              Text(d.metadataLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: P.textSecondary)),
            ]),
          ),
          const SizedBox(width: 8),
          Text(d.feeLabel,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: P.primary)),
        ]),
      ),
    );
  }
}

// ─────────────────────────── §6.3 Detalle + reserva ───────────────────────────
class DoctorDetailView extends StatefulWidget {
  final Doctor doctor;
  const DoctorDetailView({super.key, required this.doctor});
  @override
  State<DoctorDetailView> createState() => _DoctorDetailViewState();
}

class _DoctorDetailViewState extends State<DoctorDetailView> {
  late List<String> fechas = DateISO.selectableDates();
  late String fechaSel = fechas.first;
  String? horaSel;
  final motivo = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final slots = slotsDe(widget.doctor.id).where((s) => s.date == fechaSel).toList();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: P.background,
        surfaceTintColor: Colors.transparent,
        title: Text(widget.doctor.displayName,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: P.textPrimary)),
        iconTheme: const IconThemeData(color: P.textPrimary),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _card(
            child: Column(children: [
              Avatar(widget.doctor.initials, size: 80),
              const SizedBox(height: 12),
              Text(widget.doctor.displayName,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: P.textPrimary)),
              const SizedBox(height: 4),
              Text(widget.doctor.specialtyName, style: const TextStyle(fontSize: 14, color: P.primary)),
              const SizedBox(height: 8),
              Wrap(spacing: 14, alignment: WrapAlignment.center, children: [
                Text('⭐ ${widget.doctor.rating.toStringAsFixed(1)}',
                    style: const TextStyle(fontSize: 13, color: P.textSecondary)),
                Text('${widget.doctor.age} años',
                    style: const TextStyle(fontSize: 13, color: P.textSecondary)),
                Text('🏥 ${widget.doctor.hospital}',
                    style: const TextStyle(fontSize: 13, color: P.textSecondary)),
              ]),
            ]),
          ),
          const SizedBox(height: 12),
          _card(
            child: Text(widget.doctor.bio,
                style: const TextStyle(fontSize: 14, height: 1.45, color: P.textSecondary)),
          ),
          const SizedBox(height: 20),
          const Text('Selecciona una fecha',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: P.textPrimary)),
          const SizedBox(height: 10),
          SizedBox(
            height: 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: fechas.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final f = fechas[i];
                final sel = f == fechaSel;
                return GestureDetector(
                  onTap: () => setState(() {
                    fechaSel = f;
                    horaSel = null;
                  }),
                  child: Container(
                    width: 62,
                    decoration: BoxDecoration(
                      color: sel ? P.primary : P.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: sel ? P.primary : P.divider),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(DateISO.weekday(f),
                          style: TextStyle(fontSize: 12, color: sel ? Colors.white70 : P.textSecondary)),
                      const SizedBox(height: 4),
                      Text(DateISO.dayNum(f),
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: sel ? Colors.white : P.textPrimary)),
                    ]),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          const Text('Horarios disponibles',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: P.textPrimary)),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.1,
            children: [
              for (final s in slots)
                GestureDetector(
                  onTap: s.available ? () => setState(() => horaSel = s.time) : null,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: !s.available
                          ? const Color(0xFFEDF1F4)
                          : (horaSel == s.time ? P.primary : P.surface),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: horaSel == s.time ? P.primary : (s.available ? P.primary : P.divider),
                          width: s.available ? 1.3 : 1),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(s.time,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: !s.available
                                  ? const Color(0xFF8A97A0)
                                  : (horaSel == s.time ? Colors.white : P.primary))),
                      Text(s.available ? 'Disponible' : 'No disponible',
                          style: TextStyle(
                              fontSize: 9,
                              color: !s.available
                                  ? const Color(0xFF8A97A0)
                                  : (horaSel == s.time ? Colors.white70 : P.primary))),
                    ]),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          _campo('Motivo de la consulta (opcional)', motivo),
          const SizedBox(height: 8),
          _boton('Confirmar cita', () {
            if (horaSel == null) {
              Demo.i.avisar('Selecciona un horario');
              return;
            }
            Demo.i.agendar(widget.doctor, fechaSel, horaSel!, motivo.text);
            Navigator.of(context).pop();
          }),
        ],
      ),
    );
  }
}

// ─────────────────────────── §6.4 Mis Citas ───────────────────────────
class AppointmentsView extends StatelessWidget {
  const AppointmentsView({super.key});
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Demo.i,
      builder: (context, _) {
        final citas = Demo.i.misCitas;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          children: [
            const Text('Mis Citas Médicas',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: P.textPrimary)),
            const SizedBox(height: 4),
            const Text('Consulta y gestiona tus citas', style: TextStyle(color: P.textSecondary)),
            const SizedBox(height: 8),
            Text('Solo se muestran tus citas (paciente: ${Demo.i.nombre} Demo)',
                style: const TextStyle(fontSize: 11, color: P.primary)),
            const SizedBox(height: 14),
            if (citas.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Column(children: [
                  Text('📅', style: TextStyle(fontSize: 52)),
                  SizedBox(height: 12),
                  Text('No tienes citas agendadas todavía',
                      style: TextStyle(fontWeight: FontWeight.bold, color: P.textPrimary)),
                  SizedBox(height: 6),
                  Text('Explora los doctores y agenda una cita',
                      style: TextStyle(color: P.textSecondary)),
                ]),
              )
            else
              for (final c in citas) ...[
                _AppointmentCard(c),
                const SizedBox(height: 10),
              ],
          ],
        );
      },
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  final Appointment c;
  const _AppointmentCard(this.c);

  @override
  Widget build(BuildContext context) {
    final dr = Demo.i.doctores.firstWhere((d) => d.id == c.doctorId,
        orElse: () => Doctor(id: c.doctorId, fullName: c.doctorName, specialtyId: '', specialtyName: c.specialtyName, bio: '', rating: 0, years: 0, age: 0, fee: 0, hospital: '', email: ''));
    final futura = c.esFutura(DateISO.hoy());

    return _card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(dr.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: P.textPrimary)),
          ),
          StatusChip(c.status, isFuture: futura),
        ]),
        const SizedBox(height: 2),
        Text(c.specialtyName, style: const TextStyle(fontSize: 13, color: P.primary)),
        const SizedBox(height: 10),
        Text('📅 ${DateISO.display(c.date)}   🕒 ${c.time}',
            style: const TextStyle(fontSize: 13, color: P.textSecondary)),
        const SizedBox(height: 4),
        Text('🎂 Paciente: ${c.patientName} · ${c.patientAge} años',
            style: const TextStyle(fontSize: 13, color: P.textSecondary)),
        if (c.reason.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('Motivo: ${c.reason}', style: const TextStyle(fontSize: 13, color: P.textSecondary)),
        ],
        // §6.4 — solo en confirmadas o pendientes
        if (c.sePuedeCancelar) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 42,
            child: OutlinedButton(
              onPressed: () => _confirmar(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: P.error,
                side: const BorderSide(color: P.error),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              child: const Text('Cancelar cita'),
            ),
          ),
        ],
      ]),
    );
  }

  void _confirmar(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar cita'),
        content: const Text('¿Estás seguro de que deseas cancelar esta cita?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Demo.i.cancelar(c.id);
            },
            child: const Text('Confirmar', style: TextStyle(color: P.error)),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── §6.5 Mi Agenda (médico) ───────────────────────────
class AgendaView extends StatefulWidget {
  const AgendaView({super.key});
  @override
  State<AgendaView> createState() => _AgendaViewState();
}

class _AgendaViewState extends State<AgendaView> {
  String dia = DateISO.hoy();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Demo.i,
      builder: (context, _) {
        final todas = Demo.i.citas.where((c) => c.doctorId == 'doc_02').toList();
        final pend = AgendaDia.pendientes(todas, dia);
        final aten = AgendaDia.atendidas(todas, dia);
        final canc = AgendaDia.canceladas(todas, dia);
        final otras = AgendaDia.enOtrasFechas(todas, dia);
        final esHoy = dia == DateISO.hoy();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          children: [
            const Text('Mi Agenda',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: P.textPrimary)),
            const SizedBox(height: 4),
            const Text('Citas de hoy, en tiempo real desde Firestore',
                style: TextStyle(color: P.textSecondary)),
            const SizedBox(height: 18),
            Row(children: [
              IconButton(
                onPressed: () => setState(() => dia = DateISO.addDays(dia, -1)),
                icon: const Icon(Icons.chevron_left),
                color: P.primary,
              ),
              Expanded(
                child: Text(DateISO.displayConHoy(dia),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: P.textPrimary)),
              ),
              IconButton(
                onPressed: () => setState(() => dia = DateISO.addDays(dia, 1)),
                icon: const Icon(Icons.chevron_right),
                color: P.primary,
              ),
            ]),
            if (!esHoy)
              Center(
                child: TextButton(
                  onPressed: () => setState(() => dia = DateISO.hoy()),
                  child: const Text('Volver a hoy'),
                ),
              ),
            const SizedBox(height: 8),
            _card(
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('${pend.length}',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: P.primary)),
                const SizedBox(width: 8),
                Text('citas activas de ${todas.where((c) => c.date == dia).length} en total',
                    style: const TextStyle(fontSize: 13, color: P.textSecondary)),
              ]),
            ),
            const SizedBox(height: 18),
            if (pend.isEmpty && aten.isEmpty) _vacio(canc, otras),
            if (pend.isNotEmpty) ...[
              const Text('Pendientes de atender',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: P.textPrimary)),
              const SizedBox(height: 10),
              for (final c in pend) ...[_AgendaCard(c), const SizedBox(height: 10)],
            ],
            if (aten.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text('Ya atendidas',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: P.textPrimary)),
              const SizedBox(height: 10),
              for (final c in aten) ...[_AgendaCard(c), const SizedBox(height: 10)],
            ],
          ],
        );
      },
    );
  }

  Widget _vacio(List<Appointment> canc, List<Appointment> otras) {
    String titulo;
    String detalle;
    if (canc.isNotEmpty) {
      titulo = canc.length == 1
          ? 'La cita de este día está cancelada'
          : 'Las ${canc.length} citas de este día están canceladas';
      detalle = 'Una cita cancelada no requiere atención, así que no se muestra en la agenda. Usa las flechas para ver otro día.';
    } else if (otras.isNotEmpty) {
      titulo = 'No tienes citas este día';
      detalle = 'Tu próxima cita pendiente es el ${DateISO.display(otras.first.date)}.';
    } else {
      titulo = 'No tienes citas este día';
      detalle = 'Cuando un paciente agende contigo, aparecerá aquí automáticamente';
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(children: [
        const Text('📅', style: TextStyle(fontSize: 46)),
        const SizedBox(height: 12),
        Text(titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold, color: P.textPrimary, fontSize: 15)),
        const SizedBox(height: 6),
        Text(detalle,
            textAlign: TextAlign.center, style: const TextStyle(color: P.textSecondary, fontSize: 13)),
      ]),
    );
  }
}

class _AgendaCard extends StatelessWidget {
  final Appointment c;
  const _AgendaCard(this.c);
  @override
  Widget build(BuildContext context) {
    final futura = c.esFutura(DateISO.hoy());
    // §11.4 — la guarda real: nada de cerrar lo de días futuros.
    final puedeCerrar = c.status.sePuedeAtenderElDia(c.date, DateISO.hoy());

    return _card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Column(children: [
            Text(c.time,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: P.primary)),
            const Text('hs', style: TextStyle(fontSize: 10, color: P.textSecondary)),
          ]),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${c.patientName} · ${c.patientAge} años',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: P.textPrimary)),
              const SizedBox(height: 2),
              Text(c.specialtyName, style: const TextStyle(fontSize: 13, color: P.primary)),
              if (c.reason.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
                Text('Motivo: ${c.reason}',
                    style: const TextStyle(fontSize: 12, color: P.textSecondary)),
              ],
            ]),
          ),
          StatusChip(c.status, isFuture: futura),
        ]),
        // Los botones NO aparecen si es de un día futuro.
        if (puedeCerrar) ...[
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: SizedBox(
                height: 40,
                child: OutlinedButton(
                  onPressed: () => Demo.i.cerrar(c.id, Status.noShow),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: P.statusNoShow,
                    side: const BorderSide(color: P.statusNoShow),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                  child: const Text('El paciente no acudió', textAlign: TextAlign.center),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SizedBox(
                height: 40,
                child: FilledButton(
                  onPressed: () => Demo.i.cerrar(c.id, Status.attended),
                  style: FilledButton.styleFrom(
                    backgroundColor: P.primary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                  child: const Text('Marcar como atendida', textAlign: TextAlign.center),
                ),
              ),
            ),
          ]),
        ],
      ]),
    );
  }
}

// ─────────────────────────── §6.6 Admin: alta de médicos ───────────────────────────
class AdminView extends StatefulWidget {
  const AdminView({super.key});
  @override
  State<AdminView> createState() => _AdminViewState();
}

class _AdminViewState extends State<AdminView> {
  final nombre = TextEditingController();
  final correo = TextEditingController();
  final hospital = TextEditingController();
  final edad = TextEditingController();
  final years = TextEditingController();
  final fee = TextEditingController();
  final bio = TextEditingController();
  String? espSel;

  final registrados = <Doctor>[];

  void _registrar() {
    if (nombre.text.trim().length < 3) {
      Demo.i.avisar('Ingresa el nombre completo del médico');
      return;
    }
    if (!correo.text.contains('@') || !correo.text.split('@').last.contains('.')) {
      Demo.i.avisar('El correo no tiene un formato válido');
      return;
    }
    if (espSel == null) {
      Demo.i.avisar('Selecciona una especialidad');
      return;
    }
    final esp = especialidades.firstWhere((e) => e.id == espSel);
    final id = 'doc_${correo.text.toLowerCase().replaceAll('@', '_').replaceAll('.', '_')}';
    final d = Doctor(
      id: id,
      fullName: nombre.text.trim(),
      specialtyId: esp.id,
      specialtyName: esp.name,
      bio: bio.text.trim(),
      rating: 0,
      years: int.tryParse(years.text) ?? 0,
      age: int.tryParse(edad.text) ?? 0,
      fee: double.tryParse(fee.text) ?? 0,
      hospital: hospital.text.trim(),
      email: correo.text.trim(),
    );
    setState(() => registrados.insert(0, d));
    Demo.i.avisar('Médico registrado. Ya puede entrar con ${correo.text.trim()}');
    nombre.clear();
    correo.clear();
    hospital.clear();
    edad.clear();
    years.clear();
    fee.clear();
    bio.clear();
    setState(() => espSel = null);
  }

  @override
  Widget build(BuildContext context) {
    final todos = [...registrados, ...Demo.i.doctores.take(2)];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        const Text('Alta de médicos',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: P.textPrimary)),
        const SizedBox(height: 4),
        const Text('Registra un médico con su correo y entrará en la app con su propia cuenta',
            style: TextStyle(color: P.textSecondary, fontSize: 13)),
        const SizedBox(height: 18),
        _card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Nuevo médico',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: P.textPrimary)),
            const SizedBox(height: 14),
            _campo('Nombre y apellidos', nombre),
            _campo('Correo del médico', correo, kb: TextInputType.emailAddress),
            const Text('Especialidad',
                style: TextStyle(fontSize: 13, color: P.textSecondary, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in especialidades)
                GestureDetector(
                  onTap: () => setState(() => espSel = s.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: espSel == s.id ? P.primary : P.surface,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: espSel == s.id ? P.primary : P.divider),
                    ),
                    child: Text(s.name,
                        style: TextStyle(
                            fontSize: 12,
                            color: espSel == s.id ? Colors.white : P.textPrimary)),
                  ),
                ),
            ]),
            const SizedBox(height: 14),
            _campo('Hospital o clínica', hospital),
            Row(children: [
              Expanded(child: _campo('Edad', edad, kb: TextInputType.number)),
              const SizedBox(width: 12),
              Expanded(child: _campo('Años de experiencia', years, kb: TextInputType.number)),
            ]),
            _campo('Tarifa de consulta', fee, kb: TextInputType.number),
            _campo('Reseña profesional (opcional)', bio),
            _boton('Registrar médico', _registrar),
          ]),
        ),
        const SizedBox(height: 22),
        const Text('Médicos registrados',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: P.textPrimary)),
        const SizedBox(height: 12),
        for (final d in todos) ...[
          _card(
            child: Row(children: [
              Avatar(d.initials, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(d.fullName,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: P.textPrimary)),
                  Text(d.specialtyName, style: const TextStyle(fontSize: 12, color: P.primary)),
                  Text(d.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: P.textSecondary)),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: (d.isLinked ? P.statusConfirmed : P.statusPending).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(99)),
                child: Text(d.isLinked ? 'Cuenta vinculada' : 'Esperando que entre',
                    style: TextStyle(
                        fontSize: 10,
                        color: d.isLinked ? P.statusConfirmed : P.statusPending,
                        fontWeight: FontWeight.w500)),
              ),
            ]),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

// ─────────────────────────── §6.7 Perfil ───────────────────────────
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Demo.i,
      builder: (context, _) {
        final r = Demo.i.resumenPerfil;
        final role = Demo.i.role;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          children: [
            _card(
              child: Column(children: [
                Avatar(Demo.i.nombre.isEmpty ? '?' : Demo.i.nombre[0].toUpperCase(), size: 64),
                const SizedBox(height: 10),
                Text('${Demo.i.nombre} Demo',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: P.textPrimary)),
                Text(Demo.i.email, style: const TextStyle(fontSize: 13, color: P.textSecondary)),
                const SizedBox(height: 2),
                Text('${Demo.i.edad} años', style: const TextStyle(fontSize: 12, color: P.textSecondary)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                      color: P.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(99)),
                  child: const Text('Datos de prueba (sin base de datos)',
                      style: TextStyle(fontSize: 11, color: P.primary, fontWeight: FontWeight.w500)),
                ),
                const SizedBox(height: 6),
                Text('Sesión iniciada como ${role.label}',
                    style: const TextStyle(fontSize: 12, color: P.textSecondary)),
              ]),
            ),
            const SizedBox(height: 14),
            // §11.6 — las dos tarjetas contables (el médico también las ve)
            Row(children: [
              Expanded(
                child: _card(
                  child: Column(children: [
                    Text('${r.proximas}',
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: P.primary)),
                    const SizedBox(height: 2),
                    const Text('Citas próximas',
                        style: TextStyle(fontSize: 12, color: P.textSecondary)),
                    const Text('pendientes futuras',
                        style: TextStyle(fontSize: 10, color: P.textSecondary)),
                  ]),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _card(
                  child: Column(children: [
                    Text('${r.deHoy}',
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: P.secondary)),
                    const SizedBox(height: 2),
                    const Text('Citas totales',
                        style: TextStyle(fontSize: 12, color: P.textSecondary)),
                    const Text('pendientes de hoy',
                        style: TextStyle(fontSize: 10, color: P.textSecondary)),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            if (role == Role.patient)
              _card(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Expediente del paciente',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: P.textPrimary)),
                  const SizedBox(height: 8),
                  _fila('🎂 Edad', '${Demo.i.edad} años'),
                  _fila('📱 Teléfono', '+34 611 220 331'),
                  _fila('🩸 Grupo sanguíneo', 'O+'),
                  _fila('🏥 Aseguradora', 'SaludPlus'),
                  _fila('⚠️ Alergias', 'Penicilina'),
                ]),
              ),
            if (role == Role.doctor)
              _card(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Ficha profesional',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: P.textPrimary)),
                  const SizedBox(height: 8),
                  _fila('🩺 Especialidad', 'Pediatría'),
                  _fila('🏥 Hospital', 'Clínica Infantil Aurora'),
                  _fila('📱 Teléfono', '+34 699 111 222'),
                  const SizedBox(height: 10),
                  _boton('Editar mis datos profesionales', () => Demo.i.avisar('Ficha actualizada'), primary: false),
                ]),
              ),
            if (role == Role.admin)
              _card(
                child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Panel de administración',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: P.textPrimary)),
                  SizedBox(height: 6),
                  Text('Da de alta médicos con su correo. El médico entra con ese mismo correo y su agenda se vincula automáticamente.',
                      style: TextStyle(fontSize: 13, color: P.textSecondary)),
                ]),
              ),
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () => Demo.i.avisar('Sesión cerrada'),
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Cerrar sesión'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: P.error,
                  side: const BorderSide(color: P.error),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _fila(String l, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Text(l, style: const TextStyle(fontSize: 14, color: P.textSecondary)),
          const Spacer(),
          Text(v.isEmpty ? '—' : v,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: P.textPrimary)),
        ]),
      );
}
