// preview/lib/demo_state.dart
//
// Estado del SIMULADOR. Tiene DOS modos:
//
//   · live = true  → habla con Firebase por REST (lo mismo que la app iOS).
//                    Login real, lectura real de doctores/citas, y **escribe**
//                    de verdad: agendar, cancelar, cerrar y dar de alta médicos.
//   · live = false → datos de prueba en memoria (el modo antiguo).
//
// El modo se decide al arrancar: se prueba una lectura inocua contra Firestore.
// Si responde, live. Si no, mock, y el chip del Perfil lo dice claramente para
// que nunca se confunda una cosa con la otra.

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'core.dart';
import 'firebase_api.dart';
import 'firestore_mappers.dart';

class Demo extends ChangeNotifier {
  Demo._();
  static final Demo i = Demo._();

  // ─────────────────────── Sesión ───────────────────────
  bool logueado = false;
  Role role = Role.patient;

  String uid = '';
  String nombre = '';
  String apellidos = '';
  String email = '';
  int edad = 0;
  String telefono = '';
  String grupoSanguineo = '';
  String aseguradora = '';
  String alergias = '';
  String doctorId = '';

  /// `true` si se está hablando con Firestore de verdad.
  bool live = false;

  /// Chip del Perfil (§6.7): dice en qué modo está la app, sin ambigüedad.
  String get modo => live
      ? 'Firebase real · ${FirebaseApi.projectId}'
      : 'Datos de prueba (sin base de datos)';

  // ─────────────────────── Datos ───────────────────────
  final List<Appointment> citas = [];
  List<Doctor> doctores = [];
  List<Specialty> listaEspecialidades = especialidades;
  String toast = '';

  // Estados de pantalla (nunca se queda en blanco).
  bool cargando = false;
  bool cargandoDoctores = false;
  String? error;
  String? errorDoctores;

  String get nombreCompleto => '$nombre $apellidos'.trim();
  String get iniciales {
    final a = nombre.isEmpty ? '' : nombre[0];
    final b = apellidos.isEmpty ? '' : apellidos[0];
    final r = (a + b).toUpperCase();
    return r.isEmpty ? '?' : r;
  }

  // ─────────────────────── Arranque ───────────────────────
  /// Arranca en modo Firebase por defecto.
  ///
  /// ¿Por qué no se sondea la conexión? Porque sin sesión las reglas devuelven
  /// 403 y el navegador NO puede leer una respuesta de error sin cabeceras CORS:
  /// `fetch` lanza excepción y parecería «sin red» aunque sí la haya. Se usa el
  /// modo local explícitamente con `?modo=local`, y si el login falla por red
  /// el propio error lo dice con claridad.
  void iniciar() {
    live = true;
    notifyListeners();
  }

