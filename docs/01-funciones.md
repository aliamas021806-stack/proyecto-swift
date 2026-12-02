# 1. Funciones de la aplicación

«Citas Médicas» es una app de gestión de citas médicas con **tres roles**. Cada
rol ve un menú distinto y un conjunto de datos distinto: no hay pestañas
ocultas, el menú se **construye** según el rol de la sesión.

---

## 1.1 Roles y menús

| Rol | Pestañas | Qué puede hacer |
|---|---|---|
| **Paciente** | Doctores · Mis Citas · Perfil | Buscar médicos, ver su ficha, reservar cita, cancelar sus citas, editar su expediente. |
| **Médico** | Mi Agenda · Perfil | Ver la agenda del día, marcar citas como atendidas o «no acudió», completar su ficha profesional. |
| **Administrador** | Médicos · Perfil | Dar de alta médicos, consultar la lista de médicos registrados. |

Al iniciar sesión el rol se resuelve por este orden: **administrador > médico >
paciente**, y nunca se toma del token: se lee del documento `users/{uid}` y se
contrasta con la ficha de `doctors`.

---

## 1.2 Pantalla de acceso (login y registro)

- Correo y contraseña, con validación **antes** de llamar a la red: formato de
  correo y longitud mínima de contraseña. Con los campos vacíos se muestra un
  mensaje en español en vez de un error de red.
- «Regístrate» permite elegir **paciente** o **médico** en el momento del
  registro. El registro crea de verdad `users/{uid}` y `patients/{uid}`: no deja
  una cuenta huérfana en Authentication.
- Si alguien se registra como médico y el administrador todavía no dio de alta
  su ficha, la app lo avisa explícitamente (nunca en silencio) y le indica que
  un administrador debe crearla con ese mismo correo.
- Todos los mensajes están en español, incluidos los errores de Firebase
  (traducidos desde los códigos de Identity Toolkit).

## 1.3 Paciente — «Doctores»

- Lista de médicos con nombre, especialidad, hospital y tarifa.
- Buscador por nombre y filtro por especialidad.
- **Ficha del médico**: datos, años de experiencia, biografía y horarios
  disponibles.
- **Reserva de cita**: tira de fechas (salta los domingos) y horario de consulta
  sin las franjas de 13:00 y 14:00. La cita se guarda primero en el teléfono
  (offline first) y después se sincroniza con Firestore.

## 1.4 Paciente — «Mis Citas»

- Lista **solo de sus citas**. La cabecera indica a quién pertenece la lista:
  *«Solo se muestran tus citas (paciente: …)»*.
- Orden por fecha y hora descendente. Chips de estado: *Programada*,
  *Confirmada*, *Atendida*, *Cancelada*, *No acudió*.
- Una cita **confirmada y futura** se etiqueta como «Programada».
- Puede **cancelar** una cita; la cancelación se aplica primero en local para que
  la interfaz reaccione al instante y luego se replica en el servidor.

> **Bug corregido y verificable**: antes la lista mostraba citas de otros
> pacientes. Ahora el filtro por `ownerId` es estricto y un `ownerId` vacío
> devuelve una lista vacía, nunca «todas». Hay pruebas automáticas para ambos
> casos (`swift test` y `flutter test`).

## 1.5 Médico — «Mi Agenda»

- Agenda **estricta por día**: una cita del día 28 no aparece en la agenda del
  27. Se navega con las flechas de día anterior / siguiente y un botón
  «Volver a hoy» cuando se sale del día actual.
- Contadores del día: pendientes de hoy y pendientes futuras.
- **«Marcar como atendida»** y **«El paciente no acudió»** solo aparecen en el
  día de hoy. En un día futuro esos botones no existen: una cita futura no se
  puede cerrar.
- Una cita ya cerrada no se vuelve a cerrar.
- Una fecha ilegible **no bloquea** al médico: se trata como no cerrable y la
  agenda sigue funcionando.

## 1.6 Administrador — «Médicos»

- Alta de médicos con nombre, correo, especialidad, hospital, edad, años de
  experiencia, tarifa y biografía.
- El alta vincula automáticamente la cuenta con la ficha: el médico entra con
  **ese mismo correo** y su agenda se enlaza sola.
- Lista de médicos registrados.

## 1.7 Perfil (los tres roles)

- Datos de la sesión y rol actual.
- **Paciente**: expediente con grupo sanguíneo, aseguradora, alergias y datos de
  contacto. Los campos vacíos **no borran** lo que ya había guardado.
- **Médico**: hoja «Completar ficha profesional» para rellenar teléfono,
  hospital, biografía y tarifa que el administrador no conocía. Si la cuenta no
  tiene permiso sobre la ficha, el mensaje lo explica y pide al administrador que
  la dé de alta con el mismo correo.
- **Administrador**: acceso al panel de alta de médicos.
- Cerrar sesión limpia token (Keychain) y sesión (UserDefaults).

## 1.8 Comportamiento sin conexión

La app es **offline first**: la fuente de verdad local es SwiftData (iOS) y el
almacén local del espejo (Android). Si una escritura no llega al servidor, la
cita se guarda igualmente en el teléfono y se avisa con un mensaje honesto
(«La cita se guardó en tu teléfono pero no se sincronizó: …»), nunca en silencio.

## 1.9 Modo demo

Si no hay credenciales de Firebase, la app arranca en **modo demo** y es
totalmente navegable con datos de prueba. Esto es lo que permite que el APK y el
IPA se puedan revisar sin configurar nada.

---

## 1.10 Modelo de datos (Firestore)

Cinco colecciones, **las mismas que usa la app Android original**, para que las
dos apps lean y escriban el mismo contenido sin duplicarlo:

| Colección | Documento | Contenido principal |
|---|---|---|
| `users` | `{uid}` | Perfil de la cuenta y **rol** (`patient` / `doctor` / `admin`). |
| `patients` | `{uid}` | Expediente: grupo sanguíneo, aseguradora, alergias, teléfono. |
| `doctors` | `{id}` | Ficha profesional: especialidad, hospital, tarifa, biografía, `userId` que la reclama. |
| `specialties` | `{id}` | Catálogo de especialidades. |
| `appointments` | `{id}` | Cita: `ownerId` (paciente), `doctorId`, fecha, hora, estado y datos del paciente. |

Reglas de escritura que el código respeta siempre:

1. **Mismos documentos y mismos nombres de campo** que la app Android.
2. **Escrituras parciales con `updateMask`**: un `PATCH` solo toca los campos
   indicados, nunca reemplaza el documento entero.
3. **Reglas por documento**: cada usuario solo puede leer y escribir lo suyo.

El rol se guarda como `patient` / `doctor` / `admin` en `users/{uid}` y **nunca**
viaja en el token; el rol «médico» se confirma con la ficha de `doctors`.

---

## 1.11 Tecnologías

| Parte | Tecnología |
|---|---|
| App Android (este APK) | Flutter 3.35.4 · Dart 3.9.2 · Material 3 · `http` |
| App iOS | Swift 5.9 · SwiftUI · SwiftData · `async/await` · `@Observable` |
| Núcleo compartido iOS | Paquete SPM `CitasMedicasCore` (Swift puro, sin SwiftUI) |
| Backend | Firebase **por REST** (Identity Toolkit + Firestore v1), sin SDK de Firebase |
| Pruebas | XCTest (115 pruebas + 6 de interfaz) y `flutter_test` (28 pruebas) |
| CI/CD | GitHub Actions (runners Linux y macOS) |

No se usa el SDK de Firebase en ninguna de las dos apps: toda la red son
llamadas HTTP REST con `URLSession` (iOS) y `http` (Android).
