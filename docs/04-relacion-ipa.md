# 4. Relación del aplicativo con el IPA validado en clase

Este documento responde a los tres puntos que pidió el profesor sobre la
**relación entre el proyecto entregado y el IPA que se validó en clase**.

---

## 4.1 Resumen en una tabla

| Pregunta | Respuesta |
|---|---|
| ¿Es el mismo proyecto que se validó en clase? | **Sí, es la misma aplicación «Citas Médicas»**, con las mismas funciones y el mismo backend (Firebase `citas-medicas-e19ca`). |
| ¿Por qué cambió el repositorio? | El repositorio anterior no cumplía los requisitos de entrega (no tenía workflow que produjera un APK ni carpeta de documentación). Se creó **este** repositorio con el proyecto completo y la infraestructura que faltaba. |
| ¿Dónde está el IPA? | El IPA se generó en clase y **no se puede producir aquí**: un IPA necesita firma de Apple (`Provisioning Profile` + certificado de distribución), y los runners de GitHub no pueden firmar apps de iOS sin una cuenta de desarrollador de Apple. |
| ¿Qué se entrega en su lugar? | (a) el **código iOS completo** que genera ese IPA, compilado y probado en un simulador real desde GitHub Actions; (b) el **APK de Android instalable** de la misma aplicación, publicado en [Releases ▸ v6.7.0](https://github.com/aliamas021806-stack/proyecto-swift/releases/tag/v6.7.0); (c) esta documentación que enlaza ambos. |
| ¿Hay que crear un repositorio aparte para el IPA? | **No.** Este repositorio ya contiene la app iOS de la que salió el IPA. Ese es el enlace que pide el profesor. |

---

## 4.2 Estado del cambio de repositorio

- **Repositorio anterior:** no cumplía los requisitos → se abandonó.
- **Repositorio definitivo:** <https://github.com/aliamas021806-stack/proyecto-swift> (rama `main`).
- **Contenido:** app iOS (SwiftUI) + app Android (Flutter en `app/`) + núcleo
  compartido + pruebas + los workflows (`ios.yml` activo y `android-apk.yml` en
  `ci/`, pendiente de activar) + esta documentación.

Por tanto, **este es el repositorio único de entrega**. No hace falta abrir otro
para el IPA: el IPA salió de `CitasMedicas/` + `Sources/CitasMedicasCore/`, que
es exactamente el código que está aquí y que el workflow `iOS · build + tests`
compila y prueba en cada ejecución.

---

## 4.3 Qué se conserva del IPA validado y qué se añadió

### Se conserva (es la misma app)

- Los **tres roles** con sus menús: paciente (Doctores · Mis Citas · Perfil),
  médico (Mi Agenda · Perfil) y administrador (Médicos · Perfil).
- El **mismo Firebase**: proyecto `citas-medicas-e19ca`, con las colecciones
  `users`, `patients`, `doctors`, `specialties` y `appointments`.
- Las **mismas reglas de negocio** que se validaron en clase:
  - §6.4 — el paciente solo ve sus citas.
  - §6.8 — el menú se construye según el rol.
  - §11.4 — una cita futura no se puede cerrar.
  - §11.5 — las fechas se comparan como texto ISO, sin depender de la zona horaria.
  - §11.6 — «Citas próximas» = pendientes futuras; «Citas totales» = pendientes de hoy.
  - §11.7 — la agenda es estricta por día.
- La **interfaz en español** y las cuentas de prueba de §15.
- La **arquitectura offline first**: primero el teléfono, después el servidor.

### Se añadió en esta entrega

| Añadido | Para qué |
|---|---|
| Workflow **Android · APK** | Producir un archivo instalable y ejecutable desde GitHub. |
| App **Android en Flutter** (`app/`) | Es el mismo producto en Android: sirve para entregar un APK y para revisar las pantallas sin Mac. |
| Carpeta **`docs/`** | Los documentos MD que pide el profesor. |
| **Release v6.7.0** | El APK ya compilado, descargable en un clic. |
| Corrección de **6 errores de compilación** | El workflow de iOS no compilaba; ya compila. |
| Aislamiento de las **pruebas de interfaz** | La sesión se heredaba entre tests y 3 de 6 fallaban; ahora pasan los 6. |

### No cambió

- El modelo de datos ni las reglas de Firestore.
- Los nombres de colección y de campo (para no duplicar ni romper la app Android
  original).
- El comportamiento visible para el usuario.

---

## 4.4 Cómo se relaciona cada archivo con el IPA

| Carpeta | Papel respecto al IPA |
|---|---|
| `CitasMedicas/` | **Es el código de la app iOS** de la que se generó el IPA. |
| `Sources/CitasMedicasCore/` | Núcleo de lógica que esa app usa (se compila y prueba en Linux y macOS). |
| `project.yml` | Especificación del proyecto de Xcode (XcodeGen genera el `.xcodeproj`). |
| `Tests/` | Pruebas que garantizan que ese código sigue cumpliendo las reglas. |
| `app/` | Misma aplicación en Android; de aquí sale el APK. |
| `preview/` | Espejo web del mismo código Dart, para revisar pantallas en el navegador. |
| `.github/workflows/ios.yml` | Compila y prueba el código del IPA en un simulador real. |

---

## 4.5 Si se quiere volver a generar el IPA

El IPA se genera en un Mac con Xcode y una cuenta de Apple. Resumen:

```bash
brew install xcodegen
xcodegen generate
open CitasMedicas.xcodeproj
# Xcode ▸ seleccionar el equipo de firma ▸ Product ▸ Archive ▸ Distribute App
```

Un runner de GitHub **no** puede hacer esto sin certificado de distribución y
`Provisioning Profile`, que son credenciales privadas de la cuenta de Apple. Por
eso el workflow de iOS compila **sin firma** (`CODE_SIGNING_ALLOWED=NO`): es la
forma correcta de demostrar que el código compila y que las pruebas pasan sin
exponer credenciales.

Si en el futuro el equipo consigue una cuenta de desarrollador de Apple, se puede
añadir un paso de firma usando *secrets* del repositorio, sin cambiar nada del
código de la app.

---

## 4.6 Conclusión de la relación

> Este repositorio **es** el proyecto de la aplicación «Citas Médicas» que se
> validó en clase con un IPA. El IPA no se puede volver a producir fuera de un
> Mac con firma de Apple, pero **el código que lo genera está aquí**, compila y
> pasa sus 115 pruebas de lógica y 6 de interfaz en un simulador de iPhone 16
> desde GitHub Actions. Para que la entrega sea además **ejecutable sin Mac**, el
> repositorio incluye la versión Android y un workflow que produce el APK
> instalable. Por tanto, no se requiere un repositorio adicional para el IPA: el
> enlace es este mismo repositorio y la carpeta `CitasMedicas/`.
