// preview/lib/main.dart
// Punto de entrada del SIMULADOR iOS: la app dentro de un marco de iPhone y,
// al lado, un panel de auto-diagnóstico de las reglas críticas (§11).
//
// El código real de la app es CitasMedicas/ (SwiftUI) + Sources/CitasMedicasCore.
// Esto es el espejo navegable para revisarlo desde la laptop, sin Mac.

import 'package:flutter/material.dart';
import 'app_shell.dart';

/// Parámetros de URL para abrir el simulador ya dentro de la app:
///   ?rol=paciente|medico|admin   → entra con esa cuenta demo (§15)
///   &tab=0|1|2                   → pestaña inicial
/// Ejemplo: /?rol=medico&tab=0  → Agenda del médico
void main() {
  final q = Uri.base.queryParameters;
  final rol = switch (q['rol']) {
    'paciente' || 'patient' => RolDemo.paciente,
    'medico' || 'doctor' || 'médico' => RolDemo.medico,
    'admin' => RolDemo.admin,
    _ => null,
  };
  final tab = int.tryParse(q['tab'] ?? '') ?? 0;
  runApp(PreviewApp(rolInicial: rol, pestanaInicial: tab));
}
