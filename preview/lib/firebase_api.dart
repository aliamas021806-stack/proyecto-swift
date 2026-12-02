// preview/lib/firebase_api.dart
//
// Cliente REST de Firebase para el SIMULADOR de escritorio.
//
// Es un espejo exacto de lo que hace el proyecto iOS en
//    Sources/CitasMedicasCore/Data/Remote/Firestore/FirestoreRestService.swift
//    Sources/CitasMedicasCore/Data/Remote/Auth/IdentityToolkitService.swift
//
// Reglas que se respetan aquí y que son las mismas de la app:
//   §11.1  runQuery cuelga de la BASE, no de una colección
//   §11.2  todo PATCH lleva `updateMask.fieldPaths`
//   §11.3  un valor vacío NUNCA sobrescribe uno existente
//   §11.5  las fechas viajan como texto `yyyy-MM-dd`
//   §11.6  `createdAt` en milisegundos (lo que escribe Android)
//
// Sin SDK: solo `package:http`. Nada de FirebaseFirestore ni FirebaseAuth.

import 'dart:convert';
import 'package:http/http.dart' as http;

// ─────────────────────────── Configuración ───────────────────────────
class FirebaseApi {
  FirebaseApi._();
  static final FirebaseApi i = FirebaseApi._();

  // Las mismas credenciales que CitasMedicas/FirebaseCredentials.plist
  static const String projectId = 'citas-medicas-e19ca';
  static const String apiKey = 'AIzaSyC3Anw64HP3tf2tWGy_-YSPujTpl-JtxFY';
  static const String databaseId = '(default)';

  /// `(default)` es el nombre canónico de la base por defecto (§11.1).
  static String get _db =>
      databaseId.trim().isEmpty ? '(default)' : databaseId.trim();

  static String get _base =>
      'https://firestore.googleapis.com/v1/projects/$projectId/databases/$_db/documents';

  /// La consulta cuelga de la **base**, no de una colección (§11.1).
  static String get _queryUrl =>
      'https://firestore.googleapis.com/v1/projects/$projectId/databases/$_db/documents:runQuery';

  /// Sondeo de conectividad: basta con que el proyecto conteste.
  static String get pingUrl => _base;

  // ─────────────────────── Sesión ───────────────────────
  String? idToken;
  String? refreshToken;
  String? uid;
  String? email;
  DateTime? _expira;

  bool get haySesion => (idToken ?? '').isNotEmpty;
  bool get _caducado =>
      _expira != null &&
      DateTime.now().isAfter(_expira!.subtract(const Duration(minutes: 2)));

  Future<String?> _token() async {
    if (!haySesion) return null;
    if (_caducado && (refreshToken ?? '').isNotEmpty) {
      await _refrescar();
    }
    return idToken;
  }

  Future<void> _refrescar() async {
    try {
      final r = await http.post(
        Uri.parse('https://securetoken.googleapis.com/v1/token?key=$apiKey'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'grant_type': 'refresh_token',
          'refresh_token': refreshToken ?? '',
        },
      );
      if (r.statusCode != 200) return;
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      idToken = j['id_token'] as String?;
      refreshToken = j['refresh_token'] as String?;
      final s = int.tryParse('${j['expires_in'] ?? '3600'}') ?? 3600;
      _expira = DateTime.now().add(Duration(seconds: s));
    } catch (_) {
      // Si falla, se sigue con el token viejo y Firestore dirá 403.
    }
  }

  // ─────────────────────── Errores legibles ───────────────────────
  static String mensajeDe(String cuerpo, int status) {
    try {
      final j = jsonDecode(cuerpo);
      if (j is Map) {
        final e = j['error'];
        if (e is Map && e['message'] != null) return '${e['message']}';
        if (e is String) return e;
      }
    } catch (_) {}
    if (status == 401) return 'Sesión no válida o caducada.';
    if (status == 403) {
      // Traducción del error crudo de Firestore. Aparecía en pantalla como
      // «Missing or insufficient permissions» (texto en inglés, sin explicar
      // nada). Ahora dice qué pasó y qué hacer.
      return 'El servidor no permite esta operación con tu cuenta. '
          'Suele pasar si la sesión caducó: cierra sesión y vuelve a entrar. '
          'Si sigue igual, avisa al administrador.';
    }
    if (status == 404) return 'No encontrado.';
    return 'Error HTTP $status.';
  }

