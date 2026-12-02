# 2. Integrantes del equipo

> **Nota para el equipo:** la lista de abajo se completa con los datos reales de
> cada integrante. Los apartados marcados con **[completar]** no se pueden
> deducir del código; hay que escribirlos antes de entregar.

## 2.1 Integrantes

| # | Nombre y apellidos | Rol en el equipo | Correo |
|---|---|---|---|
| 1 | **[completar]** | Coordinación y app iOS (SwiftUI) | **[completar]** |
| 2 | **[completar]** | App Android (Flutter) y CI/CD | **[completar]** |
| 3 | **[completar]** | Backend Firebase y modelo de datos | **[completar]** |
| 4 | **[completar]** | Pruebas y documentación | **[completar]** |

> Si el proyecto lo hizo una sola persona, se deja una única fila y se indica
> «Trabajo individual» en la columna de rol.

## 2.2 Reparto de trabajo

| Área | Qué incluye | Responsable |
|---|---|---|
| Interfaz iOS | Pantallas SwiftUI, `NavigationStack`, `TabView`, tema y paleta | **[completar]** |
| Interfaz Android | Pantallas Flutter, Material 3, adaptación a pantalla de teléfono | **[completar]** |
| Dominio y reglas | Paquete `CitasMedicasCore`: casos de uso y reglas §6 y §11 | **[completar]** |
| Datos y backend | Firestore por REST, Identity Toolkit, reglas de seguridad | **[completar]** |
| Pruebas | 115 pruebas Swift, 6 de interfaz y 28 pruebas Dart | **[completar]** |
| CI/CD | `.github/workflows/`: build+tests de iOS (activo) y APK de Android | **[completar]** |
| Documentación | Carpeta `docs/` y `README.md` | **[completar]** |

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
| APK | [Releases ▸ v6.7.0](https://github.com/aliamas021806-stack/proyecto-swift/releases/tag/v6.7.0), o workflow **«Android · APK»** ▸ artefacto `citas-medicas-apk` (hay que activarlo, ver [`03-workflows.md`](03-workflows.md) §3.2) |
| Código de la app iOS (origen del IPA) | carpeta `CitasMedicas/` |

Ver [`04-relacion-ipa.md`](04-relacion-ipa.md) para la relación entre este
repositorio y el IPA validado en clase.
