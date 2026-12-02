# 5. Fuentes

## 5.1 Documentación del curso

- **«PROMPT MAESTRO»** — documento de especificación de la app «Citas Médicas»
  v6.7. De ahí salen los requisitos numerados que el código cita como §3.3,
  §6.1, §6.4, §6.7, §6.8, §11.4-§11.7, §13.8 y §15. Las pruebas automáticas
  citan esos mismos números para que se pueda comprobar la trazabilidad.
- **IPA validado en clase** — build de la app iOS generado por el profesor. Este
  repositorio contiene el código del que procede (ver
  [`04-relacion-ipa.md`](04-relacion-ipa.md)).

## 5.2 Tecnologías y librerías

| Fuente | Uso |
|---|---|
| [Flutter 3.35.4](https://docs.flutter.dev) | Framework de la app Android. |
| [Dart 3.9.2](https://dart.dev/guides) | Lenguaje de la app Android. |
| [Material Design 3](https://m3.material.io) | Sistema de diseño de la interfaz. |
| [`http` 1.5.0](https://pub.dev/packages/http) | Cliente HTTP para hablar con Firebase por REST. |
| [Apple SwiftUI](https://developer.apple.com/documentation/swiftui) | Interfaz de la app iOS. |
| [SwiftData](https://developer.apple.com/documentation/swiftdata) | Persistencia local en iOS (offline first). |
| [Swift Package Manager](https://www.swift.org/package-manager/) | Paquete `CitasMedicasCore`. |
| [XcodeGen](https://github.com/yonaskolb/XcodeGen) | Genera `CitasMedicas.xcodeproj` desde `project.yml`. |
| [XCTest](https://developer.apple.com/documentation/xctest) | Pruebas unitarias y de interfaz en iOS. |
| [github.com/subosito/flutter-action](https://github.com/subosito/flutter-action) | Instala Flutter en los runners de GitHub. |
| [docs.github.com/actions](https://docs.github.com/actions) | Workflows, artefactos y `GITHUB_STEP_SUMMARY`. |

## 5.3 Firebase (usado por REST, sin SDK)

| Fuente | Uso |
|---|---|
| [Identity Toolkit REST API](https://cloud.google.com/identity-platform/docs/reference/rest) | Registro, inicio de sesión y renovación de token. |
| [Firestore REST API v1](https://cloud.google.com/firestore/docs/reference/rest) | Lectura, consulta (`runQuery`), escritura y `PATCH` con `updateMask`. |
| [Firestore Security Rules](https://firebase.google.com/docs/firestore/security/get-started) | Reglas por documento: cada usuario solo accede a lo suyo. |
| [Google Cloud: claves de API](https://cloud.google.com/docs/authentication/api-keys) | Restringir la clave web por dominio y por API. |

Proyecto de Firebase compartido con la app Android original:
`citas-medicas-e19ca`.

## 5.4 Seguridad y buenas prácticas consultadas

- [OWASP Mobile Application Security](https://mas.owasp.org) — almacenamiento de
  tokens, gestión de sesión y validación de entrada.
- [Apple: Keychain Services](https://developer.apple.com/documentation/security/keychain_services)
  — los tokens se guardan en el Keychain, nunca en `UserDefaults`.
- [Android: permisos en el manifiesto](https://developer.android.com/guide/topics/manifest/uses-permission-element)
  — la app solo declara `INTERNET`.
- [Flutter: build y release de Android](https://docs.flutter.dev/deployment/android)
  — `flutter build apk --release` y `--split-per-abi`.

## 5.5 Datos y contenidos

- **Datos de prueba y cuentas demo**: creados por el equipo dentro del proyecto
  de Firebase del curso. No hay datos de pacientes reales.
- **Iconografía**: iconos del paquete `cupertino_icons` y del catálogo Material
  incluido con Flutter.
- **Tipografías**: las del sistema (Roboto en Android, San Francisco en iOS).

> Las imágenes y textos de la aplicación son de elaboración propia. No se ha
> usado material con licencia de terceros que requiera atribución.
