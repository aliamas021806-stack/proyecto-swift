// preview/lib/screens.dart
// PANTALLAS de la preview — espejo fiel del proyecto iOS Swift.
// Sirve para probar en la laptop (sin Mac) las pantallas y las 7 reglas críticas.
// La app real es la de CitasMedicas/ (SwiftUI + SwiftData + REST puro).

import 'dart:async';

import 'package:flutter/material.dart';
import 'core.dart';
import 'demo_state.dart';

// ─────────────────────────── Raíz: TabView por rol (§6.8) ───────────────────────────
class ToastBubble extends StatelessWidget {
  final String message;
  const ToastBubble(this.message, {super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: P.textPrimary.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: const TextStyle(color: Colors.white, fontSize: 14),
      ),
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
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.32,
          fontWeight: FontWeight.bold,
        ),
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
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        status.label(isFuture: isFuture),
        style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w500),
      ),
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
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.08),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    padding: pad ?? const EdgeInsets.all(16),
    child: child,
  ),
);

/// Acepta también funciones `async` (por eso `Future<void> Function()` y no
/// `VoidCallback`, que no admite cuerpos `async`).
Widget _boton(
  String t,
  FutureOr<void> Function() f, {
  bool primary = true,
  bool enabled = true,
}) => SizedBox(
  height: 52,
  width: double.infinity,
  child: FilledButton(
    onPressed: enabled ? () => f() : null,
    style: FilledButton.styleFrom(
      backgroundColor: primary ? P.primary : P.surface,
      foregroundColor: primary ? Colors.white : P.primary,
      disabledBackgroundColor: P.primary.withValues(alpha: 0.4),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: primary
            ? BorderSide.none
            : const BorderSide(color: P.primary, width: 1.4),
      ),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
    ),
    child: Text(t),
  ),
);

Widget _campo(
  String label,
  TextEditingController c, {
  bool obscure = false,
  TextInputType? kb,
}) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        color: P.textSecondary,
        fontWeight: FontWeight.w500,
      ),
    ),
    const SizedBox(height: 6),
    TextField(
      controller: c,
      obscureText: obscure,
      keyboardType: kb,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: P.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: P.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: P.primary),
        ),
      ),
    ),
    const SizedBox(height: 12),
  ],
);

// ─────────────────────────── §6.1 Login ───────────────────────────
class LoginView extends StatefulWidget {
  const LoginView({super.key, this.rolDeRegistro});

  /// Si no es null, se abre directamente en modo «Crear cuenta» con ese rol
  /// ya marcado (enlace `?registro=paciente|medico`).
  final Role? rolDeRegistro;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final email = TextEditingController();
  final pass = TextEditingController();

  // Campos del registro (§1 paso 1). El login NO pide estos datos.
  final nombre = TextEditingController();
  final apellidos = TextEditingController();
  final edad = TextEditingController();
  final telefono = TextEditingController();
  final sanguineo = TextEditingController();
  final aseguradora = TextEditingController();
  final alergias = TextEditingController();

  bool esRegistro = false;
  /// §6.6 — rol que declara el usuario al darse de alta.
  Role rolElegido = Role.patient;
  bool get esRolMedico => rolElegido == Role.doctor;
  String? error;
  String? aviso;
  bool cargando = false;

  @override
  void initState() {
    super.initState();
    // Enlace directo `?registro=paciente|medico`.
    if (widget.rolDeRegistro != null) {
      esRegistro = true;
      rolElegido = widget.rolDeRegistro!;
    }
  }

  void _cambiarModo() {
    setState(() {
      esRegistro = !esRegistro;
      error = null;
      aviso = null;
    });
  }

