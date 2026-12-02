// preview/lib/app_shell.dart
// Simulador de escritorio: la app dentro de un marco de iPhone con su barra de
// estado, y un panel de AUTO-DIAGNÓSTICO al lado que ejecuta las reglas §11
// sobre los datos vivos. Así se revisa el proyecto iOS desde la laptop.

import 'package:flutter/material.dart';
import 'core.dart';
import 'demo_state.dart';
import 'diagnostics.dart';
import 'screens.dart';

// ─────────────────────────── Modelos de dispositivo ───────────────────────────
class DeviceSpec {
  final String nombre;
  final double ancho, alto, radio;
  final bool isla;
  const DeviceSpec(
    this.nombre,
    this.ancho,
    this.alto,
    this.radio, {
    this.isla = true,
  });
}

const dispositivos = <DeviceSpec>[
  DeviceSpec('iPhone 15 Pro', 393, 852, 54),
  DeviceSpec('iPhone SE', 375, 667, 18, isla: false),
  DeviceSpec('iPad mini', 744, 1133, 26, isla: false),
];

// ─────────────────────────── Raíz de la preview ───────────────────────────
/// Rol con el que se abre la preview desde la URL (?rol=...), o null = login.
enum RolDemo { paciente, medico, admin }

class PreviewApp extends StatelessWidget {
  const PreviewApp({super.key, this.rolInicial, this.pestanaInicial = 0,
      this.rolDeRegistro});

  final RolDemo? rolInicial;
  final int pestanaInicial;
  /// Si no es null, la app abre directamente el formulario «Crear cuenta».
  final Role? rolDeRegistro;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Citas Médicas · Simulador iOS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: P.background,
        colorScheme: ColorScheme.fromSeed(seedColor: P.primary),
        fontFamily: 'Roboto',
      ),
      home: DesktopShell(
        rolInicial: rolInicial,
        pestanaInicial: pestanaInicial,
        rolDeRegistro: rolDeRegistro,
      ),
    );
  }
}

class DesktopShell extends StatefulWidget {
  const DesktopShell({super.key, this.rolInicial, this.pestanaInicial = 0,
      this.rolDeRegistro});
  final RolDemo? rolInicial;
  final int pestanaInicial;
  final Role? rolDeRegistro;
  @override
  State<DesktopShell> createState() => _DesktopShellState();
}

class _DesktopShellState extends State<DesktopShell> {
  int dispositivo = 0;
  bool verPanel = true;

