// preview/lib/core.dart
// Espejo en Dart del núcleo Swift (CitasMedicasCore) para poder PROBAR en la
// laptop, sin Mac. Las reglas de negocio son idénticas a las del proyecto iOS:
//   §11.4 no cerrar citas de días futuros
//   §11.5 comparar fechas como texto yyyy-MM-dd
//   §11.6 próximas = pendientes futuras / totales = pendientes de hoy
//   §11.7 agenda = solo el día consultado
//   §9.2  un valor vacío nunca sobrescribe uno existente

import 'package:flutter/material.dart';

// ─────────────────────────── Paleta (§7.1) ───────────────────────────
class P {
  static const primary = Color(0xFF0E7C7B);
  static const primaryDark = Color(0xFF0A5C5B);
  static const primaryLight = Color(0xFF4FB3B2);
  static const secondary = Color(0xFF1F6FEB);
  static const background = Color(0xFFF4F7F9);
  static const surface = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF12232E);
  static const textSecondary = Color(0xFF5C6B73);
  static const divider = Color(0xFFE2E8EC);
  static const statusConfirmed = Color(0xFF14917A);
  static const statusCancelled = Color(0xFFD64545);
  static const statusPending = Color(0xFFE0A106);
  static const statusAttended = Color(0xFF4E7B72);
  static const statusNoShow = Color(0xFF8A97A0);
  static const error = Color(0xFFD64545);
}

// ─────────────────────────── Fechas ISO (§11.5) ───────────────────────────
class DateISO {
  static String two(int n) => n.toString().padLeft(2, '0');

  static String iso(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

  static DateTime parse(String s) {
    final p = s.split('-');
    if (p.length != 3) return DateTime.now();
    return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  }

  static bool isValidISO(String v) {
    if (v.length != 10) return false;
    for (var i = 0; i < 10; i++) {
      if (i == 4 || i == 7) {
        if (v[i] != '-') return false;
      } else if (int.tryParse(v[i]) == null) {
        return false;
      }
    }
    return true;
  }

  static String hoy() => iso(DateTime.now());
  static String addDays(String base, int days) =>
      iso(parse(base).add(Duration(days: days)));

  static const meses = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  static const dias = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];

  static String display(String v) {
    if (!isValidISO(v)) return v.isEmpty ? '—' : v;
    final d = parse(v);
    return '${d.day} ${meses[d.month - 1]} ${d.year}';
  }

  static String displayConHoy(String v) =>
      v == hoy() ? 'Hoy · ${display(v)}' : display(v);

  static String weekday(String v) => dias[parse(v).weekday - 1];
  static String dayNum(String v) => parse(v).day.toString();
  static bool esDomingo(String v) => parse(v).weekday == 7;

  /// 7 fechas desde hoy, saltando domingos (§8.4).
  static List<String> selectableDates({String? desde}) {
    final out = <String>[];
    var cursor = desde ?? hoy();
    var guard = 0;
    while (out.length < 7 && guard < 30) {
      guard++;
      if (!esDomingo(cursor)) out.add(cursor);
      cursor = addDays(cursor, 1);
    }
    return out;
  }

  static const horas = [
    '08:00',
    '09:00',
    '10:00',
    '11:00',
    '12:00',
    '15:00',
    '16:00',
    '17:00',
    '18:00',
  ];
}

// ─────────────────────────── Estado de cita (§3.2) ───────────────────────────
enum Status { confirmed, pending, cancelled, attended, noShow }

extension StatusX on Status {
  String get raw => const {
    Status.confirmed: 'Confirmed',
    Status.pending: 'Pending',
    Status.cancelled: 'Cancelled',
    Status.attended: 'Attended',
    Status.noShow: 'NoShow',
  }[this]!;

  static Status from(String? v) {
    final limpio = (v ?? '')
        .replaceAll('_', '')
        .replaceAll(' ', '')
        .toLowerCase();
    for (final s in Status.values) {
      if (s.raw.toLowerCase() == limpio) return s;
    }
    return Status.confirmed; // desconocido ⇒ neutro
  }

  bool get esPendiente =>
      this == Status.confirmed ||
      this == Status.pending ||
      this == Status.noShow;

  String label({bool isFuture = false}) {
    if (this == Status.confirmed && isFuture) return 'Programada';
    return const {
      Status.confirmed: 'Confirmada',
      Status.pending: 'Pendiente',
      Status.cancelled: 'Cancelada',
      Status.attended: 'Atendida',
      Status.noShow: 'No acudió',
    }[this]!;
  }

