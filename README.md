# Citas Médicas — App iOS nativa (SwiftUI)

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

- Abre la URL del preview que te pasó el asistente (puerto 5060).
- Usa las mismas cuentas demo de abajo.
- **Bug corregido y verificable aquí**: entra como paciente y verás sólo tus
  citas; en la cabecera de «Mis Citas» aparece *«Solo se muestran tus citas
  (paciente: …)»*.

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
swift test        # 92 pruebas
```

Resultado actual: **92 tests, 0 fallos**.

---

## 2. Cuentas de prueba (§15)

| Rol | Correo | Contraseña |
|---|---|---|
| Paciente | `paciente.demo01@example.com` | `PacienteDemo#2026!` |
| Médico | `medico.demo02@example.com` | `111111` |
| Administrador | `admin.demo01@example.com` | `123456` |

En **modo demo** (sin credenciales de Firebase) estas tres cuentas existen y la
app es 100 % navegable. En **modo Firebase** son cuentas reales del proyecto
`citas-medicas-e19ca`.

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
└─ preview/                       # espejo web navegable (Flutter) para el portátil
```

**Regla de dependencias**: `Presentation → Domain ← Data → Core`. Ni `Domain`
ni `Core/Util` importan SwiftUI, UIKit ni URLSession.

---

## 4. Modo demo vs modo Firebase

`AppContainer` (`CitasMedicas/App/AppContainer.swift`) es la **única** clase que
decide qué se inyecta:

| | Sin credenciales | Con credenciales |
|---|---|---|
| Auth | `MockAuthRepository` | `AuthRepositoryImpl` → Identity Toolkit |
| Citas | SwiftData local | SwiftData + push a Firestore |
| Médicos | `MockDoctorRepository` (10) | `FirestoreDoctorRepository` |
| Chip del Perfil | «Datos de prueba (sin base de datos)» | «Conectado a Firebase (…)>» |

Las credenciales se leen de **Info.plist** (`FIREBASE_PROJECT_ID`,
`FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_DATABASE_ID`). Nunca están en el
código. Si `FIREBASE_API_KEY` queda vacío → modo demo.

Plantilla de credenciales: `firebase.properties.example`.

---

## 5. Los 7 fallos críticos (§11) y dónde están resueltos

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

## 6. Bug reportado: «veo las citas de otros pacientes»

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

## 7. Preguntas frecuentes

**¿Se puede conectar esta app iOS al mismo Firebase que Android sin romper
Android?** Sí. Ver la explicación detallada en la respuesta del asistente: es un
cliente adicional sobre los mismos documentos, solo añade operaciones, no
modifica el esquema, y las reglas se aplican por documento (un usuario de iOS no
puede tocar lo que las reglas no le permitan).

**¿Hace falta añadir la app iOS en la consola de Firebase?** No es obligatorio
para REST, pero **sí recomendable** para tener una API key propia y ver el
tráfico separado. La API key de cliente es pública y de ámbito de proyecto.

---

## 8. Pendiente

- [ ] Pruebas de interfaz (§13.8): necesitan simulador, no se pueden ejecutar
      fuera de macOS.
- [ ] `GoogleService-Info.plist` no es necesario (no hay SDK); con las 4 claves
      de `Info.plist` basta.