  @override
  void initState() {
    super.initState();
    // Solo se siembran datos de ejemplo en MODO LOCAL. En modo Firebase la
    // lista de médicos y las citas se traen de Firestore.
    if (!Demo.i.live) {
      if (Demo.i.doctores.isEmpty) Demo.i.seed();
      // Enlace directo: /?modo=local&rol=medico&tab=0
      final rol = widget.rolInicial;
      if (rol != null) {
        Demo.i.entrarComo(switch (rol) {
          RolDemo.paciente => Role.patient,
          RolDemo.medico => Role.doctor,
          RolDemo.admin => Role.admin,
        });
        Demo.i.toast = '';
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Demo.i,
      builder: (context, _) {
        final spec = dispositivos[dispositivo];
        final anchoVentana = MediaQuery.of(context).size.width;
        final lado = anchoVentana >= 1000;

        // En un teléfono real (o en una ventana estrecha) no se dibuja el marco
        // de iPhone ni el panel de diagnóstico: la app ocupa la pantalla
        // completa, tal como se vería instalada. El marco solo tiene sentido
        // como simulador de escritorio.
        if (anchoVentana < 600) {
          return Scaffold(
            backgroundColor: P.background,
            body: _AppDentroDelMarco(
              pestanaInicial: widget.pestanaInicial,
              rolDeRegistro: widget.rolDeRegistro,
            ),
          );
        }

        final telefono = _marco(
          spec,
          child: _AppDentroDelMarco(
            pestanaInicial: widget.pestanaInicial,
            rolDeRegistro: widget.rolDeRegistro,
          ),
        );

        if (!lado) {
          return Scaffold(
            backgroundColor: const Color(0xFF10161B),
            body: SafeArea(
              child: Column(
                children: [
                  _barraSuperior(spec, compacta: true, lado: false),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(10),
                        child: FittedBox(child: telefono),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () => _abrirDiagnostico(context),
              backgroundColor: P.primary,
              icon: const Icon(Icons.fact_check_outlined, color: Colors.white),
              label: Text(
                'Diagnóstico (${ejecutarDiagnostico(Demo.i).fallos} fallos)',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFF10161B),
          body: SafeArea(
            child: Column(
              children: [
                _barraSuperior(spec, compacta: false, lado: true),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 0, 10, 20),
                            child: FittedBox(child: telefono),
                          ),
                        ),
                      ),
                      if (verPanel)
                        Expanded(
                          flex: 4,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(0, 0, 16, 16),
                            child: DiagnosticoPanel(
                              diag: ejecutarDiagnostico(Demo.i),
                              onRecargar: () => setState(() {}),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Barra de herramientas de arriba ──
  Widget _barraSuperior(
    DeviceSpec spec, {
    required bool compacta,
    required bool lado,
  }) {
    final diag = ejecutarDiagnostico(Demo.i);
    final colorEstado = diag.todoBien
        ? const Color(0xFF25D0A8)
        : const Color(0xFFD64545);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF1E2A33))),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: P.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.add, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Citas Médicas · iOS',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    'Simulador del proyecto SwiftUI',
                    style: TextStyle(color: Color(0xFF8A97A0), fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(width: 8),
          // Selector de dispositivo
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF1B2530),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF2A3945)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: dispositivo,
                dropdownColor: const Color(0xFF1B2530),
                style: const TextStyle(color: Colors.white, fontSize: 12),
                iconEnabledColor: const Color(0xFF8A97A0),
                items: [
                  for (var i = 0; i < dispositivos.length; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text(dispositivos[i].nombre),
                    ),
                ],
                onChanged: (v) => setState(() => dispositivo = v ?? 0),
              ),
            ),
          ),
          // Chip de resultado del diagnóstico
          InkWell(
            onTap: () => _abrirDiagnostico(context),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: colorEstado.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colorEstado.withValues(alpha: 0.55)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    diag.todoBien ? Icons.verified : Icons.error_outline,
                    color: colorEstado,
                    size: 15,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${diag.ok}/${diag.total} reglas OK · ${diag.fallos} fallos',
                    style: TextStyle(
                      color: colorEstado,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Cambio rápido de rol (solo en modo local: en Firebase cada cuenta
          // tiene su propia contraseña real).
          if (!Demo.i.live)
            for (final r in Role.values)
              TextButton(
                onPressed: () => Demo.i.entrarComo(r),
                style: TextButton.styleFrom(
                  foregroundColor: Demo.i.role == r && Demo.i.logueado
                      ? const Color(0xFF25D0A8)
                      : const Color(0xFF8A97A0),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  r == Role.patient
                      ? 'Paciente'
                      : (r == Role.doctor ? 'Médico' : 'Admin'),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
          TextButton(
            onPressed: () async {
              if (Demo.i.live) {
                // Recarga real: médicos + citas desde Firestore.
                await Demo.i.cargarDoctores();
                if (Demo.i.logueado) await Demo.i.recargarCitas();
                setState(() {});
              } else {
                Demo.i.seed();
                Demo.i.salir();
                Demo.i.entrarComo(Role.patient);
                setState(() {});
              }
            },
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF8A97A0),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              Demo.i.live ? 'Recargar Firebase' : 'Reiniciar demo',
              style: const TextStyle(fontSize: 12),
            ),
          ),
          if (lado)
            IconButton(
              tooltip: verPanel ? 'Ocultar diagnóstico' : 'Ver diagnóstico',
              onPressed: () => setState(() => verPanel = !verPanel),
              icon: Icon(
                verPanel ? Icons.chevron_right : Icons.chevron_left,
                color: const Color(0xFF8A97A0),
              ),
            ),
        ],
      ),
    );
  }

  void _abrirDiagnostico(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF10161B),
      isScrollControlled: true,
      builder: (_) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.86,
        child: AnimatedBuilder(
          animation: Demo.i,
          builder: (context, _) => DiagnosticoPanel(
            diag: ejecutarDiagnostico(Demo.i),
            onRecargar: () => setState(() {}),
          ),
        ),
      ),
    );
  }