  Color color({bool isFuture = false}) {
    switch (this) {
      case Status.confirmed:
        return isFuture ? P.statusPending : P.statusConfirmed;
      case Status.pending:
        return P.statusPending;
      case Status.cancelled:
        return P.statusCancelled;
      case Status.attended:
        return P.statusAttended;
      case Status.noShow:
        return P.statusNoShow;
    }
  }

  /// §11.4 / §11.5 — nunca cerrar una cita de un día futuro.
  bool sePuedeAtenderElDia(String fecha, String hoy) {
    if (!esPendiente) return false;
    return esHoyOAntes(fecha, hoy);
  }

  static bool esHoyOAntes(String f, String h) {
    if (f.isEmpty || h.isEmpty) return true;
    if (!DateISO.isValidISO(f) || !DateISO.isValidISO(h)) return true;
    return f.compareTo(h) <= 0;
  }

  static bool esFutura(String f, String h) {
    if (f.isEmpty || h.isEmpty) return false;
    if (!DateISO.isValidISO(f) || !DateISO.isValidISO(h)) return false;
    return f.compareTo(h) > 0;
  }
}

// ─────────────────────────── Modelos ───────────────────────────
enum Role { patient, doctor, admin }

extension RoleX on Role {
  String get label => const {
    Role.patient: 'Paciente',
    Role.doctor: 'Médico',
    Role.admin: 'Administrador',
  }[this]!;
}

class Doctor {
  final String id, fullName, specialtyId, specialtyName, email;
  final double rating;
  final int years, age;

  /// Mutable a propósito: son los datos que el propio médico completa o
  /// actualiza desde «Editar mis datos profesionales» (§6.7). `fullName` y
  /// `email` siguen siendo `final` porque los fija el administrador.
  String userId, phone, bio, hospital;
  double fee;

  Doctor({
    required this.id,
    required this.fullName,
    required this.specialtyId,
    required this.specialtyName,
    required this.bio,
    required this.rating,
    required this.years,
    required this.age,
    required this.fee,
    required this.hospital,
    required this.email,
    this.userId = '',
    this.phone = '',
  });

  /// §3.4 — Dr. / Dra. por la ÚLTIMA letra del primer nombre.
  String get displayName {
    final first = fullName.trim().split(' ').first;
    return first.toLowerCase().endsWith('a')
        ? 'Dra. $fullName'
        : 'Dr. $fullName';
  }

  String get initials {
    final t = fullName.trim().split(' ').where((e) => e.isNotEmpty).toList();
    if (t.isEmpty) return '?';
    final a = t.first.isEmpty ? '' : t.first[0];
    final b = t.last.isEmpty ? '' : t.last[0];
    final r = (a + b).toUpperCase();
    return r.isEmpty ? '?' : r;
  }

  bool get necesitaCompletarDatos => phone.trim().isEmpty;
  bool get isLinked => userId.trim().isNotEmpty;
  String get feeLabel => '\$${fee.round()}';
  String get metadataLine =>
      '⭐ ${rating.toStringAsFixed(1)} · $years años · $hospital';
}

class Specialty {
  final String id, name, emoji, description;
  final int doctorCount;
  const Specialty(
    this.id,
    this.name,
    this.emoji,
    this.description,
    this.doctorCount,
  );
}

class Appointment {
  final String id, ownerId, doctorId, doctorName, specialtyName, patientName;
  final int patientAge;
  final String date, time, reason;
  final Status status;
  final int createdAt;

  Appointment({
    required this.id,
    required this.ownerId,
    required this.doctorId,
    required this.doctorName,
    required this.specialtyName,
    required this.patientName,
    required this.patientAge,
    required this.date,
    required this.time,
    required this.status,
    this.reason = '',
    this.createdAt = 0,
  });

  Appointment copyWith({Status? status}) => Appointment(
    id: id,
    ownerId: ownerId,
    doctorId: doctorId,
    doctorName: doctorName,
    specialtyName: specialtyName,
    patientName: patientName,
    patientAge: patientAge,
    date: date,
    time: time,
    status: status ?? this.status,
    reason: reason,
    createdAt: createdAt,
  );

  bool get sePuedeCancelar =>
      status == Status.confirmed || status == Status.pending;
  bool esFutura(String hoy) => StatusX.esFutura(date, hoy);

  static int comparar(Appointment a, Appointment b) {
    final c = a.date.compareTo(b.date);
    if (c != 0) return c;
    final h = a.time.compareTo(b.time);
    if (h != 0) return h;
    return a.createdAt.compareTo(b.createdAt);
  }
}

class Patient {
  final String id, fullName, email, phone, bloodType, insurance, allergies;
  final int age;
  const Patient({
    required this.id,
    this.fullName = '',
    this.email = '',
    this.phone = '',
    this.age = 0,
    this.bloodType = '',
    this.insurance = '',
    this.allergies = '',
  });
}

