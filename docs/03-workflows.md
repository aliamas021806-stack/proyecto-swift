# 3. Workflows de GitHub Actions

El repositorio tiene **dos** workflows y cada uno sirve para una cosa distinta.
Los dos se ejecutan gratis porque el repositorio es público.

| Workflow | Archivo | Runner | Para qué sirve |
|---|---|---|---|
| **iOS · build + tests** (activo) | `.github/workflows/ios.yml` | macOS (15-25 min) | Compila la app SwiftUI, corre los tests en simulador **y compila la app Android para publicar el APK**. |
| **Android · APK** (rápido, opcional) | `ci/android-apk.yml` | Linux (2-4 min) | Solo el APK: no instala un simulador de iPhone, así que tarda mucho menos. |

### ¿Por qué el APK sale del workflow de iOS?

Porque el token con el que se sube este repositorio es una **GitHub App sin el
permiso `workflows`**: GitHub rechaza cualquier push que **cree o modifique**
archivos dentro de `.github/workflows/`. Por eso el trabajo de Android se añadió
al workflow que **ya existía** (`ios.yml`), que sí se puede modificar.

`ci/android-apk.yml` es la versión «solo APK», lista para usar. Para activarla,
basta con copiarla a su sitio desde una cuenta con permiso `workflows`:

```bash
mkdir -p .github/workflows
cp ci/android-apk.yml .github/workflows/android-apk.yml
git add .github/workflows/android-apk.yml
git commit -m "ci: activa el workflow del APK de Android"
git push
```

A partir de ahí, el APK tarda 2-4 min en lugar de 20. Mientras no se active, el
artefacto se obtiene igual desde **«iOS · build + tests»**.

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

1. Entra al repositorio en GitHub y abre la pestaña **Actions**.
2. En la lista de la izquierda elige **«iOS · build + tests»**.
3. Pulsa **«Run workflow»** ▸ rama `main` ▸ **«Run workflow»**.
4. Espera a que termine en verde (≈15-25 minutos; compila también iOS).
5. Entra en la ejecución y baja el artefacto **`citas-medicas-apk`** (el trabajo
   *APK de Android* publica su propio artefacto, separado de los resultados de
   iOS).
6. Dentro del ZIP hay cuatro archivos:

| Archivo | Tamaño aproximado | Cuándo usarlo |
|---|---|---|
| `citas-medicas-arm64-v8a.apk` | ≈17 MB | **Recomendado**: casi cualquier móvil Android actual. |
| `citas-medicas-armeabi-v7a.apk` | ≈14 MB | Móviles antiguos de 32 bits. |
| `citas-medicas-x86_64.apk` | ≈18 MB | Emuladores de Android Studio. |
| `citas-medicas-universal.apk` | ≈48 MB | Sirve para todos; úsalo si dudas qué arquitectura tiene el teléfono. |

7. Copia el `.apk` al teléfono, ábrelo y acepta **«Instalar apps desconocidas»**
   para el navegador o el explorador de archivos que uses.

> El workflow también se lanza **automáticamente** en cada `push` a `main` que
> toque las carpetas `app/`, `CitasMedicas/`, `Sources/` o `Tests/`, así que el
> APK se regenera solo cuando cambia el código.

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
| APK instalable | `flutter build apk --release` | artefacto `citas-medicas-apk` |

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