  // ── Marco del dispositivo ──
  Widget _marco(DeviceSpec spec, {required Widget child}) {
    const bisel = 11.0;
    return Container(
      padding: const EdgeInsets.all(bisel),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0F13),
        borderRadius: BorderRadius.circular(spec.radio + bisel),
        border: Border.all(color: const Color(0xFF2A3945), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 40,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(spec.radio),
        child: SizedBox(
          width: spec.ancho,
          height: spec.alto,
          child: Stack(
            children: [
              // La app, con su propio MediaQuery (así SafeArea se comporta como en iOS)
              Positioned.fill(
                child: MediaQuery(
                  data: MediaQueryData(
                    size: Size(spec.ancho, spec.alto),
                    devicePixelRatio: 3,
                    padding: EdgeInsets.only(
                      top: spec.isla ? 54 : 24,
                      bottom: spec.alto > 800 ? 30 : 0,
                    ),
                    viewPadding: EdgeInsets.only(top: spec.isla ? 54 : 24),
                  ),
                  child: Material(color: P.background, child: child),
                ),
              ),
              // Barra de estado falsa
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: spec.isla ? 54 : 24,
                child: _barraEstado(spec),
              ),
              // Dynamic Island / notch
              if (spec.isla)
                Positioned(
                  top: 10,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      width: 112,
                      height: 30,
                      decoration: BoxDecoration(
                        color: const Color(0xFF05080A),
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                )
              else
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      width: 150,
                      height: 20,
                      decoration: const BoxDecoration(
                        color: Color(0xFF05080A),
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ),
              // Indicador de inicio (home bar)
              Positioned(
                bottom: 7,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 132,
                    height: 5,
                    decoration: BoxDecoration(
                      color: const Color(0xFF12232E).withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _barraEstado(DeviceSpec spec) {
    final ahora = DateTime.now();
    final hh = ahora.hour.toString().padLeft(2, '0');
    final mm = ahora.minute.toString().padLeft(2, '0');
    return Padding(
      padding: EdgeInsets.only(
        left: spec.isla ? 30 : 14,
        right: spec.isla ? 26 : 10,
        top: spec.isla ? 16 : 4,
      ),
      child: Row(
        children: [
          Text(
            '$hh:$mm',
            style: const TextStyle(
              color: Color(0xFF12232E),
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          const Icon(
            Icons.signal_cellular_alt,
            size: 14,
            color: Color(0xFF12232E),
          ),
          const SizedBox(width: 5),
          const Icon(Icons.wifi, size: 14, color: Color(0xFF12232E)),
          const SizedBox(width: 5),
          const Icon(Icons.battery_full, size: 16, color: Color(0xFF12232E)),
        ],
      ),
    );
  }
}

// ─────────────────────────── La app dentro del marco ───────────────────────────
/// Navigator propio para que `Navigator.push` (detalle del médico) se quede
/// DENTRO del marco del teléfono y no llene la ventana del navegador.
class _AppDentroDelMarco extends StatelessWidget {
  const _AppDentroDelMarco({this.pestanaInicial = 0, this.rolDeRegistro});
  final int pestanaInicial;
  final Role? rolDeRegistro;

  @override
  Widget build(BuildContext context) {
    return Navigator(
      onGenerateRoute: (_) => MaterialPageRoute(
        builder: (_) => AppContent(
          pestanaInicial: pestanaInicial,
          rolDeRegistro: rolDeRegistro,
        ),
      ),
    );
  }
}

/// Raíz de la app: Login o menú según sesión y rol (§6.8).
class AppContent extends StatefulWidget {
  const AppContent({super.key, this.pestanaInicial = 0, this.rolDeRegistro});
  final int pestanaInicial;
  final Role? rolDeRegistro;
  @override
  State<AppContent> createState() => _AppContentState();
}

class _AppContentState extends State<AppContent> {
  late int tab = widget.pestanaInicial;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Demo.i,
      builder: (context, _) {
        if (!Demo.i.logueado) {
          return SafeArea(
            bottom: false,
            child: LoginView(rolDeRegistro: widget.rolDeRegistro),
          );
        }

        final role = Demo.i.role;
        // §6.8 — el menú se CONSTRUYE según el rol: no hay pestañas ocultas.
        final items = <({String label, IconData icon, Widget page})>[
          if (role == Role.patient)
            (label: 'Doctores', icon: Icons.search, page: const DoctorsView()),
          if (role == Role.patient)
            (
              label: 'Mis Citas',
              icon: Icons.calendar_today,
              page: const AppointmentsView(),
            ),
          if (role == Role.doctor)
            (
              label: 'Mi Agenda',
              icon: Icons.calendar_month,
              page: const AgendaView(),
            ),
          if (role == Role.admin)
            (label: 'Médicos', icon: Icons.person_add, page: const AdminView()),
          (label: 'Perfil', icon: Icons.person, page: const ProfileView()),
        ];
        if (tab >= items.length) tab = 0;

        return Scaffold(
          backgroundColor: P.background,
          body: Stack(
            children: [
              SafeArea(bottom: false, child: items[tab].page),
              if (Demo.i.toast.isNotEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 90,
                  child: Center(child: ToastBubble(Demo.i.toast)),
                ),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: P.surface,
              border: Border(top: BorderSide(color: P.divider)),
            ),
            child: NavigationBar(
              backgroundColor: P.surface,
              indicatorColor: P.primary.withValues(alpha: 0.12),
              selectedIndex: tab,
              height: 62,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              onDestinationSelected: (i) => setState(() => tab = i),
              destinations: [
                for (final it in items)
                  NavigationDestination(
                    icon: Icon(it.icon, color: P.textSecondary, size: 22),
                    selectedIcon: Icon(it.icon, color: P.primary, size: 22),
                    label: it.label,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────── Panel de diagnóstico ───────────────────────────
class DiagnosticoPanel extends StatelessWidget {
  final Diagnostico diag;
  final VoidCallback onRecargar;
  const DiagnosticoPanel({
    super.key,
    required this.diag,
    required this.onRecargar,
  });

  @override
  Widget build(BuildContext context) {
    final porSeccion = <String, List<Chequeo>>{};
    for (final c in diag.chequeos) {
      porSeccion.putIfAbsent(c.seccion, () => []).add(c);
    }
    final color = diag.todoBien
        ? const Color(0xFF25D0A8)
        : const Color(0xFFD64545);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF151E26),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF243441)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Cabecera con el resumen
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 10),
            child: Row(
              children: [
                Icon(
                  diag.todoBien ? Icons.verified : Icons.error_outline,
                  color: color,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        diag.todoBien
                            ? 'Sin fallos: ${diag.ok} de ${diag.total} reglas cumplen'
                            : '${diag.fallos} regla(s) con fallo de ${diag.total}',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Ejecutado sobre los datos vivos · hoy ${diag.hoy}',
                        style: const TextStyle(
                          color: Color(0xFF8A97A0),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onRecargar,
                  tooltip: 'Volver a ejecutar',
                  icon: const Icon(
                    Icons.refresh,
                    color: Color(0xFF8A97A0),
                    size: 19,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: diag.progreso,
                minHeight: 6,
                backgroundColor: const Color(0xFF243441),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
              children: [
                for (final entrada in porSeccion.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
                    child: Text(
                      entrada.key.toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xFF6F8794),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ),
                  for (final c in entrada.value) _fila(c),
                ],
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B2530),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF243441)),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Qué estás viendo',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Este simulador replica en Dart las pantallas y las reglas del proyecto iOS '
                        '(CitasMedicas/ + CitasMedicasCore). No es la app SwiftUI compilada: en Linux '
                        'no hay SwiftUI. Si una regla falla aquí, falla igual en Swift, porque las dos '
                        'implementaciones usan la misma lógica y los mismos datos.',
                        style: TextStyle(
                          color: Color(0xFF9FB0BB),
                          fontSize: 11,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fila(Chequeo c) {
    final color = switch (c.nivel) {
      Nivel.ok => const Color(0xFF25D0A8),
      Nivel.aviso => const Color(0xFFE0A106),
      Nivel.fallo => const Color(0xFFD64545),
    };
    final icono = switch (c.nivel) {
      Nivel.ok => Icons.check_circle,
      Nivel.aviso => Icons.info_outline,
      Nivel.fallo => Icons.cancel,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2530),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: color, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.titulo,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  c.detalle,
                  style: const TextStyle(
                    color: Color(0xFF9FB0BB),
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