// ─────────────────────────── §6.4 MisCitas (fix del bug) ───────────────────────────
/// Espejo de `MisCitas.swift` del proyecto iOS.
class MisCitas {
  /// Solo las citas de ese paciente, orden fecha/hora descendente.
  /// Si `ownerId` viene vacío devuelve **vacío**, nunca «todas».
  static List<Appointment> delPaciente(
    List<Appointment> citas,
    String ownerId,
  ) {
    final uid = ownerId.trim();
    if (uid.isEmpty) return [];
    final out = citas.where((c) => c.ownerId.trim() == uid).toList();
    out.sort((a, b) => Appointment.comparar(b, a));
    return out;
  }

  /// Citas de la agenda de un médico, orden ascendente.
  static List<Appointment> delMedico(List<Appointment> citas, String doctorId) {
    final did = doctorId.trim();
    if (did.isEmpty) return [];
    final out = citas.where((c) => c.doctorId.trim() == did).toList();
    out.sort(Appointment.comparar);
    return out;
  }
}

// ─────────────────────────── §11.6 Contador ───────────────────────────
class Resumen {
  final int proximas, deHoy;
  const Resumen(this.proximas, this.deHoy);
  static const cero = Resumen(0, 0);

  /// Total de citas pendientes de atender (hoy + futuras). Es el contador que el
  /// médico usa para saber cuánto trabajo le queda por delante.
  int get total => proximas + deHoy;
}

Resumen contarCitas(List<Appointment>? citas, {String? hoy}) {
  final ref = hoy ?? DateISO.hoy();
  if (citas == null || citas.isEmpty) return Resumen.cero;
  var proximas = 0, deHoy = 0;
  for (final c in citas) {
    if (!c.status.esPendiente) continue;
    if (c.date.trim().isEmpty) continue;
    if (c.date.compareTo(ref) > 0) {
      proximas++;
    } else if (c.date == ref) {
      deHoy++;
    }
  }
  return Resumen(proximas, deHoy);
}

// ─────────────────────────── §11.7 Agenda del día ───────────────────────────
class AgendaDia {
  static List<Appointment> pendientes(List<Appointment> c, String dia) =>
      c.where((a) => a.date == dia && a.status.esPendiente).toList()
        ..sort(Appointment.comparar);

  static List<Appointment> atendidas(List<Appointment> c, String dia) =>
      c.where((a) => a.date == dia && a.status == Status.attended).toList()
        ..sort(Appointment.comparar);

  static List<Appointment> canceladas(List<Appointment> c, String dia) =>
      c.where((a) => a.date == dia && a.status == Status.cancelled).toList()
        ..sort(Appointment.comparar);

  static List<Appointment> enOtrasFechas(List<Appointment> c, String dia) =>
      c
          .where(
            (a) => a.status.esPendiente && a.date.isNotEmpty && a.date != dia,
          )
          .toList()
        ..sort(Appointment.comparar);
}

// ─────────────────────────── §8 Datos de demostración ───────────────────────────
const especialidades = [
  Specialty(
    'esp_01',
    'Cardiología',
    '🫀',
    'Diagnóstico y tratamiento de enfermedades del corazón',
    3,
  ),
  Specialty(
    'esp_02',
    'Pediatría',
    '🧒',
    'Atención médica integral para niños y adolescentes',
    2,
  ),
  Specialty(
    'esp_03',
    'Dermatología',
    '🧴',
    'Cuidado de la piel, cabello y uñas',
    2,
  ),
  Specialty(
    'esp_04',
    'Traumatología',
    '🦴',
    'Lesiones del sistema músculo-esquelético',
    2,
  ),
  Specialty(
    'esp_05',
    'Neurología',
    '🧠',
    'Trastornos del sistema nervioso central y periférico',
    2,
  ),
  Specialty(
    'esp_06',
    'Medicina General',
    '🩺',
    'Atención primaria y consulta general',
    3,
  ),
  Specialty('esp_07', 'Ginecología', '🌸', 'Salud reproductiva y femenina', 2),
  Specialty(
    'esp_08',
    'Oftalmología',
    '👁️',
    'Cuidado de la visión y enfermedades oculares',
    2,
  ),
];

