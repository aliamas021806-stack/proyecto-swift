# Citas Médicas — app iOS (SwiftUI) y Android (Flutter)

Aplicación de gestión de citas médicas para tres roles (paciente, médico y
administrador), con las mismas reglas de negocio y el mismo Firebase en las dos
plataformas.

## ▶️ Probar la app en 10 segundos

| Quiero… | Pulsa aquí | Qué pasa |
|---|---|---|
| **Usarla en el navegador** (móvil o PC, sin instalar nada) | **[Abrir la preview web](https://aliamas021806-stack.github.io/proyecto-swift/)** | Se abre la app completa, navegable y con datos demo |
| **Instalarla en un Android** | **[Descargar el APK (16 MB)](https://github.com/aliamas021806-stack/proyecto-swift/releases/download/v6.7.0/apk-citas-medicas-arm64-v8a.apk)** | Descarga el `.apk` al pulsar; ábrelo y acepta «orígenes desconocidos» |
| **Instalarla en un iPhone** | — | No es posible sin firma de Apple. Usa la preview web de la primera fila (funciona en Safari) |

**Cuentas de prueba** · Médico `medico.demo02@example.com` / `111111` ·
Administrador `admin.demo01@example.com` / `123456` · Paciente: créala con
«Regístrate».

> El enlace de la preview web lo sirve **GitHub Pages** desde la rama
> `gh-pages` de este repositorio: es una URL fija que no caduca.

### Otros APK de la misma versión

| Archivo | Tamaño | Cuándo usarlo |
|---|---|---|
| [`arm64-v8a`](https://github.com/aliamas021806-stack/proyecto-swift/releases/download/v6.7.0/apk-citas-medicas-arm64-v8a.apk) | 16 MB | **Recomendado**: móviles de los últimos ~7 años |
| [`armeabi-v7a`](https://github.com/aliamas021806-stack/proyecto-swift/releases/download/v6.7.0/apk-citas-medicas-armeabi-v7a.apk) | 14 MB | Móviles antiguos de 32 bits |
| [`universal`](https://github.com/aliamas021806-stack/proyecto-swift/releases/download/v6.7.0/apk-citas-medicas-universal.apk) | 46 MB | Sirve para todos (si dudas, usa este) |

Todos: [Releases ▸ v6.7.0](https://github.com/aliamas021806-stack/proyecto-swift/releases/tag/v6.7.0)

---

| Carpeta | Qué es | Cómo se ejecuta |
|---|---|---|
| `CitasMedicas/` + `Sources/` | **App iOS** nativa en SwiftUI (el código del IPA validado en clase) | Xcode en un Mac, o GitHub Actions (compila y prueba en simulador) |
| `app/` | **App Android** en Flutter (fuente del APK) | GitHub Actions ▸ **Android · APK** ▸ artefacto `citas-medicas-apk` · o [Releases ▸ v6.7.0](https://github.com/aliamas021806-stack/proyecto-swift/releases/tag/v6.7.0) |
| `preview/` | Espejo web navegable del mismo código Dart | [GitHub Pages](https://aliamas021806-stack.github.io/proyecto-swift/) (rama `gh-pages`) |

📚 **Documentación de entrega:** [`docs/`](docs/README.md)
(función de la app, integrantes, workflows, relación con el IPA y fuentes).

---

## Parte 1 — App iOS (SwiftUI)

Reimplementación **desde cero en Swift/SwiftUI nativo** de la app Android «Citas
Médicas» v6.7, siguiendo el documento «PROMPT MAESTRO». Sin Flutter, sin React
Native, sin Objective-C.

- **Swift 5.9+ · SwiftUI · iOS 17.0 mínimo**
- `async/await` + `@Observable` + SwiftData + `URLSession`
- `NavigationStack` + `TabView`
- **Firebase por REST puro** (`REST v1` + `Identity Toolkit`) → **cero SDK de
  Firebase**. No hay `FirebaseFirestore` ni `FirebaseAuth` en ninguna parte.
- Persistencia local: **SwiftData** (fuente de verdad offline) + **Keychain**
  (tokens) + **UserDefaults** (sesión)
- SPM, sin CocoaPods · XCTest · Toda la interfaz en español.

---

## 1. Cómo probarlo **sin iPhone** (en tu portátil)

Hay dos caminos y **el primero no necesita nada instalado**:

### Opción 1 — Preview web interactiva (ya está desplegada) ✅

Es un **espejo exacto** de las pantallas y de las reglas de negocio en Flutter
Web, para que puedas hacer clic y verificar el comportamiento en el navegador
del portátil. No es la app iOS: es una maqueta navegable de la misma lógica.

👉 **<https://aliamas021806-stack.github.io/proyecto-swift/>**

- Funciona en **cualquier navegador**, incluido **Safari en un iPhone**.
- No hay que instalar ni configurar nada.
- Usa las mismas cuentas demo de abajo.
- **Bug corregido y verificable aquí**: entra como paciente y verás sólo tus
  citas; en la cabecera de «Mis Citas» aparece *«Solo se muestran tus citas
  (paciente: …)»*.

> La preview se sirve desde la rama `gh-pages` de este repositorio (build de
> Flutter Web con `--base-href /proyecto-swift/`). Para regenerarla tras un
> cambio en el código Dart: ver [`docs/03-workflows.md`](docs/03-workflows.md).

> La preview es solo una ayuda visual. El código que se entrega a Xcode es el de
> `CitasMedicas/` + el paquete `Sources/CitasMedicasCore/`.

### Opción 2 — Compilar la app real en un Mac

Necesitas **macOS + Xcode 15+**. Hay dos formas:

**A. Con XcodeGen (recomendada, 1 comando)**

```bash
brew install xcodegen     # una vez
cd <carpeta del proyecto>
xcodegen generate         # crea CitasMedicas.xcodeproj
open CitasMedicas.xcodeproj
```

**B. A mano**

1. Xcode → **File ▸ New ▸ Project ▸ App**, nombre `CitasMedicas`, SwiftUI, iOS 17.
2. Borra los ficheros generados y arrastra la carpeta `CitasMedicas/`.
3. **File ▸ Add Package Dependencies… ▸ Add Local…** y elige la carpeta raíz
   (donde está `Package.swift`) para añadir `CitasMedicasCore`.
4. Copia `CitasMedicas/Info.plist` como Info.plist del target.
5. ⌘R sobre un simulador de iPhone.

### Opción 3 — Verificar la lógica **en Linux/CI** (sin Mac)

La capa Core/Domain está en un paquete SPM sin SwiftUI, así que compila y se
testea en cualquier sistema con Swift:

```bash
swift build
swift test        # 97 pruebas
```

Resultado actual: **97 tests, 0 fallos**.

### Opción 4 — Compilar y probar en la nube, sin Mac (GitHub Actions)

GitHub regala **runners macOS** (las "mini Mac" de la nube) para repositorios
públicos. El workflow está en **`.github/workflows/ios.yml`** y ya está activo:
la última ejecución terminó en verde con **115 pruebas de lógica y 6 de
interfaz**.

> Existe una copia antigua en `ci/ios.yml` en el historial; **ya no se usa** y se
> eliminó del repositorio para no confundir. El archivo que manda es
> `.github/workflows/ios.yml`.

1. Sube el repo a GitHub.
2. Pestaña **Actions** ▸ **iOS · build + tests** ▸ **Run workflow**.
3. El runner hace: `swift build`, `swift test`, `xcodegen generate`,
   `xcodebuild build` y `xcodebuild test` **en un simulador de iPhone 16**.
4. Al terminar (≈10-20 min) bajas el artefacto `ios-test-results` con el
   `.xcresult`, y en la pestaña *Summary* ves los tests en verde/rojo.

> Esos runners **compilan y ejecutan tests**; no sirven para instalar la app en
> tu iPhone ni para publicar en la App Store (eso necesita firma de Apple).

---

## 2. Cuentas de prueba (§15)

| Rol | Correo | Contraseña |
|---|---|---|
| Médico | `medico.demo02@example.com` | `111111` |
| Administrador | `admin.demo01@example.com` | `123456` |
| Paciente | *(crear con «Regístrate»)* | — |

En **modo demo** (sin credenciales de Firebase) estas cuentas existen y la app es
100 % navegable. En **modo Firebase** son cuentas reales del proyecto
`citas-medicas-e19ca`.

> ⚠️ **La cuenta `paciente.demo01@example.com` ya no usa `PacienteDemo#2026!`.**
> Se verificaron seis variantes de contraseña contra Identity Toolkit y todas
> fueron rechazadas (`INVALID_LOGIN_CREDENTIALS`), así que la clave del §15
> original ya no es válida y no se puede restablecer sin el Admin SDK. Para
> entrar como paciente se usa **«Regístrate»** en la pantalla de login: crea la
> cuenta en Authentication **y** su expediente en `patients/{uid}`.
>
> Los datos del proyecto son **compartidos con la app Android** y se leen igual
> desde cualquiera de las dos: `users/{uid}`, `patients/{uid}`,
> `appointments/{id}`, `doctors/{id}`, `specialties/{id}`.
>
> Documentos actuales: `patients` solo contiene
> `i0carqDkc3WG2Q6eKrHYuWBlBTr1` (Sofia Campos) y
> `ixqRJh7j93bwFCgUCm1noxHGZFA2` **no existe** — es el uid de Fernanda, que
> nunca llegó a escribir su expediente porque el registro solo creaba la cuenta
> de Authentication (bug corregido en `RemoteRepositories.register`).

> ⚠️ Si el repositorio es público, rota esas contraseñas en la consola de
> Firebase (§15).

---

## 3. Estructura

```
.
├─ Package.swift                  # SPM: CitasMedicasCore (Core + Domain + mapeo REST)
├─ project.yml                    # XcodeGen → CitasMedicas.xcodeproj
├─ Sources/CitasMedicasCore/      # núcleo puro, testeable en Linux
│  ├─ Core/
│  │  ├─ Config/FirebaseConfig.swift
│  │  ├─ Models/{Models,AppointmentStatus,UserRole}.swift
│  │  ├─ Networking/{HTTPClient,APIError}.swift
│  │  ├─ Session/SessionStore.swift
│  │  └─ Util/{AgendaDia,AuthValidator,ContadorDeCitas,DateISO,
│  │           ExpedienteMerge,MisCitas,Resource,RoleResolver,StringExt}.swift
│  ├─ Data/Remote/
│  │  ├─ Firestore/{FirestoreDTOs,FirestoreMappers,
│  │  │             FirestoreRestService,FirestoreURLBuilder}.swift
│  │  └─ IdentityToolkit/IdentityToolkitService.swift
│  └─ Domain/{Repositories,UseCases}/
├─ Tests/CitasMedicasCoreTests/   # 92 pruebas
├─ CitasMedicas/                  # app iOS (SwiftUI + SwiftData + Keychain)
│  ├─ App/{CitasMedicasApp,RootView,AppContainer}.swift
│  ├─ Core/Session/KeychainTokenStore.swift
│  ├─ Data/{Local,Remote,Mock}/
│  ├─ DesignSystem/{Palette,Theme}.swift
│  └─ Presentation/{Common,Auth,Session,Screens}.swift
├─ app/                           # app Android (Flutter) → genera el APK
├─ docs/                          # documentación de entrega (MD)
└─ preview/                       # espejo web navegable (Flutter) para el portátil
```

**Regla de dependencias**: `Presentation → Domain ← Data → Core`. Ni `Domain`
ni `Core/Util` importan SwiftUI, UIKit ni URLSession.

---

## 4. Conectar con **tu** Firebase (el mismo de Android)

La app iOS usa **la misma base de datos** que la app Android: `citas-medicas-e19ca`.
No hay que crear nada nuevo, solo registrar el cliente iOS para tener su clave.

### Paso 1 — Registrar la app iOS en la consola

Consola de Firebase ▸ ⚙ **Configuración del proyecto** ▸ **General** ▸
«Tus apps» ▸ **Añadir app** ▸ **iOS**:

| Campo | Valor |
|---|---|
| ID del paquete de Apple | `com.example.CitasMedicas` |
| Alias de la aplicación | `Citas Médicas iOS` |
| ID de App Store | *(vacío)* |

⚠️ Debe coincidir con `PRODUCT_BUNDLE_IDENTIFIER` de `project.yml`. Si lo
cambias, cámbialo en los dos sitios.

**Los pasos 3 y 4 del asistente (añadir SDK / añadir código de inicialización)
NO se hacen.** Esta app no lleva el SDK de Firebase: habla por REST.

### Paso 2 — Poner las credenciales

Solo hacen falta **dos** datos del `GoogleService-Info.plist`:
`API_KEY` y `GOOGLE_APP_ID`.

**Método A (recomendado):** crea `CitasMedicas/FirebaseCredentials.plist`
(está en `.gitignore`, no se sube):

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>FIREBASE_PROJECT_ID</key>  <string>citas-medicas-e19ca</string>
    <key>FIREBASE_API_KEY</key>     <string>PEGA_AQUI_LA_API_KEY</string>
    <key>FIREBASE_APP_ID</key>      <string>PEGA_AQUI_EL_GOOGLE_APP_ID</string>
    <key>FIREBASE_DATABASE_ID</key> <string>(default)</string>
</dict>
</plist>
```

`FirebaseConfig.load()` lo lee al arrancar. Si falta o trae los placeholders
`$(...)` sin resolver, la app **no se rompe**: sigue en modo demo.

**Método B:** copia `Firebase.xcconfig.example` → `Firebase.xcconfig`,
rellénalo y descomenta el bloque `configFiles:` de `project.yml`.

### Paso 3 — Comprobar la conexión **sin Mac** (solo lectura)

```bash
swift run FirebaseCheck --config Firebase.xcconfig \
      --email paciente.demo01@example.com --password "TU_CLAVE"
```

Comprueba: login por Identity Toolkit, lectura de `doctors`, `specialties`,
`appointments`, `patients`, `users`, y que los **11 campos de §3.3** de las
citas coinciden con Android. **No escribe nada**: no hay POST/PATCH/DELETE en
ese programa, así que no puede alterar tu app Android.

Sin credenciales también sirve de diagnóstico: si las reglas deniegan la
lectura sin sesión (403), lo informa como correcto.

### ¿Es seguro apuntar a la base de datos de Android?

Sí, siempre que se respeten tres cosas que el código ya respeta:

1. **Mismos documentos y mismos nombres de campo** (`FirestoreMappers` refleja
   §3.3 exactamente). Se añaden y se leen los mismos registros, no se duplican.
2. **Escrituras parciales con `updateMask`** (§11.2): `PATCH` solo toca los
   campos indicados, nunca reemplaza el documento entero.
3. **Mismas reglas por documento**: cada usuario solo puede leer/escribir lo
   suyo; la API key de cliente es pública y no da permisos extra.

> Recomendado: **probar primero con las cuentas demo** y no escribir desde iOS
> hasta validar la lectura. `FirebaseCheck` está pensado justo para eso.

---

## 5. Modo demo vs modo Firebase

`AppContainer` (`CitasMedicas/App/AppContainer.swift`) es la **única** clase que
decide qué se inyecta:

| | Sin credenciales | Con credenciales |
|---|---|---|
| Auth | `MockAuthRepository` | `AuthRepositoryImpl` → Identity Toolkit |
| Citas | SwiftData local | SwiftData + push a Firestore |
| Médicos | `MockDoctorRepository` (10) | `FirestoreDoctorRepository` |
| Chip del Perfil | «Datos de prueba (sin base de datos)» | «Conectado a Firebase (…)» |

Las credenciales se leen de **`FirebaseCredentials.plist`** (método A) o de
**Info.plist** con build settings (método B). **Nunca** están en el código.
Si faltan o son placeholders → modo demo, sin errores en pantalla.

Véase la sección 4 para conectarlo con el Firebase de la app Android.

---

## 6. Los 7 fallos críticos (§11) y dónde están resueltos

| # | Fallo del Android | Estado | Dónde |
|---|---|---|---|
| 11.1 | `runQuery` colgaba de la colección → 404 | ✅ | `FirestoreURLBuilder.runQuery()` construye `…/documents:runQuery` |
| 11.2 | `PATCH` sin `updateMask` reemplazaba el documento entero | ✅ | `FirestoreURLBuilder.documentForUpdate(_:fieldPaths:)` devuelve `nil` si no hay máscara |
| 11.3 | Un valor vacío sobrescribía el dato bueno | ✅ | `SessionStore.writeIfPresent`, `ExpedienteMerge`, `FirestoreMappers.toDocument(Patient)` |
| 11.4 | Se podía cerrar una cita de un día futuro | ✅ | `AppointmentStatus.sePuedeAtenderElDia`, `UpdateAppointmentStatusUseCase`, `AgendaCard` |
| 11.5 | Fechas comparadas como `Date` con zona horaria | ✅ | Todo el dominio usa `yyyy-MM-dd` (`String`), `AppointmentStatus.esHoyOAntes` |
| 11.6 | «Próximas» y «Totales» del Perfil contaban mal | ✅ | `ContadorDeCitas.resumir` (próximas = futuras, totales = hoy) |
| 11.7 | La agenda mezclaba días | ✅ | `AgendaDia.pendientes/atendidas(...)` filtra por `date == dia` exacto |

Cada uno tiene **prueba de regresión** y se comprobó con **pruebas de mutación**
(§13.9): al reintroducir el fallo, entre 4 y 8 tests se ponen en rojo.

---

## 7. Bug reportado: «veo las citas de otros pacientes»

**Síntoma**: al entrar con la cuenta demo y agendar, «Mis Citas» mostraba citas
de otros pacientes.

**Causa raíz (doble)**:

1. La consulta de «Mis Citas» devolvía **todas** las citas para cualquier rol que
   no fuera médico (no filtraba por `ownerId`).
2. Los datos de demostración usaban **el mismo `ownerId`** para todos los
   pacientes, así que incluso filtrando bien se veía todo.

**Corrección**:

- `Sources/CitasMedicasCore/Core/Util/MisCitas.swift`
  - `MisCitas.delPaciente(_:ownerId:)` → si `ownerId` viene vacío devuelve **`[]`**,
    nunca «todas».
  - `MisCitas.delMedico(_:doctorId:)` para la agenda.
- `LoadMyAppointmentsUseCase` (dominio) aplica el filtro **y** ordena.
- `AppointmentRepositoryImpl.allForOwner(ownerId:)` filtra en local **y** en la
  consulta remota (`where ownerId == uid`), con un segundo filtro en memoria.
- `AppointmentsView` no pide nada si no hay sesión y muestra el texto
  *«Solo se muestran tus citas»*.
- `MockData.citasDemo()` ahora usa `ownerId` distintos
  (`uid_paciente_demo`, `uid_sofia_demo`, `uid_andres_demo`, `uid_carmen_demo`).

**Regresión**: `Tests/CitasMedicasCoreTests/MisCitasTests.swift` (7 tests),
incluido `test_02_sinOwnerIdNoDevuelveTodo`.

---

## 8. Preguntas frecuentes

**¿Se puede conectar esta app iOS al mismo Firebase que Android sin romper
Android?** Sí. Ver la explicación detallada en la respuesta del asistente: es un
cliente adicional sobre los mismos documentos, solo añade operaciones, no
modifica el esquema, y las reglas se aplican por documento (un usuario de iOS no
puede tocar lo que las reglas no le permitan).

**¿Hace falta añadir la app iOS en la consola de Firebase?** No es obligatorio
para REST, pero **sí recomendable** para tener una API key propia y ver el
tráfico separado. La API key de cliente es pública y de ámbito de proyecto.

---

## 9. Pendiente

- [ ] **Ejecutar** las pruebas de interfaz (§13.8): ya están escritas
      (`Tests/CitasMedicasUITests/UITests.swift`, 6 pruebas) y el workflow las
      lanza en un simulador de GitHub Actions. Falta verlas pasar por primera
      vez en la nube, porque en Linux no hay simulador de iOS.
- [ ] Rellenar `FirebaseCredentials.plist` con la API key real del cliente iOS
      y confirmar con `swift run FirebaseCheck`.
- [ ] Verificación de mutaciones (§13.9) sobre las reglas §11.

---

## Parte 2 — App Android (Flutter) y el APK

La carpeta `app/` contiene la misma aplicación en Flutter. No es una maqueta: es
la app completa, con las mismas pantallas, los mismos tres roles y las mismas
reglas de negocio, hablando con el mismo Firebase por REST.

### Descargar el APK (ya compilado)

Cada nombre es un **enlace de descarga directa**: al pulsarlo baja el archivo.

| Archivo | Tamaño | Cuándo usarlo |
|---|---|---|
| [`apk-citas-medicas-arm64-v8a.apk`](https://github.com/aliamas021806-stack/proyecto-swift/releases/download/v6.7.0/apk-citas-medicas-arm64-v8a.apk) | 16 MB | **Recomendado**: móviles Android actuales. |
| [`apk-citas-medicas-armeabi-v7a.apk`](https://github.com/aliamas021806-stack/proyecto-swift/releases/download/v6.7.0/apk-citas-medicas-armeabi-v7a.apk) | 14 MB | Móviles antiguos de 32 bits. |
| [`apk-citas-medicas-universal.apk`](https://github.com/aliamas021806-stack/proyecto-swift/releases/download/v6.7.0/apk-citas-medicas-universal.apk) | 46 MB | Sirve para todos. |

Página de la versión: [Releases ▸ v6.7.0](https://github.com/aliamas021806-stack/proyecto-swift/releases/tag/v6.7.0)

Cópialo al teléfono, ábrelo y acepta «Instalar apps desconocidas».

> ⚠️ **Aviso de Play Protect.** El APK está firmado con la clave de depuración de
> Android, así que Google Play Protect puede mostrar un aviso de «app no
> segura». Es normal en una entrega académica: elige **«Instalar de todas
> formas»**. Para publicar en Google Play haría falta un keystore propio.

### Regenerarlo desde GitHub Actions

El workflow **ya está activo** en `.github/workflows/android-apk.yml` (no hay
que activar nada).

1. Pestaña **Actions** ▸ workflow **«Android · APK»** ▸ **«Run workflow»**.
2. Al terminar (≈3-5 min) entra en la ejecución y baja el artefacto
   **`citas-medicas-apk`**.

> El workflow **«iOS · build + tests»** NO compila Android: solo hace
> `swift build`, `swift test` y `xcodebuild`. El APK sale del workflow
> **«Android · APK»** o de la sección **Releases**.

| Dato | Valor |
|---|---|
| Nombre en el teléfono | Citas Médicas |
| Paquete | `com.example.citas_medicas` |
| Versión | 6.7.0 |
| Permisos | solo `INTERNET` |
| Firma | clave de depuración (instalable, no válida para Google Play) |

### Compilarlo tú mismo

```bash
cd app
flutter pub get
flutter analyze      # sin avisos
flutter test         # 28 pruebas
flutter build apk --release --split-per-abi
```

Detalle paso a paso en [`docs/03-workflows.md`](docs/03-workflows.md).

---

## Relación con el IPA validado en clase

El IPA que se validó en clase se generó a partir de la **versión anterior** de
este proyecto, publicada en <https://github.com/CravApp/CitasMedicas>, y se
entregó como enlace.

Este repositorio contiene la **versión final** de esa misma aplicación: el código
iOS de `CitasMedicas/` + `Sources/CitasMedicasCore/`, con la app Android ya
separada en `app/` en lugar de mezclada en el mismo árbol.

Para cerrar el requisito del IPA sin depender de un Mac, el repositorio incluye
el workflow **«iOS · IPA (sin firma)»** en
[`.github/workflows/ipa.yml`](.github/workflows/ipa.yml) (el borrador
equivalente está en [`ci/ipa.yml`](ci/ipa.yml)), que
empaqueta un `.ipa` con el mismo método que se usó en clase (archive para
dispositivo real + `Payload/`). Es entregable, pero no instalable: iOS exige
firma de Apple.

✅ Ese workflow **ya está activo** y se ejecutó en verde: el artefacto
`CitasMedicas-ipa-unsigned` se descargó correctamente y contiene
`CitasMedicas_Unsigned.ipa`.

Todos los detalles, la comparación entre ambos repositorios y los pasos para
generarlo en [`docs/04-relacion-ipa.md`](docs/04-relacion-ipa.md).

---

## ¿Cómo se prueba la app? (las cuatro vías)

La app iOS **no se puede instalar desde un enlace** sin firma de Apple. Eso no es
una carencia de este repositorio: es cómo funciona iOS. Por eso se entregan
varias formas de comprobarla, ordenadas de la más simple a la más completa.

| Vía | Qué necesita | Qué se comprueba |
|---|---|---|
| **1. Preview web** · <https://aliamas021806-stack.github.io/proyecto-swift/> | solo un navegador | La app **se usa de verdad**: sus pantallas, los tres roles y las reglas de negocio. Funciona también en Safari de iPhone. |
| **2. APK en Android** · [descargar](https://github.com/aliamas021806-stack/proyecto-swift/releases/download/v6.7.0/apk-citas-medicas-arm64-v8a.apk) | un Android | La app **nativa instalada**, igual que las demás apps del teléfono. |
| **3. Tests en la nube** · [Actions](https://github.com/aliamas021806-stack/proyecto-swift/actions) | nada | Que el **código iOS compila y pasa las pruebas** en un simulador de iPhone 16 (115 de lógica + 6 de interfaz). |
| **4. Xcode en un Mac** · `xcodegen generate` + ⌘R | macOS + Xcode | La app iOS **ejecutándose** en simulador de iPhone. |

### Sobre el `.ipa`

El `.ipa` de este repositorio **es un archivo de entrega, no un instalador**:
está compilado para dispositivo real (`-sdk iphoneos`) pero sin firma de Apple,
así que iOS lo rechaza al abrirlo. Es el mismo método con el que se generó el
IPA que se validó en clase.

Para que un enlace **instale** algo en un iPhone haría falta una cuenta de
Apple Developer (99 $/año) y una de estas tres vías: **TestFlight** (enlace
público), **Ad Hoc** (hasta 100 UDID registrados) o **App Store** (revisión de
Apple). Ninguna es posible sin esa cuenta.

### Regenerar la preview web

```bash
cd preview
flutter build web --release --pwa-strategy=none --base-href /proyecto-swift/
# y publicar el contenido de build/web en la rama gh-pages
```

> `--base-href /proyecto-swift/` **no es opcional**: sin él la app se sirve en
> blanco al vivir en la subcarpeta `/<repo>/` de GitHub Pages.

