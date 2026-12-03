# 2. Integrantes del equipo

## 2.1 Integrantes

| # | Nombre y apellidos | Rol en el equipo |
|---|---|---|
| 1 | Alvarado Suarez, Alissa Milagro | Coordinación y app iOS (SwiftUI) |
| 2 | Cabeza Molina, Alejandra Constanza | App Android (Flutter) y CI/CD |
| 3 | Caro Saldaña, Joel Renato | Backend Firebase y modelo de datos |
| 4 | Gonzales Quintanilla, Jesús Abdel | Pruebas y documentación |
| 5 | Mozombite Pérez, Erick Limber | Autenticación y sesión de usuario |
| 6 | Rimarachin Ortiz, Yuli Estefani | Diseño de interfaz y experiencia de usuario |

> Si el proyecto lo hizo una sola persona, se deja una única fila y se indica
> «Trabajo individual» en la columna de rol.

## 2.2 Reparto de trabajo

| Área | Qué incluye | Responsable |
|---|---|---|
| Interfaz iOS | Pantallas SwiftUI, `NavigationStack`, `TabView` y navegación por rol | Alvarado Suarez, Alissa Milagro |
| Autenticación y sesión | Login y registro, resolución de rol, Keychain, sesión persistida | Mozombite Pérez, Erick Limber |
| Diseño de interfaz y experiencia de usuario | Paleta y tema, material de citas, estados de carga, error y vacío | Rimarachin Ortiz, Yuli Estefani |
| Interfaz Android | Pantallas Flutter, Material 3, adaptación a pantalla de teléfono | Cabeza Molina, Alejandra Constanza |
| Dominio y reglas | Paquete `CitasMedicasCore`: casos de uso y reglas §6 y §11 | Cabeza Molina, Alejandra Constanza |
| Datos y backend | Firestore por REST, Identity Toolkit, reglas de seguridad | Gonzales Quintanilla, Jesús Abdel |
| Pruebas | 115 pruebas Swift, 6 de interfaz y 28 pruebas Dart | Gonzales Quintanilla, Jesús Abdel |
| CI/CD | `.github/workflows/`: APK de Android e IPA de iOS (sin firma) | Cabeza Molina, Alejandra Constanza |
| Documentación | Carpeta `docs/` y `README.md` | Caro Saldaña, Joel Renato |

## 2.3 Metodología

- **Trabajo por requisitos numerados**: cada funcionalidad se implementa citando
  el número del documento de especificación (§6.4, §11.7, §13.8…), y cada regla
  tiene al menos una prueba automática que la verifica.
- **Commits pequeños y descriptivos**: el historial del repositorio muestra el
  avance por correcciones concretas (`fix(ios): …`, `fix(tests-ui): …`).
- **Verificación continua**: cada cambio en el código de la app iOS vuelve a
  compilar y a probar en GitHub Actions; cada cambio en la app Android vuelve a
  producir el APK.
- **Revisión por pares**: los cambios se revisan antes de integrarse en `main`.

## 2.4 Repositorio y entrega

| Dato | Valor |
|---|---|
| Repositorio | <https://github.com/aliamas021806-stack/proyecto-swift> |
| Rama de entrega | `main` |
| Documentación | carpeta [`docs/`](README.md) |
| APK (instalable en Android) | workflow **«Android · APK»** ▸ artefacto `citas-medicas-apk`, o [Releases ▸ v6.7.0](https://github.com/aliamas021806-stack/proyecto-swift/releases/tag/v6.7.0) |
| IPA (entrega, sin firma) | workflow **«iOS · IPA (sin firma)»** ▸ artefacto `CitasMedicas-ipa-unsigned` |
| Código de la app iOS (origen del IPA) | carpeta `CitasMedicas/` |
| Repositorio del IPA validado en clase | <https://github.com/CravApp/CitasMedicas> |

Los tres workflows están **activos** en `.github/workflows/`: `android-apk.yml`,
`ios.yml` e `ipa.yml`. Cómo lanzarlos y qué artefacto produce cada uno, en
[`03-workflows.md`](03-workflows.md). La relación entre este repositorio y el IPA
validado en clase, en [`04-relacion-ipa.md`](04-relacion-ipa.md).