List<Doctor> doctoresDemo() => [
  Doctor(
    id: 'doc_01',
    fullName: 'Carlos Ramírez',
    specialtyId: 'esp_01',
    specialtyName: 'Cardiología',
    bio:
        'Cardiólogo intervencionista con amplia experiencia en arritmias y prevención cardiovascular.',
    rating: 4.8,
    years: 15,
    age: 52,
    fee: 45,
    hospital: 'Hospital Central Vitalis',
    email: 'carlos.ramirez@example.com',
  ),
  Doctor(
    id: 'doc_02',
    fullName: 'María González',
    specialtyId: 'esp_02',
    specialtyName: 'Pediatría',
    bio:
        'Pediatra dedicada al desarrollo infantil y vacunación. Paciente y cercana con los más pequeños.',
    rating: 4.9,
    years: 12,
    age: 44,
    fee: 35,
    hospital: 'Clínica Infantil Aurora',
    email: 'medico.demo02@example.com',
    phone: '+34 699 111 222',
  ),
  Doctor(
    id: 'doc_03',
    fullName: 'Andrea López',
    specialtyId: 'esp_03',
    specialtyName: 'Dermatología',
    bio:
        'Especialista en dermatología clínica y estética, tratamiento del acné y cuidado del melanoma.',
    rating: 4.7,
    years: 10,
    age: 39,
    fee: 40,
    hospital: 'Centro DermaSalud',
    email: 'andrea.lopez@example.com',
  ),
  Doctor(
    id: 'doc_04',
    fullName: 'Javier Moreno',
    specialtyId: 'esp_04',
    specialtyName: 'Traumatología',
    bio:
        'Traumatólogo especializado en lesiones deportivas y cirugía de rodilla.',
    rating: 4.6,
    years: 14,
    age: 47,
    fee: 50,
    hospital: 'Hospital Central Vitalis',
    email: 'javier.moreno@example.com',
  ),
  Doctor(
    id: 'doc_05',
    fullName: 'Lucía Fernández',
    specialtyId: 'esp_05',
    specialtyName: 'Neurología',
    bio:
        'Neuróloga con enfoque en epilepsia, cefaleas y trastornos del movimiento.',
    rating: 4.9,
    years: 18,
    age: 55,
    fee: 55,
    hospital: 'Instituto NeuroVida',
    email: 'lucia.fernandez@example.com',
  ),
  Doctor(
    id: 'doc_06',
    fullName: 'Diego Torres',
    specialtyId: 'esp_06',
    specialtyName: 'Medicina General',
    bio:
        'Médico general orientado a la prevención y seguimiento de enfermedades crónicas.',
    rating: 4.5,
    years: 8,
    age: 36,
    fee: 25,
    hospital: 'Centro Médico Familiar',
    email: 'diego.torres@example.com',
  ),
  Doctor(
    id: 'doc_07',
    fullName: 'Sofía Herrera',
    specialtyId: 'esp_07',
    specialtyName: 'Ginecología',
    bio:
        'Ginecóloga y obstetra, control prenatal y salud reproductiva de la mujer.',
    rating: 4.8,
    years: 13,
    age: 45,
    fee: 42,
    hospital: 'Clínica Mujer & Vida',
    email: 'sofia.herrera@example.com',
  ),
  Doctor(
    id: 'doc_08',
    fullName: 'Pablo Castro',
    specialtyId: 'esp_08',
    specialtyName: 'Oftalmología',
    bio:
        'Oftalmólogo especializado en cataratas, glaucoma y cirugía refractiva láser.',
    rating: 4.7,
    years: 16,
    age: 49,
    fee: 48,
    hospital: 'Instituto Ocular Visio',
    email: 'pablo.castro@example.com',
  ),
  Doctor(
    id: 'doc_09',
    fullName: 'Elena Ruiz',
    specialtyId: 'esp_01',
    specialtyName: 'Cardiología',
    bio:
        'Cardióloga clínica enfocada en hipertensión y rehabilitación cardíaca.',
    rating: 4.6,
    years: 9,
    age: 38,
    fee: 43,
    hospital: 'Hospital del Corazón',
    email: 'elena.ruiz@example.com',
  ),
  Doctor(
    id: 'doc_10',
    fullName: 'Miguel Ángel Díaz',
    specialtyId: 'esp_06',
    specialtyName: 'Medicina General',
    bio:
        'Medicina general y urgencias, atención rápida y diagnóstico oportuno.',
    rating: 4.4,
    years: 6,
    age: 34,
    fee: 22,
    hospital: 'Centro Médico Familiar',
    email: 'miguel.diaz@example.com',
  ),
];

/// §8.4 — Slots deterministas: sin 13:00 ni 14:00, domingos cerrados.
List<({String date, String time, bool available})> slotsDe(String doctorId) {
  final out = <({String date, String time, bool available})>[];
  for (var day = 0; day < 7; day++) {
    final fecha = DateISO.addDays(DateISO.hoy(), day);
    if (DateISO.esDomingo(fecha)) continue;
    for (var i = 0; i < DateISO.horas.length; i++) {
      out.add((
        date: fecha,
        time: DateISO.horas[i],
        available: (day * 7 + i) % 4 != 0,
      ));
    }
  }
  return out;
}