  // ─────────────────────── Login real ───────────────────────
  /// §5.1 — entra con correo/contraseña contra Firebase.
  /// Lanza [FirebaseError] con un mensaje en español si algo falla.
  Future<void> entrar(String correo, String clave) async {
    cargando = true;
    error = null;
    notifyListeners();

    try {
      final api = FirebaseApi.i;
      await api.signIn(correo, clave);

      final u = api.uid!;
      uid = u;
      email = (api.email ?? correo).trim();

      // Perfil real: es lo que hace que salga TU nombre y no el de otro.
      await _cargarPerfil();
      // Rol: admin > médico > paciente (§9.4), resolviendo la ficha del médico.
      await _resolverRol();

      logueado = true;
      cargando = false;
      notifyListeners();

      // Cargar en paralelo todo lo que necesita la sesión.
      await Future.wait([cargarDoctores(), recargarCitas()]);
    } on FirebaseError catch (e) {
      cargando = false;
      logueado = false;
      error = e.mensaje;
      notifyListeners();
      rethrow;
    } catch (e) {
      cargando = false;
      logueado = false;
      error = 'No se pudo conectar: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> _cargarPerfil() async {
    final api = FirebaseApi.i;
    nombre = '';
    apellidos = '';
    edad = 0;
    telefono = '';
    grupoSanguineo = '';
    aseguradora = '';
    alergias = '';
    doctorId = '';

    // 1) users/{uid} → nombre, rol, doctorId
    final perfil = await api.getDoc('users', uid);
    if (perfil != null) {
      final f = FirestoreMappers.usuario(perfil);
      final partes = FirestoreMappers.partir(f.fullName);
      nombre = partes.nombre;
      apellidos = partes.apellidos;
      telefono = f.phone;
      if (f.email.isNotEmpty) email = f.email;
      doctorId = f.doctorId;
      _rolDelPerfil = f.role;
    } else {
      _rolDelPerfil = '';
    }

    // 2) patients/{uid} → expediente (§3.5)
    final exp = await api.getDoc('patients', uid);
    if (exp != null) {
      final p = FirestoreMappers.paciente(exp);
      if (nombre.isEmpty) {
        final partes = FirestoreMappers.partir(p.fullName);
        nombre = partes.nombre;
        apellidos = partes.apellidos;
      }
      if (p.age > 0) edad = p.age;
      if (p.phone.isNotEmpty) telefono = p.phone;
      grupoSanguineo = p.bloodType;
      aseguradora = p.insurance;
      alergias = p.allergies;
    }

    // 3) Si el perfil venía vacío, el nombre se busca en la ficha del médico.
    if (nombre.isEmpty) {
      final docs = await api.list('doctors', limite: 200);
      for (final d in docs) {
        final em = '${d['email'] ?? ''}'.trim().toLowerCase();
        final uId = '${d['userId'] ?? ''}'.trim();
        if (em == email.toLowerCase() || uId == uid) {
          final doc = FirestoreMappers.doctor(d);
          final partes = FirestoreMappers.partir(doc.fullName);
          nombre = partes.nombre;
          apellidos = partes.apellidos;
          if (doc.phone.isNotEmpty) telefono = doc.phone;
          if (doc.age > 0) edad = doc.age;
          if (doctorId.isEmpty) doctorId = doc.id;
          if (_rolDelPerfil.isEmpty) _rolDelPerfil = 'doctor';
          break;
        }
      }
    }
  }

  String _rolDelPerfil = '';

  Future<void> _resolverRol() async {
    // 1) Administrador: es el rol mayor y nunca lo escribe la app.
    if (_rolDelPerfil == 'admin') {
      role = Role.admin;
      return;
    }

    // 2) ⚠️ BUG REAL CORREGIDO — «me registré como médico con el correo de mi
    //    ficha y mi rol dice paciente».
    //
    //    ANTES: `case 'patient': role = Role.patient; return;` cortaba aquí, así
    //    que NUNCA se buscaba la ficha de médico. El perfil casi siempre dice
    //    «patient» (el registro lo escribe así a propósito), de modo que el
    //    médico se quedaba como paciente para siempre aunque su ficha existiera.
    //
    //    AHORA: la ficha en `doctors` manda sobre el `role` del perfil.
    await _vincularFichaMedico();
    if (doctorId.isNotEmpty) {
      role = Role.doctor;
      return;
    }
    role = Role.patient;
  }

  /// Busca en `doctors` la ficha que corresponde a esta cuenta y **la reclama**.
  ///
  /// Reglas reales del proyecto, comprobadas en vivo contra
  /// `citas-medicas-e19ca`:
  ///
  ///   · `PATCH doctors/{id}` SIN `updateMask` ................ 403
  ///   · `PATCH doctors/{id}?updateMask=…` .................... 200
  ///   · `updateMask` sobre `email` .......................... 403 (solo el admin)
  ///   · `updateMask` sobre teléfono/edad/hospital/bio/tarifa/
  ///     `userId`/`fullName` ................................. 200
  ///   · `PATCH users/{uid}` con `role: "doctor"` ............. 403 **si no
  ///     existe una ficha con ese correo** y 200 **si existe**.
  ///
  /// De ahí las dos conclusiones que hacían falta:
  ///   a) El rol de médico se resuelve por la **ficha**, no por `users.role`.
  ///   b) El médico SÍ puede reclamar su ficha y rellenar los datos que le
  ///      faltan (teléfono, edad…) en cuanto la ficha existe con su correo.
  Future<void> _vincularFichaMedico() async {
    try {
      final docs = await FirebaseApi.i.list('doctors', limite: 200);
      Map<String, dynamic>? hallada;
      for (final d in docs) {
        final em = '${d['email'] ?? ''}'.trim().toLowerCase();
        final uId = '${d['userId'] ?? ''}'.trim();
        // Coincidencia fuerte primero: la ficha ya vinculada a mi uid.
        if (uId.isNotEmpty && uId == uid) {
          hallada = d;
          break;
        }
        if (hallada == null && em.isNotEmpty && em == email.toLowerCase()) {
          hallada = d;
        }
      }
      if (hallada == null) return;
      doctorId = '${hallada['id']}';

      // Datos que la ficha no tiene y la cuenta sí (p. ej. el teléfono que se
      // escribió al crear la cuenta). Se completan al reclamar.
      final completar = <String, dynamic>{};
      final telFicha = '${hallada['phone'] ?? ''}'.trim();
      if (telFicha.isEmpty && telefono.trim().isNotEmpty) {
        completar['phone'] = telefono.trim();
      }
      final edadFicha = hallada['age'];
      if ((edadFicha is int ? edadFicha : 0) <= 0 && edad > 0) {
        completar['age'] = edad;
      }

      // ¿Hace falta reclamarla? Solo si la ficha no está ya vinculada a mí.
      final yaVinculada = '${hallada['userId'] ?? ''}'.trim() == uid;
      if (!yaVinculada || completar.isNotEmpty) {
        final campos = <String, dynamic>{
          if (!yaVinculada) 'userId': uid,
          ...completar,
        };
        final ok = await _reclamarFicha(doctorId, campos);
        if (ok) {
          // El perfil se corrige en cuanto el servidor lo permite. Si no lo
          // permite, no pasa nada: el rol ya sale de la ficha.
          try {
            await FirebaseApi.i.patch('users', uid, {
              'role': 'doctor',
              'doctorId': doctorId,
            });
            _rolDelPerfil = 'doctor';
          } catch (_) {
            // 403 esperado si aún no hay ficha con este correo.
          }
          if (completar.isNotEmpty) {
            telefono = completar['phone'] as String? ?? telefono;
          }
        }
      }
    } catch (_) {
      // Sin ficha: se queda como paciente.
    }
  }

  /// Escribe en la ficha con `updateMask` explícita (obligatorio: sin ella
  /// Firestore devuelve 403 y además reemplazaría el documento entero).
  Future<bool> _reclamarFicha(String fichaId, Map<String, dynamic> campos) async {
    final limpios = <String, dynamic>{};
    campos.forEach((k, v) {
      if (v == null) return;
      if (v is String && v.trim().isEmpty) return; // §11.3
      limpios[k] = v;
    });
    if (limpios.isEmpty) return true;
    try {
      await FirebaseApi.i.patch('doctors', fichaId, limpios);
      return true;
    } on FirebaseError catch (e) {
      // 403: la ficha no es reclamable con esta cuenta. Se informa una vez.
      if (e.status == 403) {
        avisarConClave(
          'ficha-no-reclamada',
          'Encontramos tu ficha de médico, pero el servidor no nos dejó '
          'vincularla. Pide al administrador que la abra y vuelve a entrar.',
        );
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  // ─────────────────────── Lecturas ───────────────────────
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

  List<Appointment> get citasDelMedico =>
      citas.where((c) => c.doctorId == doctorId).toList();

  /// §11.6 — cifras del Perfil, contadas sobre lo que corresponde a cada rol.
  Resumen get resumenPerfil {
    if (role == Role.doctor) return contarCitas(citasDelMedico);
    return contarCitas(citas.where((c) => c.ownerId == uid).toList());
  }

  /// Recarga las citas desde Firestore con **una sola** `where` (§10.5).
  Future<void> recargarCitas() async {
    if (!live || !logueado) return;
    cargando = true;
    error = null;
    notifyListeners();
    try {
      final docs = role == Role.doctor
          ? await FirebaseApi.i.query(
              'appointments',
              campo: 'doctorId',
              valor: doctorId,
            )
          : await FirebaseApi.i.query(
              'appointments',
              campo: 'ownerId',
              valor: uid,
            );
      final lista = docs.map(FirestoreMappers.appointment).toList();
      citas
        ..clear()
        ..addAll(lista);
    } on FirebaseError catch (e) {
      error = 'No se pudieron cargar tus citas: ${e.mensaje}';
    } catch (e) {
      error = 'No se pudieron cargar tus citas: $e';
    } finally {
      cargando = false;
      notifyListeners();
    }
  }

  /// Médicos + especialidades desde Firestore.
  Future<void> cargarDoctores() async {
    if (!live) return;
    cargandoDoctores = true;
    errorDoctores = null;
    notifyListeners();
    try {
      final esp = await FirebaseApi.i.list('specialties');
      if (esp.isNotEmpty) {
        listaEspecialidades = esp.map(FirestoreMappers.specialty).toList();
      }
      final docs = await FirebaseApi.i.list('doctors');
      // Se mapea uno a uno: si un documento viene incompleto, NO tumba la lista.
      final lista = <Doctor>[];
      for (final d in docs) {
        try {
          lista.add(FirestoreMappers.doctor(d));
        } catch (e) {
          if (kDebugMode) debugPrint('Médico omitido ${d['id']}: $e');
        }
      }
      lista.sort(
        (a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
      );
      doctores = lista;
    } on FirebaseError catch (e) {
      errorDoctores = 'No se pudieron cargar los médicos: ${e.mensaje}';
    } catch (e) {
      errorDoctores = 'No se pudieron cargar los médicos: $e';
    } finally {
      cargandoDoctores = false;
      notifyListeners();
    }
  }

  // ─────────────────────── Acciones ───────────────────────
  void avisar(String m) {
    toast = m;
    notifyListeners();
    Future.delayed(const Duration(seconds: 4), () {
      if (toast == m) {
        toast = '';
        notifyListeners();
      }
    });
  }

  /// Igual que [avisar], pero **una sola vez por sesión y clave**.
  ///
  /// Sirve para los avisos que se producen en cada arranque de sesión (p. ej.
  /// «tu ficha no se pudo vincular»): sin esto el usuario vería el mismo
  /// mensaje cada vez que abriera la app, y dejaría de leerlo.
  final Set<String> _avisosDados = {};
  void avisarConClave(String clave, String m) {
    if (!_avisosDados.add(clave)) return;
    avisar(m);
  }

  /// §3.3 — crea la cita con los 11 campos y el MISMO esquema que Android.
  Future<Appointment?> agendar(
    Doctor d,
    String fecha,
    String hora,
    String motivo,
  ) async {
    final nueva = Appointment(
      id: '',
      ownerId: uid,
      doctorId: d.id,
      doctorName: d.fullName,
      specialtyName: d.specialtyName,
      patientName: nombreCompleto.isEmpty ? 'Paciente' : nombreCompleto,
      patientAge: edad,
      date: fecha,
      time: hora,
      status: Status.confirmed,
      reason: motivo.trim(),
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );

    if (!live) {
      final creada = Appointment(
        id: 'c${DateTime.now().microsecondsSinceEpoch}',
        ownerId: nueva.ownerId,
        doctorId: nueva.doctorId,
        doctorName: nueva.doctorName,
        specialtyName: nueva.specialtyName,
        patientName: nueva.patientName,
        patientAge: nueva.patientAge,
        date: nueva.date,
        time: nueva.time,
        status: nueva.status,
        reason: nueva.reason,
        createdAt: nueva.createdAt,
      );
      citas.add(creada);
      avisar('¡Cita agendada correctamente!');
      notifyListeners();
      return creada;
    }

    cargando = true;
    notifyListeners();
    try {
      final id = await FirebaseApi.i.addDoc('appointments', {
        'ownerId': nueva.ownerId,
        'doctorId': nueva.doctorId,
        'doctorName': nueva.doctorName,
        'specialtyName': nueva.specialtyName,
        'patientName': nueva.patientName,
        'patientAge': nueva.patientAge,
        'date': nueva.date, // §11.5 texto yyyy-MM-dd
        'time': nueva.time,
        'status': 'Confirmed', // literal que escribe Android
        'reason': nueva.reason,
        'createdAt': nueva.createdAt, // §11.6 milisegundos
      });
      final guardada = Appointment(
        id: id,
        ownerId: nueva.ownerId,
        doctorId: nueva.doctorId,
        doctorName: nueva.doctorName,
        specialtyName: nueva.specialtyName,
        patientName: nueva.patientName,
        patientAge: nueva.patientAge,
        date: nueva.date,
        time: nueva.time,
        status: nueva.status,
        reason: nueva.reason,
        createdAt: nueva.createdAt,
      );
      citas.add(guardada);
      avisar('Cita guardada en Firebase');
      return guardada;
    } on FirebaseError catch (e) {
      error = 'No se pudo guardar la cita: ${e.mensaje}';
      avisar(error!);
      return null;
    } catch (e) {
      error = 'No se pudo guardar la cita: $e';
      avisar(error!);
      return null;
    } finally {
      cargando = false;
      notifyListeners();
    }
  }

  Future<void> cancelar(String id) async {
    final i = citas.indexWhere((c) => c.id == id);
    if (i < 0) return;
    if (!citas[i].sePuedeCancelar) {
      avisar('Esta cita ya no se puede cancelar');
      return;
    }
    if (!live) {
      citas[i] = citas[i].copyWith(status: Status.cancelled);
      avisar('Cita cancelada');
      notifyListeners();
      return;
    }
    cargando = true;
    notifyListeners();
    try {
      // §11.2 — PATCH con updateMask; solo el campo que cambia.
      await FirebaseApi.i.patch('appointments', id, {'status': 'Cancelled'});
      citas[i] = citas[i].copyWith(status: Status.cancelled);
      avisar('Cita cancelada en Firebase');
    } on FirebaseError catch (e) {
      avisar('No se pudo cancelar: ${e.mensaje}');
    } catch (e) {
      avisar('No se pudo cancelar: $e');
    } finally {
      cargando = false;
      notifyListeners();
    }
  }

  /// Espejo exacto de UpdateAppointmentStatusUseCase (§11.4):
  ///   1) la FECHA de la cita debe ser hoy o anterior (nunca una futura)
  ///   2) la cita debe seguir ABIERTA (confirmed | pending | noShow)
  Future<void> cerrar(String id, Status nuevo) async {
    final i = citas.indexWhere((c) => c.id == id);
    if (i < 0) return;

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

    if (!live) {
      citas[i] = cita.copyWith(status: nuevo);
      avisar(
        nuevo == Status.attended
            ? 'Cita marcada como atendida'
            : 'Registrado: no acudió',
      );
      notifyListeners();
      return;
    }

    cargando = true;
    notifyListeners();
    try {
      await FirebaseApi.i.patch('appointments', id, {'status': nuevo.raw});
      citas[i] = cita.copyWith(status: nuevo);
      avisar(
        nuevo == Status.attended
            ? 'Atendida y guardada'
            : 'Guardado: no acudió',
      );
    } on FirebaseError catch (e) {
      avisar('No se pudo actualizar: ${e.mensaje}');
    } catch (e) {
      avisar('No se pudo actualizar: $e');
    } finally {
      cargando = false;
      notifyListeners();
    }
  }

  /// §6.6 — alta de médico. Escribe en `doctors` con el id que usa Android:
  /// `doc_` + correo con `@` y `.` sustituidos por `_`.
  Future<bool> registrarMedico(
    String nom,
    String correo,
    Specialty esp,
    String hospital,
    int ed,
    int exp,
    double tarifa,
    String bio,
  ) async {
    final limpio = correo.trim().toLowerCase();
    final id = 'doc_${limpio.replaceAll('@', '_').replaceAll('.', '_')}';

    if (!live) {
      doctores.insert(
        0,
        Doctor(
          id: id,
          fullName: nom.trim(),
          specialtyId: esp.id,
          specialtyName: esp.name,
          bio: bio.trim(),
          rating: 0,
          years: exp,
          age: ed,
          fee: tarifa,
          hospital: hospital.trim(),
          email: limpio,
        ),
      );
      avisar('Médico registrado. Ya puede entrar con $limpio');
      notifyListeners();
      return true;
    }

    cargando = true;
    notifyListeners();
    try {
      await FirebaseApi.i.setDoc('doctors', id, {
        'fullName': nom.trim(),
        'specialtyId': esp.id,
        'specialtyName': esp.name,
        'bio': bio.trim(),
        'rating': 0.0,
        'yearsExperience': exp,
        'age': ed,
        'consultationFee': tarifa,
        'hospital': hospital.trim(),
        'email': limpio,
        'phone': '',
        'userId': '',
        'photoUrl': '',
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      });
      avisar('Médico guardado en Firebase. Ya puede entrar con $limpio');
      await cargarDoctores();
      return true;
    } on FirebaseError catch (e) {
      error = 'No se pudo registrar al médico: ${e.mensaje}';
      avisar(error!);
      return false;
    } catch (e) {
      error = 'No se pudo registrar al médico: $e';
      avisar(error!);
      return false;
    } finally {
      cargando = false;
      notifyListeners();
    }
  }

  // ─────────────────────── Registro de paciente ───────────────────────
  /// §1 paso 1 — crea la cuenta en Firebase **y su expediente**.
  /// El error típico era crear solo la cuenta: al no pedir los datos en el
  /// login, `patients/{uid}` nunca se creaba y el paciente salía sin nombre.
  Future<bool> registrar(
    String nom,
    String apes,
    String correo,
    int ed,
    String clave, {
    String telefono = '',
    String bloodType = '',
    String insurance = '',
    String allergies = '',
    Role rolElegido = Role.patient,
  }) async {
    final completo = '$nom $apes'.trim().replaceAll(RegExp(r'\s+'), ' ');

    if (!live) {
      role = Role.patient;
      logueado = true;
      nombre = nom.trim().isEmpty ? 'Paciente' : nom.trim();
      apellidos = apes.trim();
      email = correo.trim().isEmpty ? 'nuevo@example.com' : correo.trim();
      edad = ed;
      this.telefono = telefono.trim();
      grupoSanguineo = bloodType.trim();
      aseguradora = insurance.trim();
      alergias = allergies.trim();
      uid = 'uid_${DateTime.now().millisecondsSinceEpoch}';
      doctorId = '';
      avisar('Cuenta creada (modo local)');
      notifyListeners();
      return true;
    }

    cargando = true;
    error = null;
    notifyListeners();
    try {
      // 1) Cuenta en Firebase Authentication.
      await FirebaseApi.i.signUp(correo.trim(), clave);
      final u = FirebaseApi.i.uid!;
      uid = u;
      email = correo.trim().toLowerCase();
      nombre = nom.trim();
      apellidos = apes.trim();
      edad = ed;
      this.telefono = telefono.trim();
      grupoSanguineo = bloodType.trim();
      aseguradora = insurance.trim();
      alergias = allergies.trim();
      role = Role.patient;
      doctorId = '';

      // 2) Perfil: users/{uid}.
      //
      // ⚠️ `role` va SIEMPRE como «patient». Las reglas del proyecto no dejan
      // que una cuenta nueva se auto-otorgue el rol de médico: probado en vivo,
      // un POST/PATCH con role="doctor" devuelve 403 PERMISSION_DENIED. El rol
      // real se resuelve al iniciar sesión (`_resolverRol`), que busca la ficha
      // en `doctors` por correo o por `userId`: en cuanto el administrador da
      // de alta la ficha con este correo, la cuenta entra como médico.
      await FirebaseApi.i.setDoc('users', u, {
        'fullName': completo,
        'email': email,
        'role': 'patient',
        'createdAt': DateTime.now().millisecondsSinceEpoch,
        if (telefono.trim().isNotEmpty) 'phone': telefono.trim(),
      });

      // 3) Expediente: patients/{uid} — aquí van los datos clínicos.
      //    Se crea también para quien pidió ser médico: mientras el
      //    administrador no abra su ficha, la cuenta sigue siendo utilizable.
      await FirebaseApi.i.setDoc('patients', u, {
        'fullName': completo,
        'email': email,
        if (ed > 0) 'age': ed,
        if (telefono.trim().isNotEmpty) 'phone': telefono.trim(),
        if (bloodType.trim().isNotEmpty) 'bloodType': bloodType.trim(),
        if (insurance.trim().isNotEmpty) 'insurance': insurance.trim(),
        if (allergies.trim().isNotEmpty) 'allergies': allergies.trim(),
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      });

      logueado = true;

      // 4) Resolución de rol + relleno de la ficha.
      //
      // Aquí es donde sirve el correo que el administrador escribió al dar de
      // alta al médico: si existe una ficha con ESTE correo, se reclama, se
      // completa con los datos del formulario (teléfono, edad) y la cuenta pasa
      // a ser de médico. Antes se salía sin mirar la ficha y el médico se
      // quedaba como paciente.
      await _vincularFichaMedico();
      if (doctorId.isNotEmpty) {
        role = Role.doctor;
        avisar(
          'Encontramos tu ficha de médico: ya está vinculada a tu cuenta y '
          'guardamos los datos que nos diste',
        );
      } else {
        role = Role.patient;
        if (rolElegido == Role.doctor) {
          avisar(
            'Cuenta creada. Falta que el administrador dé de alta tu ficha de '
            'médico con este mismo correo',
          );
        } else {
          avisar('Cuenta creada. Ya puedes agendar tu primera cita');
        }
      }
      await Future.wait([cargarDoctores(), recargarCitas()]);
      return true;
    } on FirebaseError catch (e) {
      cargando = false;
      error = e.mensaje;
      notifyListeners();
      return false;
    } catch (e) {
      cargando = false;
      error = 'No se pudo crear la cuenta: $e';
      notifyListeners();
      return false;
    }
  }

  void salir() {
    FirebaseApi.i.cerrarSesion();
    logueado = false;
    uid = '';
    nombre = '';
    apellidos = '';
    email = '';
    edad = 0;
    telefono = '';
    grupoSanguineo = '';
    aseguradora = '';
    alergias = '';
    doctorId = '';
    citas.clear();
    toast = 'Sesión cerrada';
    notifyListeners();
  }

  // ─────────────────────── Modo local (sin Firestore) ───────────────────────
  /// §8 — datos de ejemplo con ownerId DISTINTOS (el bug original era uno solo).
  void seed() {
    final hoy = DateISO.hoy();
    final ayer = DateISO.addDays(hoy, -1);
    final manana = DateISO.addDays(hoy, 1);
    citas
      ..clear()
      ..addAll([
        Appointment(
          id: 'c1',
          ownerId: 'uid_sofia_demo',
          doctorId: 'doc_02',
          doctorName: 'María González',
          specialtyName: 'Pediatría',
          patientName: 'Sofía Campos',
          patientAge: 34,
          date: ayer,
          time: '16:00',
          status: Status.cancelled,
          reason: 'Revisión',
        ),
        Appointment(
          id: 'c2',
          ownerId: 'uid_sofia_demo',
          doctorId: 'doc_02',
          doctorName: 'María González',
          specialtyName: 'Pediatría',
          patientName: 'Sofía Campos',
          patientAge: 34,
          date: manana,
          time: '16:00',
          status: Status.confirmed,
          reason: 'Control',
        ),
        Appointment(
          id: 'c3',
          ownerId: 'uid_paciente_demo',
          doctorId: 'doc_02',
          doctorName: 'María González',
          specialtyName: 'Pediatría',
          patientName: 'Laura Jiménez',
          patientAge: 34,
          date: hoy,
          time: '09:00',
          status: Status.confirmed,
          reason: 'Dolor de cabeza',
        ),
        Appointment(
          id: 'c4',
          ownerId: 'uid_andres_demo',
          doctorId: 'doc_02',
          doctorName: 'María González',
          specialtyName: 'Pediatría',
          patientName: 'Andrés Molina',
          patientAge: 47,
          date: hoy,
          time: '10:00',
          status: Status.attended,
        ),
        Appointment(
          id: 'c5',
          ownerId: 'uid_paciente_demo',
          doctorId: 'doc_01',
          doctorName: 'Carlos Ramírez',
          specialtyName: 'Cardiología',
          patientName: 'Laura Jiménez',
          patientAge: 34,
          date: hoy,
          time: '12:00',
          status: Status.noShow,
        ),
        Appointment(
          id: 'c6',
          ownerId: 'uid_paciente_demo',
          doctorId: 'doc_01',
          doctorName: 'Carlos Ramírez',
          specialtyName: 'Cardiología',
          patientName: 'Laura Jiménez',
          patientAge: 34,
          date: manana,
          time: '10:00',
          status: Status.confirmed,
          reason: 'Chequeo',
        ),
        Appointment(
          id: 'c7',
          ownerId: 'uid_carmen_demo',
          doctorId: 'doc_01',
          doctorName: 'Carlos Ramírez',
          specialtyName: 'Cardiología',
          patientName: 'Carmen Delgado',
          patientAge: 29,
          date: manana,
          time: '11:00',
          status: Status.confirmed,
          reason: 'Control',
        ),
      ]);
    doctores = doctoresDemo();
  }

  /// Cambio rápido de rol desde la barra del simulador (solo modo local).
  void entrarComo(Role r) {
    if (live) {
      avisar('En modo Firebase se entra con el correo y la contraseña reales');
      return;
    }
    role = r;
    logueado = true;
    if (r == Role.doctor) {
      nombre = 'María';
      apellidos = 'González';
      email = 'medico.demo02@example.com';
      uid = 'alpg2mHdixT481hWSM15aD50YGq1';
      doctorId = 'doc_02';
      edad = 44;
    } else if (r == Role.admin) {
      nombre = 'Admin';
      apellidos = 'Demo';
      email = 'admin.demo01@example.com';
      uid = 'uid_admin_demo';
      doctorId = '';
      edad = 40;
    } else {
      nombre = 'Laura';
      apellidos = 'Jiménez';
      email = 'paciente.demo01@example.com';
      uid = 'uid_paciente_demo';
      doctorId = '';
      edad = 34;
    }
    notifyListeners();
  }
}
