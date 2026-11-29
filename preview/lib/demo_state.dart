// preview/lib/demo_state.dart
// Estado de la demo: replica EXACTAMENTE lo que hace la app iOS.
// Cada cita lleva su propio ownerId, así «Mis Citas» nunca enseña las de otros.

import 'package:flutter/foundation.dart';
import 'core.dart';

class Demo extends ChangeNotifier {
  Demo._();
  static final Demo i = Demo._();

  bool logueado = false;
  Role role = Role.patient;

  // Identidad de la sesión
  String uid = 'uid_paciente_demo';
  String nombre = 'Laura';
  String apellidos = 'Jiménez';
  String email = 'paciente.demo01@example.com';
  int edad = 34;
  String telefono = '+34 611 220 331';
  String grupoSanguineo = 'O+';
  String aseguradora = 'SaludPlus';
  String alergias = 'Penicilina';
  String doctorId = '';

  /// Chip del Perfil (§6.7): dice en qué modo está la app.
  String modo = 'Datos de prueba (sin base de datos)';

  final List<Appointment> citas = [];
  final List<Doctor> doctores = doctoresDemo();
  String toast = '';

  String get nombreCompleto => '$nombre $apellidos'.trim();
  String get iniciales {
    final a = nombre.isEmpty ? '' : nombre[0];
    final b = apellidos.isEmpty ? '' : apellidos[0];
    final r = (a + b).toUpperCase();
    return r.isEmpty ? '?' : r;
  }

  /// §8 — datos de ejemplo con ownerId DISTINTOS (el bug original era uno solo).
  void seed() {
    final hoy = DateISO.hoy();
    final ayer = DateISO.addDays(hoy, -1);
    final manana = DateISO.addDays(hoy, 1);
    citas
      ..clear()
      ..addAll([
        // Otro paciente (Sofía): ayer, cancelada
        Appointment(id: 'c1', ownerId: 'uid_sofia_demo', doctorId: 'doc_02', doctorName: 'María González', specialtyName: 'Pediatría', patientName: 'Sofía Campos', patientAge: 34, date: ayer, time: '16:00', status: Status.cancelled, reason: 'Revisión'),
        // Otro paciente (Sofía): mañana, confirmada
        Appointment(id: 'c2', ownerId: 'uid_sofia_demo', doctorId: 'doc_02', doctorName: 'María González', specialtyName: 'Pediatría', patientName: 'Sofía Campos', patientAge: 34, date: manana, time: '16:00', status: Status.confirmed, reason: 'Control'),
        // MÍA: hoy, confirmada
        Appointment(id: 'c3', ownerId: 'uid_paciente_demo', doctorId: 'doc_02', doctorName: 'María González', specialtyName: 'Pediatría', patientName: 'Laura Jiménez', patientAge: 34, date: hoy, time: '09:00', status: Status.confirmed, reason: 'Dolor de cabeza'),
        // Otro paciente (Andrés también es paciente de María): hoy, atendida
        Appointment(id: 'c4', ownerId: 'uid_andres_demo', doctorId: 'doc_02', doctorName: 'María González', specialtyName: 'Pediatría', patientName: 'Andrés Molina', patientAge: 47, date: hoy, time: '10:00', status: Status.attended),
        // MÍA: hoy, no acudió (otro médico)
        Appointment(id: 'c5', ownerId: 'uid_paciente_demo', doctorId: 'doc_01', doctorName: 'Carlos Ramírez', specialtyName: 'Cardiología', patientName: 'Laura Jiménez', patientAge: 34, date: hoy, time: '12:00', status: Status.noShow),
        // MÍA: mañana → chip «Programada» y sin botones
        Appointment(id: 'c6', ownerId: 'uid_paciente_demo', doctorId: 'doc_01', doctorName: 'Carlos Ramírez', specialtyName: 'Cardiología', patientName: 'Laura Jiménez', patientAge: 34, date: manana, time: '10:00', status: Status.confirmed, reason: 'Chequeo'),
        // Otro paciente (Carmen): mañana → NO debe salir en Mis Citas de Laura
        Appointment(id: 'c7', ownerId: 'uid_carmen_demo', doctorId: 'doc_01', doctorName: 'Carlos Ramírez', specialtyName: 'Cardiología', patientName: 'Carmen Delgado', patientAge: 29, date: manana, time: '11:00', status: Status.confirmed, reason: 'Control'),
      ]);
  }

  /// §6.4 — SOLO las citas del usuario conectado. Nunca «todas».
  List<Appointment> get misCitas {
    if (role == Role.doctor) {
      return citas.where((c) => c.doctorId == doctorId).toList()
        ..sort((a, b) => Appointment.comparar(b, a));
    }
    if (uid.isEmpty) return [];
    return citas.where((c) => c.ownerId == uid).toList()
      ..sort((a, b) => Appointment.comparar(b, a));
  }