  // ─────────────────────── Login / registro ───────────────────────
  /// §5.1 — `accounts:signInWithPassword`.
  Future<Map<String, dynamic>> signIn(String correo, String clave) async {
    final r = await http.post(
      Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$apiKey',
      ),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': correo.trim(),
        'password': clave,
        'returnSecureToken': true,
      }),
    );
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    if (r.statusCode != 200) {
      final msg = mensajeDe(r.body, r.statusCode);
      throw FirebaseError(_traducirAuth(msg));
    }
    idToken = j['idToken'] as String?;
    refreshToken = j['refreshToken'] as String?;
    uid = j['localId'] as String?;
    email = (j['email'] as String?) ?? correo.trim();
    final s = int.tryParse('${j['expiresIn'] ?? '3600'}') ?? 3600;
    _expira = DateTime.now().add(Duration(seconds: s));
    return j;
  }

  /// §5.2 — `accounts:signUp` (solo pacientes desde la app).
  Future<Map<String, dynamic>> signUp(String correo, String clave) async {
    final r = await http.post(
      Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=$apiKey',
      ),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': correo.trim(),
        'password': clave,
        'returnSecureToken': true,
      }),
    );
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    if (r.statusCode != 200) {
      throw FirebaseError(_traducirAuth(mensajeDe(r.body, r.statusCode)));
    }
    idToken = j['idToken'] as String?;
    refreshToken = j['refreshToken'] as String?;
    uid = j['localId'] as String?;
    email = (j['email'] as String?) ?? correo.trim();
    final s = int.tryParse('${j['expiresIn'] ?? '3600'}') ?? 3600;
    _expira = DateTime.now().add(Duration(seconds: s));
    return j;
  }

  static String _traducirAuth(String crudo) {
    final m = crudo.toUpperCase();
    if (m.contains('EMAIL_NOT_FOUND')) {
      return 'No existe ninguna cuenta con ese correo.';
    }
    if (m.contains('INVALID_PASSWORD') ||
        m.contains('INVALID_LOGIN_CREDENTIALS')) {
      return 'La contraseña no es correcta.';
    }
    if (m.contains('INVALID_EMAIL')) {
      return 'El correo no tiene un formato válido.';
    }
    if (m.contains('USER_DISABLED')) return 'Esta cuenta está deshabilitada.';
    if (m.contains('EMAIL_EXISTS')) {
      // Se explica qué pasó de verdad: el intento anterior SÍ creó la cuenta en
      // Authentication (aunque luego fallara al escribir el perfil), así que
      // ahora hay que entrar con esa misma contraseña, no volver a registrarse.
      return 'Ya existe una cuenta con ese correo. Si ya la creaste antes, '
          'pulsa «Inicia sesión» con la misma contraseña.';
    }
    if (m.contains('WEAK_PASSWORD')) {
      return 'La contraseña es demasiado débil (mínimo 6).';
    }
    if (m.contains('TOO_MANY_ATTEMPTS')) {
      return 'Demasiados intentos. Espera un momento.';
    }
    return crudo;
  }

  void cerrarSesion() {
    idToken = null;
    refreshToken = null;
    uid = null;
    email = null;
    _expira = null;
  }

  // ─────────────────────── Lectura ───────────────────────
  Future<Map<String, String>> _headers() async {
    final t = await _token();
    return {
      'Content-Type': 'application/json',
      if (t != null) 'Authorization': 'Bearer $t',
    };
  }

  /// Lee un documento concreto. Devuelve `null` si no existe (404).
  Future<Map<String, dynamic>?> getDoc(String coleccion, String id) async {
    final h = await _headers();
    final r = await http.get(
      Uri.parse('$_base/$coleccion/${Uri.encodeComponent(id)}'),
      headers: h,
    );
    if (r.statusCode == 404) return null;
    if (r.statusCode != 200) {
      throw FirebaseError(
        mensajeDe(r.body, r.statusCode),
        status: r.statusCode,
      );
    }
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    return _plano(j);
  }

  /// `runQuery` sin filtro, con límite. Ojo: para colecciones con reglas por
  /// usuario esto da 403; se usa solo en `doctors`/`specialties`.
  Future<List<Map<String, dynamic>>> list(
    String coleccion, {
    int limite = 100,
  }) async {
    return _runQuery(
      coleccion,
      filtroCampo: null,
      filtroValor: null,
      limite: limite,
    );
  }

  /// §11.1 + §10.5 — **un solo** `where`, sin `orderBy` (evita índices).
  Future<List<Map<String, dynamic>>> query(
    String coleccion, {
    required String campo,
    required String valor,
    int limite = 100,
  }) async {
    return _runQuery(
      coleccion,
      filtroCampo: campo,
      filtroValor: valor,
      limite: limite,
    );
  }

  Future<List<Map<String, dynamic>>> _runQuery(
    String coleccion, {
    String? filtroCampo,
    String? filtroValor,
    required int limite,
  }) async {
    final h = await _headers();
    final sq = <String, dynamic>{
      'from': [
        {'collectionId': coleccion},
      ],
      'limit': limite,
    };
    if (filtroCampo != null && filtroValor != null) {
      // ⚠️ La forma `oneof` de QueryFilter exige envolver en `fieldFilter`.
      // Si se manda `{"field":...}` directamente, Firestore responde 400 y
      // una lista vacía disfrazada de «no hay datos» (bug real corregido).
      sq['where'] = {
        'fieldFilter': {
          'field': {'fieldPath': filtroCampo},
          'op': 'EQUAL',
          'value': {'stringValue': filtroValor},
        },
      };
    }

    final r = await http.post(
      Uri.parse(_queryUrl),
      headers: h,
      body: jsonEncode({'structuredQuery': sq}),
    );

    if (r.statusCode == 404) return [];
    if (r.statusCode != 200) {
      throw FirebaseError(
        mensajeDe(r.body, r.statusCode),
        status: r.statusCode,
      );
    }

    final lista = jsonDecode(r.body) as List<dynamic>;
    final out = <Map<String, dynamic>>[];
    for (final e in lista) {
      if (e is Map && e['document'] is Map) {
        out.add(_plano(e['document'] as Map<String, dynamic>));
      }
    }
    return out;
  }

  // ─────────────────────── Escritura ───────────────────────
  /// Crea o **reemplaza** un documento con un id conocido.
  Future<void> setDoc(
    String coleccion,
    String id,
    Map<String, dynamic> campos,
  ) async {
    // ⚠️ BUG REAL CORREGIDO — «no se crea nada en patients / users».
    // Las reglas del proyecto dan **403 en PATCH cuando el documento todavía no
    // existe** (no 404) y **403 en POST cuando ya existe**. Comprobado contra
    // `citas-medicas-e19ca` con una cuenta recién creada:
    //
    //     POST  users/{uid} → 200   |  PATCH users/{uid} → 403
    //     GET   users/{uid} → 200   |  PATCH users/{uid} → 200 (ya existe)
    //
    // Por eso aquí se intenta crear con POST y, si falla, se hace PATCH (que
    // funciona porque el documento ya existe). Antes se hacía solo PATCH y el
    // expediente del paciente nunca llegaba a crearse.
    final h = await _headers();
    final cuerpo = jsonEncode({'fields': _aFirestore(campos)});

    final crear = await http.post(
      Uri.parse('$_base/$coleccion?documentId=${Uri.encodeComponent(id)}'),
      headers: h,
      body: cuerpo,
    );
    if (crear.statusCode == 200) return;

    // Ya existía (403/409): se actualiza solo lo que cambia.
    final mascara = campos.keys
        .where((k) {
          final v = campos[k];
          if (v == null) return false;
          if (v is String && v.trim().isEmpty) return false; // §11.3
          return true;
        })
        .map((k) => 'updateMask.fieldPaths=$k')
        .join('&');
    if (mascara.isEmpty) return;

    final r = await http.patch(
      Uri.parse('$_base/$coleccion/${Uri.encodeComponent(id)}?$mascara'),
      headers: h,
      body: cuerpo,
    );
    if (r.statusCode != 200) {
      // Se informa del fallo del POST (más significativo) que del PATCH.
      throw FirebaseError(
        mensajeDe(crear.body, crear.statusCode),
        status: crear.statusCode,
      );
    }
  }

  /// Deja que Firestore asigne el id.
  Future<String> addDoc(String coleccion, Map<String, dynamic> campos) async {
    final h = await _headers();
    final r = await http.post(
      Uri.parse('$_base/$coleccion'),
      headers: h,
      body: jsonEncode({'fields': _aFirestore(campos)}),
    );
    if (r.statusCode != 200) {
      throw FirebaseError(
        mensajeDe(r.body, r.statusCode),
        status: r.statusCode,
      );
    }
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    return '${j['name']}'.split('/').last;
  }

  /// §11.2 + §11.3 — solo los campos presentes, y nunca un vacío encima de algo.
  Future<void> patch(
    String coleccion,
    String id,
    Map<String, dynamic> campos,
  ) async {
    final limpios = <String, dynamic>{};
    campos.forEach((k, v) {
      if (v == null) return;
      if (v is String && v.trim().isEmpty) return; // §11.3
      limpios[k] = v;
    });
    if (limpios.isEmpty) return;
    final h = await _headers();
    final mask = limpios.keys.map((k) => 'updateMask.fieldPaths=$k').join('&');
    final r = await http.patch(
      Uri.parse('$_base/$coleccion/${Uri.encodeComponent(id)}?$mask'),
      headers: h,
      body: jsonEncode({'fields': _aFirestore(limpios)}),
    );
    if (r.statusCode != 200) {
      throw FirebaseError(
        mensajeDe(r.body, r.statusCode),
        status: r.statusCode,
      );
    }
  }

  Future<void> deleteDoc(String coleccion, String id) async {
    final h = await _headers();
    final r = await http.delete(
      Uri.parse('$_base/$coleccion/${Uri.encodeComponent(id)}'),
      headers: h,
    );
    if (r.statusCode != 200) {
      throw FirebaseError(
        mensajeDe(r.body, r.statusCode),
        status: r.statusCode,
      );
    }
  }

  // ─────────────────────── Conversión de tipos ───────────────────────
  /// Firestore REST ➜ mapa normal de Dart.
  Map<String, dynamic> _plano(Map<String, dynamic> doc) {
    final nombre = '${doc['name'] ?? ''}';
    final campos = (doc['fields'] as Map?)?.cast<String, dynamic>() ?? {};
    final out = <String, dynamic>{'id': nombre.split('/').last};
    campos.forEach((k, v) {
      if (v is! Map) return;
      if (v.containsKey('stringValue')) {
        out[k] = v['stringValue'];
      } else if (v.containsKey('integerValue')) {
        out[k] = int.tryParse('${v['integerValue']}') ?? 0;
      } else if (v.containsKey('doubleValue')) {
        out[k] = (v['doubleValue'] as num).toDouble();
      } else if (v.containsKey('booleanValue')) {
        out[k] = v['booleanValue'] == true;
      } else if (v.containsKey('timestampValue')) {
        out[k] = v['timestampValue'];
      } else if (v.containsKey('nullValue')) {
        out[k] = null;
      } else if (v.containsKey('arrayValue')) {
        final vals = (v['arrayValue'] as Map)['values'] as List? ?? [];
        out[k] = vals;
      }
    });
    return out;
  }

  /// Mapa de Dart ➜ `fields` de Firestore.
  Map<String, dynamic> _aFirestore(Map<String, dynamic> campos) {
    final out = <String, dynamic>{};
    campos.forEach((k, v) {
      if (v == null) {
        out[k] = {'nullValue': null};
      } else if (v is String) {
        out[k] = {'stringValue': v};
      } else if (v is int) {
        out[k] = {'integerValue': '$v'};
      } else if (v is double) {
        out[k] = {'doubleValue': v};
      } else if (v is bool) {
        out[k] = {'booleanValue': v};
      } else if (v is DateTime) {
        out[k] = {'timestampValue': v.toUtc().toIso8601String()};
      } else {
        out[k] = {'stringValue': '$v'};
      }
    });
    return out;
  }
}

class FirebaseError implements Exception {
  final String mensaje;
  final int? status;
  FirebaseError(this.mensaje, {this.status});
  @override
  String toString() => mensaje;
}