  /// Chip de selección de rol del formulario de registro.
  Widget _chipRol(String texto, IconData icono, Role rol) {
    final sel = rolElegido == rol;
    return InkWell(
      onTap: cargando
          ? null
          : () => setState(() {
                rolElegido = rol;
                error = null;
              }),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: sel ? P.primary : P.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: sel ? P.primary : P.divider),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icono, size: 15, color: sel ? Colors.white : P.textPrimary),
            const SizedBox(width: 6),
            Text(
              texto,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: sel ? Colors.white : P.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _enviar() async {
    setState(() {
      error = null;
      aviso = null;
    });

    final e = email.text.trim().toLowerCase();

    // ── Validación local (misma que AuthValidator de Swift) ──
    if (!e.contains('@') || !e.split('@').last.contains('.')) {
      setState(() => error = 'El correo no tiene un formato válido');
      return;
    }
    if (pass.text.length < 6) {
      setState(() => error = 'La contraseña debe tener al menos 6 caracteres');
      return;
    }
    if (esRegistro) {
      if (nombre.text.trim().length < 2) {
        setState(() => error = 'Escribe tu nombre');
        return;
      }
      if (apellidos.text.trim().length < 2) {
        setState(() => error = 'Escribe tus apellidos');
        return;
      }
      if ((int.tryParse(edad.text.trim()) ?? 0) <= 0) {
        setState(() => error = 'La edad debe ser un número mayor que 0');
        return;
      }
    }

    setState(() => cargando = true);
    try {
      if (esRegistro) {
        // Crea la cuenta Y su expediente: users/{uid} + patients/{uid}.
        final nuevo = await Demo.i.registrar(
          nombre.text,
          apellidos.text,
          e,
          int.tryParse(edad.text.trim()) ?? 0,
          pass.text,
          telefono: telefono.text,
          bloodType: sanguineo.text,
          insurance: aseguradora.text,
          allergies: alergias.text,
          rolElegido: rolElegido,
        );
        if (!mounted) return;
        setState(() {
          cargando = false;
          if (!nuevo) {
            error = Demo.i.error ?? 'No se pudo crear la cuenta';
          } else if (esRolMedico) {
            // Se dice la verdad en vez de prometer algo que las reglas no
            // permiten: el rol de médico lo confirma el administrador.
            aviso = 'Cuenta creada. Tu ficha de médico la confirma el '
                'administrador con este mismo correo '
                '(${e.trim()}). Mientras tanto entras como paciente.';
          }
        });
      } else {
        // Solo correo y contraseña: el perfil se lee de users/{uid}.
        await Demo.i.entrar(email.text, pass.text);
        if (!mounted) return;
        setState(() => cargando = false);
      }
    } catch (err) {
      if (!mounted) return;
      setState(() {
        error = '$err';
        cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final esDemo = !Demo.i.live;

    return Container(
      color: P.background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: P.primary,
                ),
                child: const Icon(Icons.add, color: Colors.white, size: 36),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              esRegistro ? 'Crear cuenta' : 'Bienvenido',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: P.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              esRegistro
                  ? 'Rellena tus datos para crear tu expediente'
                  : 'Inicia sesión para agendar tus citas médicas',
              textAlign: TextAlign.center,
              style: const TextStyle(color: P.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 22),

            if (esRegistro) ...[
              // §6.6 — hay que distinguir paciente de médico desde el alta.
              // Si no, un médico entraría como paciente y su «Mi Agenda»
              // saldría siempre vacía. El rol definitivo lo confirma el
              // administrador (las reglas no dejan auto-otorgarlo).
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: P.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: P.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '¿Cómo vas a usar la app?',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: P.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _chipRol(
                            'Soy paciente',
                            Icons.person_outline,
                            Role.patient,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _chipRol(
                            'Soy médico',
                            Icons.medical_services_outlined,
                            Role.doctor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      esRolMedico
                          ? 'Verás «Mi Agenda» con las citas de hoy: '
                              'pendientes, atendidas y canceladas. Tu ficha la '
                              'confirma el administrador con este mismo correo.'
                          : 'Verás Doctores, Mis Citas y Perfil. Podrás '
                              'reservar y cancelar tus citas.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: P.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _campo('Nombre', nombre),
              _campo('Apellidos', apellidos),
              _campo('Edad', edad, kb: TextInputType.number),
              _campo('Teléfono', telefono, kb: TextInputType.phone),
              _campo('Grupo sanguíneo (ej. O+)', sanguineo),
              _campo('Aseguradora', aseguradora),
              _campo('Alergias', alergias),
            ],
            _campo('Correo electrónico', email, kb: TextInputType.emailAddress),
            _campo('Contraseña', pass, obscure: true),

            if (error != null) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: P.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: P.error.withValues(alpha: 0.35)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error_outline, size: 15, color: P.error),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        error!,
                        style: const TextStyle(color: P.error, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            // Aviso informativo (por ejemplo: falta que el administrador abra
            // la ficha de médico). Nunca es un error, así que va en verde.
            if (aviso != null) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: P.statusConfirmed.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: P.statusConfirmed.withValues(alpha: 0.40),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 15,
                      color: P.statusConfirmed,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        aviso!,
                        style: const TextStyle(
                          color: P.statusConfirmed,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),

            _boton(
              cargando
                  ? (esRegistro ? 'Creando cuenta…' : 'Entrando…')
                  : (esRegistro ? 'Crear cuenta' : 'Iniciar sesión'),
              _enviar,
              enabled: !cargando,
            ),

            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: cargando ? null : _cambiarModo,
                child: Text(
                  esRegistro
                      ? '¿Ya tienes cuenta? Inicia sesión'
                      : '¿No tienes cuenta? Regístrate',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: P.primary,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: P.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: P.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Demo.i.live ? Icons.cloud_done : Icons.science_outlined,
                        size: 13,
                        color: Demo.i.live
                            ? P.statusConfirmed
                            : P.statusPending,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          Demo.i.modo,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Demo.i.live
                                ? P.statusConfirmed
                                : P.statusPending,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    Demo.i.live
                        ? 'Solo se puede entrar con una cuenta registrada en este proyecto. '
                              'Si no tienes, pulsa «Regístrate».'
                        : 'Modo sin base de datos: cualquier correo entra con datos de ejemplo.',
                    style: const TextStyle(
                      fontSize: 11,
                      color: P.textSecondary,
                    ),
                  ),
                  if (esDemo) ...[
                    const SizedBox(height: 7),
                    const Text(
                      '(paciente: usa «Regístrate» — crea cuenta y expediente)',
                      style: TextStyle(fontSize: 10.5, color: P.textSecondary),
                    ),
                    const Text(
                      'medico.demo02@example.com · 111111',
                      style: TextStyle(fontSize: 10.5, color: P.textSecondary),
                    ),
                    const Text(
                      'admin.demo01@example.com · 123456',
                      style: TextStyle(fontSize: 10.5, color: P.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
          ],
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
      // §8.5 — se compara también sin acentos, para que «Ramirez» encuentre
      // a «Ramírez» y «medicina general» encuentre «Medicina General».
      final nombre = _sinAcentos(d.fullName);
      final esp = _sinAcentos(d.specialtyName);
      final okQ =
          q.isEmpty ||
          nombre.contains(_sinAcentos(q)) ||
          esp.contains(_sinAcentos(q));
      return okEsp && okQ;
    }).toList();
  }

  static String _sinAcentos(String v) {
    const con = 'áàäâãéèëêíìïîóòöôõúùüûñçÁÀÄÂÃÉÈËÊÍÌÏÎÓÒÖÔÕÚÙÜÛÑÇ';
    const sin = 'aaaaaeeeeiiiiooooouuuuncAAAAAEEEEIIIIOOOOOUUUUNC';
    final b = StringBuffer();
    for (final r in v.runes) {
      final c = String.fromCharCode(r);
      final i = con.indexOf(c);
      b.write(i >= 0 ? sin[i] : c);
    }
    return b.toString().toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Demo.i,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        children: [
          Text(
            Demo.i.nombre.isEmpty ? 'Hola 👋' : 'Hola, ${Demo.i.nombre} 👋',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: P.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            Demo.i.edad > 0
                ? '${Demo.i.edad} años · Encuentra a tu especialista'
                : 'Encuentra a tu especialista',
            style: const TextStyle(color: P.textSecondary),
          ),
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
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: P.divider),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: P.primary),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Especialidades Médicas',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: P.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: Demo.i.listaEspecialidades.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final s = Demo.i.listaEspecialidades[i];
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
                    child: Text(
                      '${s.emoji} ${s.name}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: sel ? Colors.white : P.textPrimary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Doctores destacados',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: P.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          if (Demo.i.cargandoDoctores && Demo.i.doctores.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  CircularProgressIndicator(color: P.primary),
                  SizedBox(height: 12),
                  Text(
                    'Cargando médicos desde Firebase…',
                    style: TextStyle(color: P.textSecondary),
                  ),
                ],
              ),
            )
          else if (Demo.i.errorDoctores != null && Demo.i.doctores.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Column(
                children: [
                  const Text('⚠️', style: TextStyle(fontSize: 40)),
                  const SizedBox(height: 8),
                  Text(
                    '${Demo.i.errorDoctores}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: P.error, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Demo.i.cargarDoctores(),
                    child: const Text(
                      'Reintentar',
                      style: TextStyle(color: P.primary),
                    ),
                  ),
                ],
              ),
            )
          else if (filtrados.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Text('🔍', style: TextStyle(fontSize: 44)),
                  SizedBox(height: 10),
                  Text(
                    'No se encontraron doctores',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: P.textPrimary,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Prueba con otro nombre o especialidad',
                    style: TextStyle(color: P.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            )
          else
            for (final d in filtrados) ...[
              _DoctorCard(
                d,
                () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => DoctorDetailView(doctor: d),
                  ),
                ),
              ),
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
        child: Row(
          children: [
            Avatar(d.initials),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: P.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    d.specialtyName,
                    style: const TextStyle(fontSize: 13, color: P.primary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    d.metadataLine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: P.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              d.feeLabel,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: P.primary,
              ),
            ),
          ],
        ),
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
  /// Evita el doble toque mientras se escribe en Firestore.
  bool guardando = false;
  late List<String> fechas = DateISO.selectableDates();
  late String fechaSel = fechas.first;
  String? horaSel;
  final motivo = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final slots = slotsDe(
      widget.doctor.id,
    ).where((s) => s.date == fechaSel).toList();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: P.background,
        surfaceTintColor: Colors.transparent,
        title: Text(
          widget.doctor.displayName,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: P.textPrimary,
          ),
        ),
        iconTheme: const IconThemeData(color: P.textPrimary),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _card(
            child: Column(
              children: [
                Avatar(widget.doctor.initials, size: 80),
                const SizedBox(height: 12),
                Text(
                  widget.doctor.displayName,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: P.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.doctor.specialtyName,
                  style: const TextStyle(fontSize: 14, color: P.primary),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 14,
                  alignment: WrapAlignment.center,
                  children: [
                    Text(
                      '⭐ ${widget.doctor.rating.toStringAsFixed(1)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: P.textSecondary,
                      ),
                    ),
                    Text(
                      '${widget.doctor.age} años',
                      style: const TextStyle(
                        fontSize: 13,
                        color: P.textSecondary,
                      ),
                    ),
                    Text(
                      '🏥 ${widget.doctor.hospital}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: P.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            child: Text(
              widget.doctor.bio,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: P.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Selecciona una fecha',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: P.textPrimary,
            ),
          ),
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
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          DateISO.weekday(f),
                          style: TextStyle(
                            fontSize: 12,
                            color: sel ? Colors.white70 : P.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateISO.dayNum(f),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: sel ? Colors.white : P.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Horarios disponibles',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: P.textPrimary,
            ),
          ),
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
                  onTap: s.available
                      ? () => setState(() => horaSel = s.time)
                      : null,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: !s.available
                          ? const Color(0xFFEDF1F4)
                          : (horaSel == s.time ? P.primary : P.surface),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: horaSel == s.time
                            ? P.primary
                            : (s.available ? P.primary : P.divider),
                        width: s.available ? 1.3 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          s.time,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: !s.available
                                ? const Color(0xFF8A97A0)
                                : (horaSel == s.time
                                      ? Colors.white
                                      : P.primary),
                          ),
                        ),
                        Text(
                          s.available ? 'Disponible' : 'No disponible',
                          style: TextStyle(
                            fontSize: 9,
                            color: !s.available
                                ? const Color(0xFF8A97A0)
                                : (horaSel == s.time
                                      ? Colors.white70
                                      : P.primary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          _campo('Motivo de la consulta (opcional)', motivo),
          const SizedBox(height: 8),
          _boton(guardando ? 'Guardando…' : 'Confirmar cita', () async {
            if (horaSel == null) {
              Demo.i.avisar('Selecciona un horario');
              return;
            }
            setState(() => guardando = true);
            // Se captura el Navigator ANTES del await (regla de `use_build_context_synchronously`).
            final nav = Navigator.of(context);
            final creada = await Demo.i.agendar(
              widget.doctor,
              fechaSel,
              horaSel!,
              motivo.text,
            );
            if (!mounted) return;
            setState(() => guardando = false);
            // Solo se cierra la pantalla si la cita se guardó de verdad.
            if (creada != null) nav.pop();
          }, enabled: !guardando),
          if (Demo.i.error != null) ...[
            const SizedBox(height: 8),
            Text(
              '${Demo.i.error}',
              style: const TextStyle(color: P.error, fontSize: 12),
            ),
          ],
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
            const Text(
              'Mis Citas Médicas',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: P.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Consulta y gestiona tus citas',
              style: TextStyle(color: P.textSecondary),
            ),
            const SizedBox(height: 8),
            Text(
              Demo.i.nombreCompleto.isEmpty
                  ? 'Solo se muestran tus citas'
                  : 'Solo se muestran tus citas · ${Demo.i.nombreCompleto}',
              style: const TextStyle(fontSize: 11, color: P.primary),
            ),
            Row(
              children: [
                TextButton.icon(
                  onPressed: Demo.i.cargando
                      ? null
                      : () => Demo.i.recargarCitas(),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Recargar', style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(
                    foregroundColor: P.primary,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                if (Demo.i.live) ...[
                  const SizedBox(width: 10),
                  const Text(
                    '· Firebase',
                    style: TextStyle(fontSize: 11, color: P.statusConfirmed),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            // §13.4 — nunca una pantalla en blanco: carga, error o vacío.
            if (Demo.i.cargando && citas.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 50),
                child: Column(
                  children: [
                    CircularProgressIndicator(color: P.primary),
                    SizedBox(height: 12),
                    Text(
                      'Cargando tus citas…',
                      style: TextStyle(color: P.textSecondary),
                    ),
                  ],
                ),
              )
            else if (Demo.i.error != null && citas.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    const Text('⚠️', style: TextStyle(fontSize: 44)),
                    const SizedBox(height: 10),
                    Text(
                      '${Demo.i.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: P.error, fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => Demo.i.recargarCitas(),
                      child: const Text(
                        'Reintentar',
                        style: TextStyle(color: P.primary),
                      ),
                    ),
                  ],
                ),
              )
            else if (citas.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Column(
                  children: [
                    Text('📅', style: TextStyle(fontSize: 52)),
                    SizedBox(height: 12),
                    Text(
                      'No tienes citas agendadas todavía',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: P.textPrimary,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Explora los doctores y agenda una cita',
                      style: TextStyle(color: P.textSecondary),
                    ),
                  ],
                ),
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
    final dr = Demo.i.doctores.firstWhere(
      (d) => d.id == c.doctorId,
      orElse: () => Doctor(
        id: c.doctorId,
        fullName: c.doctorName,
        specialtyId: '',
        specialtyName: c.specialtyName,
        bio: '',
        rating: 0,
        years: 0,
        age: 0,
        fee: 0,
        hospital: '',
        email: '',
      ),
    );
    final futura = c.esFutura(DateISO.hoy());

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dr.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: P.textPrimary,
                  ),
                ),
              ),
              StatusChip(c.status, isFuture: futura),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            c.specialtyName,
            style: const TextStyle(fontSize: 13, color: P.primary),
          ),
          const SizedBox(height: 10),
          Text(
            '📅 ${DateISO.display(c.date)}   🕒 ${c.time}',
            style: const TextStyle(fontSize: 13, color: P.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            '🎂 Paciente: ${c.patientName} · ${c.patientAge} años',
            style: const TextStyle(fontSize: 13, color: P.textSecondary),
          ),
          if (c.reason.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Motivo: ${c.reason}',
              style: const TextStyle(fontSize: 13, color: P.textSecondary),
            ),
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
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                child: const Text('Cancelar cita'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _confirmar(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar cita'),
        content: const Text('¿Estás seguro de que deseas cancelar esta cita?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Demo.i.cancelar(c.id); // async: actualiza al volver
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
        final todas = Demo.i.citasDelMedico;
        final pend = AgendaDia.pendientes(todas, dia);
        final aten = AgendaDia.atendidas(todas, dia);
        final canc = AgendaDia.canceladas(todas, dia);
        final otras = AgendaDia.enOtrasFechas(todas, dia);
        final esHoy = dia == DateISO.hoy();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          children: [
            const Text(
              'Mi Agenda',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: P.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Citas de hoy, en tiempo real desde Firestore',
              style: TextStyle(color: P.textSecondary),
            ),
            const SizedBox(height: 6),
            // Aviso explícito: el médico NO ve las citas canceladas.
            Row(
              children: [
                const Icon(Icons.visibility_off_outlined,
                    size: 14, color: P.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Las citas canceladas no aparecen en tu agenda. '
                    'Solo puedes marcar como atendidas las de hoy; las de '
                    'próximos días se ven pero no se pueden cerrar.',
                    style: const TextStyle(
                      fontSize: 11,
                      color: P.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                IconButton(
                  onPressed: () =>
                      setState(() => dia = DateISO.addDays(dia, -1)),
                  icon: const Icon(Icons.chevron_left),
                  color: P.primary,
                ),
                Expanded(
                  child: Text(
                    DateISO.displayConHoy(dia),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: P.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () =>
                      setState(() => dia = DateISO.addDays(dia, 1)),
                  icon: const Icon(Icons.chevron_right),
                  color: P.primary,
                ),
              ],
            ),
            if (!esHoy)
              Center(
                child: TextButton(
                  onPressed: () => setState(() => dia = DateISO.hoy()),
                  child: const Text('Volver a hoy'),
                ),
              ),
            const SizedBox(height: 8),
            _card(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${pend.length}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: P.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${pend.length == 1 ? "cita activa" : "citas activas"} de '
                    '${todas.where((c) => c.date == dia).length} en total',
                    style: const TextStyle(
                      fontSize: 13,
                      color: P.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (pend.isEmpty && aten.isEmpty) _vacio(canc, otras),
            if (pend.isNotEmpty) ...[
              const Text(
                'Pendientes de atender',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: P.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              for (final c in pend) ...[
                _AgendaCard(c),
                const SizedBox(height: 10),
              ],
            ],
            if (aten.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text(
                'Ya atendidas',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: P.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              for (final c in aten) ...[
                _AgendaCard(c),
                const SizedBox(height: 10),
              ],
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
      detalle =
          'Una cita cancelada no requiere atención, así que no se muestra en la agenda. Usa las flechas para ver otro día.';
    } else if (otras.isNotEmpty) {
      titulo = 'No tienes citas este día';
      detalle =
          'Tu próxima cita pendiente es el ${DateISO.display(otras.first.date)}.';
    } else {
      titulo = 'No tienes citas este día';
      detalle =
          'Cuando un paciente agende contigo, aparecerá aquí automáticamente';
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(
        children: [
          const Text('📅', style: TextStyle(fontSize: 46)),
          const SizedBox(height: 12),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: P.textPrimary,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            detalle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: P.textSecondary, fontSize: 13),
          ),
        ],
      ),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Text(
                    c.time,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: P.primary,
                    ),
                  ),
                  const Text(
                    'hs',
                    style: TextStyle(fontSize: 10, color: P.textSecondary),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${c.patientName} · ${c.patientAge} años',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: P.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      c.specialtyName,
                      style: const TextStyle(fontSize: 13, color: P.primary),
                    ),
                    if (c.reason.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Motivo: ${c.reason}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: P.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              StatusChip(c.status, isFuture: futura),
            ],
          ),
          // Los botones NO aparecen si es de un día futuro.
          if (puedeCerrar) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 40,
                    child: OutlinedButton(
                      onPressed: () => Demo.i.cerrar(c.id, Status.noShow),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: P.statusNoShow,
                        side: const BorderSide(color: P.statusNoShow),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      child: const Text(
                        'El paciente no acudió',
                        textAlign: TextAlign.center,
                      ),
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
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      child: const Text(
                        'Marcar como atendida',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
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

  bool guardando = false;
  String? errorAlta;

  Future<void> _registrar() async {
    if (nombre.text.trim().length < 3) {
      Demo.i.avisar('Ingresa el nombre completo del médico');
      return;
    }
    if (!correo.text.contains('@') ||
        !correo.text.split('@').last.contains('.')) {
      Demo.i.avisar('El correo no tiene un formato válido');
      return;
    }
    if (espSel == null) {
      Demo.i.avisar('Selecciona una especialidad');
      return;
    }
    final esp = Demo.i.listaEspecialidades.firstWhere((e) => e.id == espSel);
    setState(() {
      guardando = true;
      errorAlta = null;
    });

    // Escribe de verdad en la colección `doctors` (§6.6) y recarga la lista,
    // que es lo que hace que el médico nuevo SÍ aparezca en la búsqueda.
    final ok = await Demo.i.registrarMedico(
      nombre.text,
      correo.text,
      esp,
      hospital.text,
      int.tryParse(edad.text) ?? 0,
      int.tryParse(years.text) ?? 0,
      double.tryParse(fee.text) ?? 0,
      bio.text,
    );

    if (!mounted) return;
    setState(() {
      guardando = false;
      if (!ok) errorAlta = Demo.i.error;
    });
    if (ok) {
      nombre.clear();
      correo.clear();
      hospital.clear();
      edad.clear();
      years.clear();
      fee.clear();
      bio.clear();
      setState(() => espSel = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Los médicos reales de Firestore; en modo local, los de ejemplo.
    final todos = Demo.i.doctores;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        const Text(
          'Alta de médicos',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: P.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Registra un médico con su correo y entrará en la app con su propia cuenta',
          style: TextStyle(color: P.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 18),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nuevo médico',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: P.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              _campo('Nombre y apellidos', nombre),
              _campo(
                'Correo del médico',
                correo,
                kb: TextInputType.emailAddress,
              ),
              const Text(
                'Especialidad',
                style: TextStyle(
                  fontSize: 13,
                  color: P.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in Demo.i.listaEspecialidades)
                    GestureDetector(
                      onTap: () => setState(() => espSel = s.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: espSel == s.id ? P.primary : P.surface,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: espSel == s.id ? P.primary : P.divider,
                          ),
                        ),
                        child: Text(
                          s.name,
                          style: TextStyle(
                            fontSize: 12,
                            color: espSel == s.id
                                ? Colors.white
                                : P.textPrimary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              _campo('Hospital o clínica', hospital),
              Row(
                children: [
                  Expanded(
                    child: _campo('Edad', edad, kb: TextInputType.number),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _campo(
                      'Años de experiencia',
                      years,
                      kb: TextInputType.number,
                    ),
                  ),
                ],
              ),
              _campo('Tarifa de consulta', fee, kb: TextInputType.number),
              _campo('Reseña profesional (opcional)', bio),
              _boton(
                guardando ? 'Guardando en Firebase…' : 'Registrar médico',
                _registrar,
                enabled: !guardando,
              ),
              if (errorAlta != null) ...[
                const SizedBox(height: 8),
                Text(
                  '$errorAlta',
                  style: const TextStyle(color: P.error, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Médicos registrados',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: P.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        for (final d in todos) ...[
          _card(
            child: Row(
              children: [
                Avatar(d.initials, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.fullName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: P.textPrimary,
                        ),
                      ),
                      Text(
                        d.specialtyName,
                        style: const TextStyle(fontSize: 12, color: P.primary),
                      ),
                      Text(
                        d.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: P.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: (d.isLinked ? P.statusConfirmed : P.statusPending)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    d.isLinked ? 'Cuenta vinculada' : 'Esperando que entre',
                    style: TextStyle(
                      fontSize: 10,
                      color: d.isLinked ? P.statusConfirmed : P.statusPending,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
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
              child: Column(
                children: [
                  Avatar(Demo.i.iniciales, size: 64),
                  const SizedBox(height: 10),
                  Text(
                    Demo.i.nombreCompleto.isEmpty
                        ? 'Sin nombre'
                        : Demo.i.nombreCompleto,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: P.textPrimary,
                    ),
                  ),
                  Text(
                    Demo.i.email,
                    style: const TextStyle(
                      fontSize: 13,
                      color: P.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${Demo.i.edad} años',
                    style: const TextStyle(
                      fontSize: 12,
                      color: P.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: (Demo.i.live ? P.statusConfirmed : P.statusPending)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Demo.i.live
                              ? Icons.cloud_done
                              : Icons.science_outlined,
                          size: 13,
                          color: Demo.i.live
                              ? P.statusConfirmed
                              : P.statusPending,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          Demo.i.modo,
                          style: TextStyle(
                            fontSize: 11,
                            color: Demo.i.live
                                ? P.statusConfirmed
                                : P.statusPending,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Sesión iniciada como ${role.label}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: P.textSecondary,
                    ),
                  ),
                  // Antes, si la ficha de médico no se podía leer, el usuario solo
                  // veía «Paciente» y no había forma de saber por qué.
                  if (Demo.i.errorFicha != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      Demo.i.errorFicha!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: P.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            // §11.6 — las dos tarjetas contables (el médico también las ve)
            Row(
              children: [
                Expanded(
                  child: _card(
                    child: Column(
                      children: [
                        Text(
                          '${r.proximas}',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: P.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          role == Role.doctor ? 'Citas totales' : 'Citas próximas',
                          style: const TextStyle(
                            fontSize: 12,
                            color: P.textSecondary,
                          ),
                        ),
                        Text(
                          role == Role.doctor
                              ? 'pendientes de atender'
                              : 'pendientes futuras',
                          style: const TextStyle(
                            fontSize: 10,
                            color: P.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _card(
                    child: Column(
                      children: [
                        Text(
                          '${r.deHoy}',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: P.secondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          role == Role.doctor ? 'Para hoy' : 'Citas totales',
                          style: const TextStyle(
                            fontSize: 12,
                            color: P.textSecondary,
                          ),
                        ),
                        Text(
                          role == Role.doctor
                              ? 'las que atiendes ahora'
                              : 'pendientes de hoy',
                          style: const TextStyle(
                            fontSize: 10,
                            color: P.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (role == Role.patient)
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Expediente del paciente',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: P.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _fila('🎂 Edad', '${Demo.i.edad} años'),
                    _fila('📱 Teléfono', Demo.i.telefono),
                    _fila('🩸 Grupo sanguíneo', Demo.i.grupoSanguineo),
                    _fila('🏥 Aseguradora', Demo.i.aseguradora),
                    _fila('⚠️ Alergias', Demo.i.alergias),
                  ],
                ),
              ),
            if (role == Role.doctor)
              Builder(
                builder: (_) {
                  // Ficha real del médico vinculado a esta cuenta.
                  Doctor? ficha;
                  for (final d in Demo.i.doctores) {
                    if (d.id == Demo.i.doctorId) {
                      ficha = d;
                      break;
                    }
                  }
                  return _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Ficha profesional',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: P.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _fila('🩺 Especialidad', ficha?.specialtyName ?? ''),
                        _fila('🏥 Hospital', ficha?.hospital ?? ''),
                        _fila(
                          '📱 Teléfono',
                          ficha?.phone.isNotEmpty == true
                              ? ficha!.phone
                              : Demo.i.telefono,
                        ),
                        _fila('🆔 Ficha', Demo.i.doctorId),
                        const SizedBox(height: 10),
                        _boton(
                          'Editar mis datos profesionales',
                          () async {
                            if (ficha == null) {
                              Demo.i.avisar(
                                'Tu cuenta todavía no está vinculada a una ficha',
                              );
                              return;
                            }
                            final guardado = await showModalBottomSheet<bool>(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (_) => _HojaFichaMedico(ficha: ficha!),
                            );
                            if (guardado == true) {
                              Demo.i.avisar('Ficha actualizada');
                            }
                          },
                          primary: false,
                          // El botón siempre responde; si no hay ficha lo dice.
                          enabled: true,
                        ),
                      ],
                    ),
                  );
                },
              ),
            if (role == Role.admin)
              _card(
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Panel de administración',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: P.textPrimary,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Da de alta médicos con su correo. El médico entra con ese mismo correo y su agenda se vincula automáticamente.',
                      style: TextStyle(fontSize: 13, color: P.textSecondary),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () => Demo.i.salir(),
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Cerrar sesión'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: P.error,
                  side: const BorderSide(color: P.error),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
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
    child: Row(
      children: [
        Text(l, style: const TextStyle(fontSize: 14, color: P.textSecondary)),
        const Spacer(),
        Text(
          v.isEmpty ? '—' : v,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: P.textPrimary,
          ),
        ),
      ],
    ),
  );
}

// ─────────────── §6.7 Hoja «Editar mis datos profesionales» ───────────────
//
// Antes el botón solo llamaba a `Demo.i.avisar('Ficha actualizada')`: no abría
// nada y no guardaba nada, así que parecía «no responder». Ahora abre esta hoja,
// escribe en `doctors/{id}` con `updateMask` y refresca la ficha.
class _HojaFichaMedico extends StatefulWidget {
  final Doctor ficha;
  const _HojaFichaMedico({required this.ficha});

  @override
  State<_HojaFichaMedico> createState() => _HojaFichaMedicoState();
}

class _HojaFichaMedicoState extends State<_HojaFichaMedico> {
  late final TextEditingController tel;
  late final TextEditingController hosp;
  late final TextEditingController bio;
  late final TextEditingController tarifa;
  bool guardando = false;

  @override
  void initState() {
    super.initState();
    tel = TextEditingController(text: widget.ficha.phone);
    hosp = TextEditingController(text: widget.ficha.hospital);
    bio = TextEditingController(text: widget.ficha.bio);
    tarifa = TextEditingController(
      text: widget.ficha.fee > 0 ? widget.ficha.fee.round().toString() : '',
    );
  }

  @override
  void dispose() {
    tel.dispose();
    hosp.dispose();
    bio.dispose();
    tarifa.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final faltan = widget.ficha.necesitaCompletarDatos;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Editar mis datos profesionales',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: P.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close, color: P.textSecondary),
                      tooltip: 'Cerrar',
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  faltan
                      ? 'El administrador dio de alta tu ficha con tu nombre, '
                          'correo y especialidad. Completa el resto: los '
                          'pacientes lo verán en tu perfil.'
                      : 'Estos datos los ven los pacientes cuando agendan '
                          'contigo.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: P.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: tel,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Teléfono del consultorio',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: hosp,
                  decoration: const InputDecoration(
                    labelText: 'Hospital o clínica',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: bio,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Reseña profesional (opcional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: tarifa,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Tarifa de consulta (opcional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (Demo.i.error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    Demo.i.error!,
                    style: const TextStyle(fontSize: 12, color: P.error),
                  ),
                ],
                const SizedBox(height: 18),
                _boton(
                  guardando ? 'Guardando…' : 'Guardar mi ficha',
                  () async {
                    if (tel.text.trim().isEmpty) {
                      setState(() {});
                      Demo.i.avisar('Escribe un teléfono de contacto');
                      return;
                    }
                    setState(() => guardando = true);
                    final ok = await Demo.i.guardarFichaMedico(
                      fichaId: widget.ficha.id,
                      telefonoNuevo: tel.text,
                      hospitalNuevo: hosp.text,
                      bioNueva: bio.text,
                      tarifaNueva: double.tryParse(
                            tarifa.text.replaceAll(',', '.'),
                          ) ??
                          0,
                    );
                    if (!context.mounted) return;
                    setState(() => guardando = false);
                    if (ok) Navigator.of(context).pop(true);
                  },
                  enabled: !guardando,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
