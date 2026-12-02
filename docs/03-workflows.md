# 3. Workflows de GitHub Actions

El repositorio tiene **dos** workflows y cada uno sirve para una cosa distinta.
Los dos se ejecutan gratis porque el repositorio es público.

| Workflow | Archivo | Runner | Para qué sirve |
|---|---|---|---|
| **iOS · build + tests** (activo) | `.github/workflows/ios.yml` | macOS (15-25 min) | Compila la app SwiftUI, corre los tests en simulador y guarda el `.xcresult`. **No compila Android.** |
| **Android · APK** (hay que activarlo) | `.github/workflows/android-apk.yml` | Linux (3-5 min) | Solo el APK: `flutter analyze`, `flutter test` y `flutter build apk`. Es mucho más rápido porque no instala un simulador de iPhone. |

### ¿Por qué el APK tiene su propio workflow?

Porque son dos cadenas de compilación independientes: iOS necesita **macOS**
(5-25 min) y Android se compila en **Linux** (3-5 min). Mezclarlas haría que cada
cambio en Android esperase a que arranque un Mac virtual, y al revés.

⚠️ **Estado actual:** `android-apk.yml` todavía **no está activo**: su borrador
está en `ci/android-apk.yml` y GitHub no ejecuta nada de ahí (solo lee
`.github/workflows/`). El motivo es que el token con el que se sube este
repositorio es una **GitHub App sin el permiso `workflows`**, y GitHub rechaza
cualquier push que cree o modifique archivos dentro de `.github/workflows/`.

**Para activarlo** (una sola vez, desde una cuenta con ese permiso):

```bash
mkdir -p .github/workflows
cp ci/android-apk.yml .github/workflows/android-apk.yml
git add .github/workflows/android-apk.yml
git commit -m "ci: activa el workflow del APK de Android"
git push
```

Mientras no se active, **el APK se descarga de la sección Releases** (§3.1), no
de la pestaña Actions.

---

## 3.1 El APK ya está publicado (método más rápido)

En la sección **Releases** del repositorio hay un release con los APK ya
compilados. Es la forma más rápida de descargarlo:

<https://github.com/aliamas021806-stack/proyecto-swift/releases/tag/v6.7.0>

| Archivo del release | Tamaño | Cuándo usarlo |
|---|---|---|
| `apk-citas-medicas-arm64-v8a.apk` | 16 MB | **Recomendado**: casi cualquier móvil actual. |
| `apk-citas-medicas-armeabi-v7a.apk` | 14 MB | Móviles antiguos de 32 bits. |
| `apk-citas-medicas-universal.apk` | 46 MB | Sirve para todos; úsalo si no sabes la arquitectura. |

---

## 3.2 Cómo generarlo tú mismo desde GitHub Actions (paso a paso)

La forma rápida y **ya disponible** es el release: no hay que esperar a que
termine ninguna compilación.

1. Entra en <https://github.com/aliamas021806-stack/proyecto-swift/releases/tag/v6.7.0>.
2. Baja el APK que necesites de la tabla de arriba.
3. Cópialo al teléfono, ábrelo y acepta **«Instalar apps desconocidas»**.

Si además quieres generarlo tú mismo desde GitHub Actions, primero hay que
**activar el workflow** (los comandos están al principio del documento, en el
apartado «¿Por qué el APK tiene su propio workflow?») y después:

1. Pestaña **Actions** ▸ **«Android · APK»** ▸ **Run workflow** ▸ rama `main`.
2. Espera a que termine en verde (≈3-5 min).
3. Entra en la ejecución y baja el artefacto **`citas-medicas-apk`**.
4. Dentro del ZIP hay cuatro archivos, uno por arquitectura.

| Archivo | Tamaño aproximado | Cuándo usarlo |
|---|---|---|
| `citas-medicas-arm64-v8a.apk` | ≈17 MB | **Recomendado**: casi cualquier móvil Android actual. |
| `citas-medicas-armeabi-v7a.apk` | ≈14 MB | Móviles antiguos de 32 bits. |
| `citas-medicas-x86_64.apk` | ≈18 MB | Emuladores de Android Studio. |
| `citas-medicas-universal.apk` | ≈48 MB | Sirve para todos; úsalo si dudas qué arquitectura tiene el teléfono. |

> El workflow se lanza **automáticamente** en cada `push` a `main` que toque la
> carpeta `app/` (o el propio `.github/workflows/android-apk.yml`). Los cambios
> en `CitasMedicas/`, `Sources/` o `Tests/` **no** lo lanzan: esos los cubre el
> workflow de iOS.

### Datos del APK

| Dato | Valor |
|---|---|
| Nombre que se ve en el teléfono | Citas Médicas |
| Paquete | `com.example.citas_medicas` |
| Versión | `6.7.0` (versionCode `1`) |
| Android mínimo | API 21 (Android 5.0) |
| Permisos | solo `INTERNET` |
| Firma | clave de depuración de Android |

### Sobre la firma

El APK va firmado con la **clave de depuración**: se instala en cualquier
teléfono, pero **no se puede subir a Google Play**. Si más adelante se necesita
publicar, hay que crear un keystore propio, guardarlo como *secret* del
repositorio y añadir la configuración de firma en
`app/android/app/build.gradle.kts`. No se hizo porque el objetivo de la entrega
es un APK instalable y verificable, no una publicación en la tienda.

---

## 3.3 Workflow «iOS · build + tests»

No produce un archivo instalable en el iPhone (eso exige firma de Apple), pero
**sí demuestra que el proyecto compila y que las reglas de negocio se cumplen**:

1. `swift build` — compila el paquete `CitasMedicasCore`.
2. `swift test` — **115 pruebas** del núcleo (reglas §6.4, §11.4-§11.7, etc.).
3. `xcodegen generate` — crea `CitasMedicas.xcodeproj` a partir de `project.yml`.
4. `xcodebuild build` — compila al app SwiftUI para el simulador, sin firma.
5. `xcodebuild test` — **6 pruebas de interfaz** en un simulador de iPhone 16.
6. Sube el artefacto `ios-test-results` con el `.xcresult`.

### Cómo lanzarlo

Pestaña **Actions** ▸ **«iOS · build + tests»** ▸ **«Run workflow»**. Tarda unos
15-20 minutos porque el runner de macOS tiene que instalar XcodeGen.

---

## 3.4 Qué se comprueba en cada ejecución

| Comprobación | Dónde | Resultado esperado |
|---|---|---|
| Compila el núcleo Swift | `swift build` | sin errores |
| Reglas de negocio del núcleo | `swift test` | 115 / 115 |
| Compila la app SwiftUI | `xcodebuild build` | sin errores |
| Interfaz en simulador | `xcodebuild test` | 6 / 6 |
| Análisis estático Dart | `flutter analyze` | sin avisos |
| Reglas del espejo funcional | `flutter test` | 28 / 28 |
| APK instalable | `flutter build apk --release` | artefacto `citas-medicas-apk` (workflow **Android · APK**) |

---

## 3.5 Si un workflow falla

1. Abre la ejecución en **Actions** y despliega el paso en rojo: el mensaje de
   error está en el log de ese paso.
2. Los errores de compilación indican `archivo:línea: error: descripción`.
3. Si el fallo está en un test, la última línea del log dice cuántos pasaron y
   cuál falló con su aserción.
4. Para volver a intentarlo: botón **«Re-run jobs»** en la misma ejecución.

Los dos workflows se pueden lanzar a mano cuando se quiera; no dependen de que
haya cambios en el código.
