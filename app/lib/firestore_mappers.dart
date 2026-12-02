// preview/lib/firestore_mappers.dart
//
// Traducción Firestore (REST) ⇄ modelos del simulador.
//
// Es el espejo de `FirestoreMappers` del proyecto iOS. Aquí está la causa del
// bug «el médico nuevo no aparece al buscarlo» y se corrige de forma explícita:
//
//   · `doctors` tiene 12 documentos; 2 de ellos (los dados de alta desde la app)
//     NO traen `bio`, ni `rating`, ni `hospital`. Si el mapeo usa `as String` en
//     vez de `as String?`, el `list()` entero revienta con un TypeError, la app
//     lo trata como «fallo de red» y cae al mock de 10 médicos de §8 — donde el
//     médico nuevo, obviamente, no está. De ahí que «no aparezca al buscarlo».

import 'core.dart';

class FirestoreMappers {
  static String _s(Map<String, dynamic> f, String k) {
    final v = f[k];
    if (v == null) return '';
    return '$v'.trim();
  }

  static double _d(Map<String, dynamic> f, String k) {
    final v = f[k];
    if (v is num) return v.toDouble();
    return double.tryParse('${v ?? ''}') ?? 0;
  }

  static int _i(Map<String, dynamic> f, String k) {
    final v = f[k];
    if (v is num) return v.toInt();
    return int.tryParse('${v ?? ''}') ?? 0;
  }

  /// Un documento de `doctors`. **Todos los campos son opcionales**: los que
  /// crea el alta desde la app no traen ni `bio`, ni `rating`, ni `hospital`.
  static Doctor doctor(Map<String, dynamic> f) {
    final specialtyName = _s(f, 'specialtyName');
    var specialtyId = _s(f, 'specialtyId');
    // Si el alta no guardó el id pero sí el nombre, se resuelve por nombre.
    if (specialtyId.isEmpty && specialtyName.isNotEmpty) {
      for (final e in especialidades) {
        if (e.name.toLowerCase() == specialtyName.toLowerCase()) {
          specialtyId = e.id;
          break;
        }
      }
    }
    return Doctor(
      id: _s(f, 'id'),
      fullName: _s(f, 'fullName').isEmpty ? _s(f, 'name') : _s(f, 'fullName'),
      specialtyId: specialtyId,
      specialtyName: specialtyName.isEmpty ? 'Medicina General' : specialtyName,
      bio: _s(f, 'bio'),
      rating: _d(f, 'rating'),
      years: _i(f, 'yearsExperience') == 0
          ? _i(f, 'years')
          : _i(f, 'yearsExperience'),
      age: _i(f, 'age'),
      fee: _d(f, 'consultationFee') == 0
          ? _d(f, 'fee')
          : _d(f, 'consultationFee'),
      hospital: _s(f, 'hospital'),
      email: _s(f, 'email'),
      userId: _s(f, 'userId'),
      phone: _s(f, 'phone'),
    );
  }

  static Specialty specialty(Map<String, dynamic> f) {
    final nombre = _s(f, 'name');
    return Specialty(
      _s(f, 'id'),
      nombre.isEmpty ? 'Sin especialidad' : nombre,
      _s(f, 'iconEmoji').isEmpty ? '🩺' : _s(f, 'iconEmoji'),
      _s(f, 'description'),
      _i(f, 'doctorCount'),
    );
  }

  /// Un documento de `appointments` (§3.3, 11 campos).
  static Appointment appointment(Map<String, dynamic> f) {
    return Appointment(
      id: _s(f, 'id'),
      ownerId: _s(f, 'ownerId'),
      doctorId: _s(f, 'doctorId'),
      doctorName: _s(f, 'doctorName'),
      specialtyName: _s(f, 'specialtyName'),
      patientName: _s(f, 'patientName').isEmpty
          ? 'Paciente'
          : _s(f, 'patientName'),
      patientAge: _i(f, 'patientAge'),
      // §11.5 — la fecha SIEMPRE viaja como texto yyyy-MM-dd.
      date: _fechaISO(_s(f, 'date')),
      time: _s(f, 'time'),
      status: StatusX.from(_s(f, 'status')),
      reason: _s(f, 'reason'),
      createdAt: _i(f, 'createdAt'),
    );
  }

  /// Acepta `yyyy-MM-dd` o un timestamp ISO completo de Android.
  static String _fechaISO(String v) {
    if (v.isEmpty) return '';
    if (DateISO.isValidISO(v)) return v;
    if (v.length >= 10 && DateISO.isValidISO(v.substring(0, 10))) {
      return v.substring(0, 10);
    }
    return v;
  }

  /// Un perfil de `users/{uid}`.
  static ({
    String fullName,
    String email,
    String phone,
    String role,
    String doctorId,
    int createdAt,
  })
  usuario(Map<String, dynamic> f) {
    final completo = _s(f, 'fullName').isEmpty
        ? _s(f, 'name')
        : _s(f, 'fullName');
    var rol = _s(f, 'role').toLowerCase();
    // Si el rol no está en el perfil, no se inventa: queda vacío.
    if (rol == 'medico' || rol == 'médico') rol = 'doctor';
    if (rol == 'administrativo' || rol == 'administrator') rol = 'admin';
    return (
      fullName: completo,
      email: _s(f, 'email'),
      phone: _s(f, 'phone'),
      role: rol,
      doctorId: _s(f, 'doctorId'),
      createdAt: _i(f, 'createdAt'),
    );
  }

  /// Un expediente de `patients/{uid}`.
  static Patient paciente(Map<String, dynamic> f) => Patient(
    id: _s(f, 'id'),
    fullName: _s(f, 'fullName').isEmpty ? _s(f, 'name') : _s(f, 'fullName'),
    email: _s(f, 'email'),
    phone: _s(f, 'phone'),
    age: _i(f, 'age'),
    bloodType: _s(f, 'bloodType'),
    insurance: _s(f, 'insurance'),
    allergies: _s(f, 'allergies'),
  );

  /// Reparte «Nombre Apellido1 Apellido2» en nombre + apellidos.
  static ({String nombre, String apellidos}) partir(String completo) {
    final t = completo
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (t.isEmpty) return (nombre: '', apellidos: '');
    if (t.length == 1) return (nombre: t.first, apellidos: '');
    return (nombre: t.first, apellidos: t.skip(1).join(' '));
  }
}
