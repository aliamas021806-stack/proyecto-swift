// preview/lib/main.dart
// Punto de entrada del SIMULADOR iOS: la app dentro de un marco de iPhone y,
// al lado, un panel de auto-diagnóstico de las reglas críticas (§11).
//
// El código real de la app es CitasMedicas/ (SwiftUI) + Sources/CitasMedicasCore.
// Esto es el espejo navegable para revisarlo desde la laptop, sin Mac — y desde
// esta versión también habla con Firebase de verdad (REST), igual que la app.

import 'package:flutter/material.dart';
import 'app_shell.dart';
import 'core.dart';
import 'demo_state.dart';

/// Parámetros de URL para abrir el simulador ya dentro de la app:
///   ?modo=local                  → fuerza datos de prueba (sin red)
///   ?rol=paciente|medico|admin   → SOLO en modo local
///   &tab=0|1|2                   → pestaña inicial
///   ?correo=...&clave=...        → entra directo contra Firebase
///   ?registro=1                  → abre el formulario de «Crear cuenta»
///   ?registro=medico             → ídem, con «Soy médico» ya marcado
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final q = Uri.base.queryParameters;

  if (q['modo'] != 'local') {
    // Comprueba si hay conexión real con Firestore antes de pintar nada.
    Demo.i.iniciar();
  }

  // Entrada directa por URL con credenciales reales.
  final correo = q['correo'];
  final clave = q['clave'];
  if (Demo.i.live && correo != null && clave != null) {
    try {
      await Demo.i.entrar(correo, clave);
    } catch (_) {
      // Si falla, se muestra el login con el error real.
    }
  }

  final rol = switch (q['rol']) {
    'paciente' || 'patient' => RolDemo.paciente,
    'medico' || 'doctor' || 'médico' => RolDemo.medico,
    'admin' => RolDemo.admin,
    _ => null,
  };
  final tab = int.tryParse(q['tab'] ?? '') ?? 0;

  // Enlace directo al alta (§6.6). Sin esto habría que pulsar «Regístrate»
  // dentro del marco del iPhone para poder revisarlo.
  final registro = switch (q['registro']) {
    null || '' || '0' || 'no' => null,
    'medico' || 'doctor' || 'médico' => Role.doctor,
    _ => Role.patient,
  };

  runApp(PreviewApp(
    rolInicial: rol,
    pestanaInicial: tab,
    rolDeRegistro: registro,
  ));
}
