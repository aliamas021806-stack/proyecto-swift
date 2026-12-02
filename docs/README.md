# Citas Médicas — documentación del proyecto

Aplicación de gestión de citas médicas con tres roles (paciente, médico y
administrador). Este repositorio contiene la app para **Android (Flutter)** y la
app para **iOS (SwiftUI)**, que comparten las mismas reglas de negocio y el mismo
Firebase.

| Documento | Contenido |
|---|---|
| [`01-funciones.md`](01-funciones.md) | Qué hace la aplicación: pantallas, roles, reglas de negocio y modelo de datos. |
| [`02-integrantes.md`](02-integrantes.md) | Integrantes del equipo, roles de trabajo y metodología. |
| [`03-workflows.md`](03-workflows.md) | Los tres workflows de GitHub Actions: cómo ejecutarlos y descargar el APK o el IPA. |
| [`04-relacion-ipa.md`](04-relacion-ipa.md) | **Relación con el IPA validado en clase**: repositorio de origen (`CravApp/CitasMedicas`), qué se conserva, qué cambió y cómo generar un IPA de esta versión. |
| [`05-fuentes.md`](05-fuentes.md) | Fuentes, librerías y documentación consultada. |

---

## Qué hay en el repositorio

```
.
├─ app/                     ← app Android (Flutter) → genera el APK
├─ CitasMedicas/            ← app iOS (SwiftUI)
├─ Sources/CitasMedicasCore ← lógica pura compartida por iOS (Swift puro)
├─ Tests/                   ← 115 pruebas Swift + 6 pruebas de interfaz
├─ preview/                 ← espejo web navegable del mismo código Dart
├─ ci/                      ← borradores de los workflows (copia de los activos)
├─ docs/                    ← esta documentación
└─ .github/workflows/       ← los tres workflows activos: ios, android-apk e ipa
```

## Estado verificado (última ejecución de los workflows)

| Comprobación | Resultado |
|---|---|
| `swift build` + `swift test` (iOS) | **115 tests, 0 fallos** |
| `xcodebuild build` (app SwiftUI, sin firma) | **correcto** |
| `xcodebuild test` en simulador iPhone 16 | **6 tests de interfaz, 0 fallos** |
| `flutter analyze` (Android) | **sin avisos** |
| `flutter test` (Android) | **28 tests, 0 fallos** |
| `flutter build apk --release` | **APK generado** |
| `xcodebuild archive -sdk iphoneos` + `zip Payload/` | **IPA generado** (`CitasMedicas_Unsigned.ipa`) |

## Cuentas de prueba

| Rol | Correo | Contraseña |
|---|---|---|
| Administrador | `admin.demo01@example.com` | `123456` |
| Médico | `medico.demo02@example.com` | `111111` |
| Paciente | usar «Regístrate» en el login | — |

En **modo demo** (sin credenciales de Firebase) las tres cuentas existen y la app
es totalmente navegable. Con Firebase son cuentas reales del proyecto
`citas-medicas-e19ca`.
