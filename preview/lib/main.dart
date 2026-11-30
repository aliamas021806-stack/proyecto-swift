// preview/lib/main.dart
// Punto de entrada del SIMULADOR iOS: la app dentro de un marco de iPhone y,
// al lado, un panel de auto-diagnóstico de las reglas críticas (§11).
//
// El código real de la app es CitasMedicas/ (SwiftUI) + Sources/CitasMedicasCore.
// Esto es el espejo navegable para revisarlo desde la laptop, sin Mac — y desde
// esta versión también habla con Firebase de verdad (REST), igual que la app.

import 'package:flutter/material.dart';
import 'app_shell.dart';
import 'demo_state.dart';

/// Parámetros de URL para abrir el simulador ya dentro de la app:
///   ?modo=local                  → fuerza datos de prueba (sin red)
///   ?rol=paciente|medico|admin   → SOLO en modo local
///   &tab=0|1|2                   → pestaña inicial
///   ?correo=...&clave=...        → entra directo contra Firebase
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

  runApp(PreviewApp(rolInicial: rol, pestanaInicial: tab));
}