  /// Citas de la agenda del médico (todas, sin filtrar por día).
  List<Appointment> get citasDelMedico =>
      citas.where((c) => c.doctorId == doctorId).toList();

  /// §11.6 — cifras del Perfil, contadas sobre lo que corresponde a cada rol.
  Resumen get resumenPerfil {
    if (role == Role.doctor) return contarCitas(citasDelMedico);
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
    if (!citas[i].sePuedeCancelar) {
      avisar('Esta cita ya no se puede cancelar');
      return;
    }
    citas[i] = citas[i].copyWith(status: Status.cancelled);
    avisar('Cita cancelada');
    notifyListeners();
  }

  void cerrar(String id, Status nuevo) {
    final i = citas.indexWhere((c) => c.id == id);
    if (i < 0) return;

    // Espejo exacto de UpdateAppointmentStatusUseCase (§11.4):
    //   1) la FECHA de la cita debe ser hoy o anterior (nunca una futura)
    //   2) la cita debe seguir PENDIENTE (confirmed | pending | noShow)
    // OJO: se consulta el estado ACTUAL de la cita, no el estado nuevo.
    final cita = citas[i];
    if (nuevo == Status.attended || nuevo == Status.noShow) {
      if (!StatusX.esHoyOAntes(cita.date, DateISO.hoy())) {
        avisar('No puedes cerrar una cita de un día futuro');
        return;
      }
    }
    if (!cita.status.esPendiente) {
      avisar('Esta cita ya está cerrada');
      return;
    }

    citas[i] = cita.copyWith(status: nuevo);
    avisar(nuevo == Status.attended ? 'Cita marcada como atendida' : 'Registrado: no acudió');
    notifyListeners();
  }

  Appointment agendar(Doctor d, String fecha, String hora, String motivo) {
    final c = Appointment(
      id: 'c${DateTime.now().microsecondsSinceEpoch}',
      ownerId: uid,
      doctorId: d.id,
      doctorName: d.fullName,
      specialtyName: d.specialtyName,
      patientName: nombreCompleto.isEmpty ? 'Paciente' : nombreCompleto,
      patientAge: edad,
      date: fecha,
      time: hora,
      status: Status.confirmed,
      reason: motivo,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    citas.add(c);
    avisar('¡Cita agendada correctamente!');
    notifyListeners();
    return c;
  }

  void registrarMedico(String nom, String correo, String esp, String hospital, int ed, int exp, double tarifa) {
    final id = 'doc_${correo.trim().toLowerCase().replaceAll('@', '_').replaceAll('.', '_')}';
    doctores.insert(
      0,
      Doctor(
        id: id,
        fullName: nom.trim(),
        specialtyId: especialidades.firstWhere((e) => e.name == esp, orElse: () => especialidades.first).id,
        specialtyName: esp,
        bio: '',
        rating: 4.5,
        years: exp,
        age: ed,
        fee: tarifa,
        hospital: hospital.trim(),
        email: correo.trim(),
      ),
    );
    avisar('Médico registrado. Ya puede entrar con ${correo.trim()}');
    notifyListeners();
  }

  // ─────────────────────── Sesión (§15) ───────────────────────

  void entrarComo(Role r) {
    role = r;
    logueado = true;
    if (r == Role.doctor) {
      nombre = 'María'; apellidos = 'González';
      email = 'medico.demo02@example.com';
      uid = 'alpg2mHdixT481hWSM15aD50YGq1';
      doctorId = 'doc_02';
      edad = 44;
    } else if (r == Role.admin) {
      nombre = 'Admin'; apellidos = 'Demo';
      email = 'admin.demo01@example.com';
      uid = 'uid_admin_demo';
      doctorId = '';
      edad = 40;
    } else {
      nombre = 'Laura'; apellidos = 'Jiménez';
      email = 'paciente.demo01@example.com';
      uid = 'uid_paciente_demo';
      doctorId = '';
      edad = 34;
    }
    notifyListeners();
  }

  void entrar(String correo, String pass) {
    final c = correo.trim().toLowerCase();
    if (c == 'medico.demo02@example.com') {
      entrarComo(Role.doctor);
    } else if (c == 'admin.demo01@example.com') {
      entrarComo(Role.admin);
    } else if (c == 'paciente.demo01@example.com') {
      entrarComo(Role.patient);
    } else {
      avisar('No existe una cuenta con ese correo');
    }
  }

  void registrar(String nom, String apes, String correo, int ed) {
    role = Role.patient;
    logueado = true;
    nombre = nom.trim().isEmpty ? 'Paciente' : nom.trim();
    apellidos = apes.trim();
    email = correo.trim().isEmpty ? 'nuevo@example.com' : correo.trim();
    edad = ed;
    uid = 'uid_${DateTime.now().millisecondsSinceEpoch}';
    doctorId = '';
    avisar('Cuenta creada');
    notifyListeners();
  }

  void salir() {
    logueado = false;
    avisar('Sesión cerrada');
    notifyListeners();
  }
}
