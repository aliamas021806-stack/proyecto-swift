# 4. Relación del aplicativo con el IPA validado en clase

Este documento responde a los tres puntos que pidió el profesor sobre la
**relación entre el proyecto entregado y el IPA que se validó en clase**.

---

## 4.1 Resumen en una tabla

| Pregunta | Respuesta |
|---|---|
| ¿Es el mismo proyecto que se validó en clase? | **Sí, es la misma aplicación «Citas Médicas»**, con las mismas funciones y el mismo backend (Firebase `citas-medicas-e19ca`). |
| **¿De qué repositorio salió el IPA validado en clase?** | Del repositorio **<https://github.com/CravApp/CitasMedicas>**, una **versión anterior** de este mismo proyecto iOS. El IPA lo generó el profesor en su Mac a partir de ese repositorio. |
| ¿Por qué cambió el repositorio? | El repositorio anterior tenía dos problemas: (a) mezclaba la app iOS con la app Android en el mismo árbol y (b) no incluía workflow que produjera un APK ni carpeta de documentación. Se creó **este** repositorio con el proyecto iOS reorganizado en capas, su núcleo de lógica testeable, la app Android separada en `app/` y la documentación que pide la entrega. |
| ¿Dónde está el IPA? | Dos respuestas: **(a)** el IPA que se validó en clase lo generó el profesor y se entregó como enlace; su origen es `CravApp/CitasMedicas`. **(b)** Este repositorio **puede generar su propio `.ipa` sin firma** con el workflow `iOS · IPA (sin firma)` ([`ci/ipa.yml`](../ci/ipa.yml)), descargable como artefacto. |
| ¿Se puede instalar el IPA en un iPhone? | **No**, si no está firmado. Un `.ipa` sin firma sirve como archivo de entrega y como prueba de que el proyecto compila para dispositivo real (`-sdk iphoneos`), pero iOS exige firma de Apple para instalarlo. Es el mismo método que se usó en clase. |
| ¿Qué se entrega además? | (a) el **código iOS completo** de este proyecto, compilado y probado en simulador desde GitHub Actions; (b) el **APK de Android** de la misma aplicación, desde el workflow `Android · APK` o desde [Releases ▸ v6.7.0](https://github.com/aliamas021806-stack/proyecto-swift/releases/tag/v6.7.0); (c) esta documentación que enlaza ambos. |
| ¿Hay que crear un repositorio aparte para el IPA? | **No.** El repositorio del IPA de clase ya existe (`CravApp/CitasMedicas`) y este repositorio contiene la versión final del mismo código, con su propio workflow de IPA. |

---

## 4.2 Los dos repositorios, comparados

| | `CravApp/CitasMedicas` — **IPA validado en clase** | `aliamas021806-stack/proyecto-swift` — **entrega final** |
|---|---|---|
| Qué es | Versión anterior del proyecto iOS | Versión final, reorganizada |
| Fecha del commit | 28 de octubre | 11 de octubre → actualidad |
| Arquitectura | `Models / Services / ViewModels / Views` (mezclada con Android) | `Core / Domain / Data / Presentation` (Clean Architecture) |
| Núcleo de lógica testeable | ❌ no tiene | ✅ `Sources/CitasMedicasCore` · **115 pruebas** |
| App Android | ⚠️ mezclada en el mismo árbol | ✅ separada en `app/`, sin tocar la de iOS |
| Workflow del **IPA** | ✅ `Ipa.yml` (archive sin firma) | ✅ `iOS · IPA (sin firma)` ← equivalente |
| Workflow de tests iOS | ❌ | ✅ `iOS · build + tests` (simulador iPhone 16) |
| Workflow del **APK** | ❌ | ✅ `Android · APK` |
| Documentación `docs/` | ❌ | ✅ 6 documentos |

**Conclusión:** el IPA validado en clase salió de la versión anterior. Este repositorio
es la **evolución** de ese mismo proyecto: mismo producto, mismo backend y mismas
reglas de negocio, pero con la separación iOS/Android corregida, un núcleo de
lógica con pruebas automáticas y la documentación de entrega.

---

## 4.3 Estado del cambio de repositorio

- **Repositorio del IPA validado en clase:**
  <https://github.com/CravApp/CitasMedicas> (se conserva como referencia).
- **Repositorio definitivo de entrega:**
  <https://github.com/aliamas021806-stack/proyecto-swift> (rama `main`).
- **Contenido:** app iOS (SwiftUI) + app Android (Flutter en `app/`, aislada) +
  núcleo compartido con 115 pruebas + los tres workflows (`ios.yml`,
  `android-apk.yml` e `ipa.yml`, ya activos) + esta documentación.

Por tanto, **este es el repositorio único de entrega**. El enlace al repositorio
del IPA es el de `CravApp/CitasMedicas`, y el código del que salió ese IPA sigue
evolucionando aquí.

---

## 4.4 Qué se conserva del IPA validado y qué se añadió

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
| Workflow **iOS · IPA (sin firma)** | Generar el `.ipa` con el mismo método que se usó en clase. |
| Workflow **Android · APK** | Producir un archivo instalable y ejecutable desde GitHub. |
| App **Android en Flutter** (`app/`) | El mismo producto en Android, **aislado** del código iOS: sirve para entregar un APK y para revisar las pantallas sin Mac. |
| Carpeta **`docs/`** | Los documentos MD que pide el profesor. |
| **Release v6.7.0** | El APK ya compilado, descargable en un clic. |
| Corrección de **6 errores de compilación** | El workflow de iOS no compilaba; ya compila. |
| Aislamiento de las **pruebas de interfaz** | La sesión se heredaba entre tests y 3 de 6 fallaban; ahora pasan los 6. |

### Qué se corrigió respecto al repositorio del IPA

- **La mezcla iOS/Android**: en `CravApp/CitasMedicas` las dos apps convivían en
  el mismo árbol. Aquí Android vive en `app/` y no lo menciona ni una línea del
  código Swift, del `Package.swift` ni del `project.yml` (verificado).
- **La falta de núcleo testeable**: se extrajo la lógica a
  `Sources/CitasMedicasCore` con 115 pruebas que corren en cualquier máquina.

### No cambió

- El modelo de datos ni las reglas de Firestore.
- Los nombres de colección y de campo (para no duplicar ni romper la app Android
  original).
- El comportamiento visible para el usuario.

---

## 4.5 Cómo se relaciona cada archivo con el IPA

| Carpeta | Papel respecto al IPA |
|---|---|
| `CitasMedicas/` | **Es el código de la app iOS**; de aquí sale el `.app` que se empaqueta como `.ipa`. |
| `Sources/CitasMedicasCore/` | Núcleo de lógica que esa app usa (se compila y prueba en Linux y macOS). |
| `project.yml` | Especificación del proyecto de Xcode (XcodeGen genera el `.xcodeproj`, que no está en git). |
| `Tests/` | Pruebas que garantizan que ese código sigue cumpliendo las reglas. |
| `app/` | La misma aplicación en Android; de aquí sale el APK. |
| `preview/` | Espejo web del mismo código Dart, para revisar pantallas en el navegador. |
| `.github/workflows/ios.yml` | Compila y prueba el código del IPA en un simulador de iPhone 16. |
| `ci/ipa.yml` | Borrador del workflow que **genera el `.ipa` sin firma** (ya activo en `.github/workflows/ipa.yml`; el borrador se conserva idéntico). |
| `ci/android-apk.yml` | Borrador del workflow que genera el APK de Android (ya activo en `.github/workflows/`). |

---

## 4.6 Generar un IPA de este proyecto

Hay **dos caminos**, y el segundo es el que se usó en clase.

### a) En un Mac, con firma de Apple (instalable)

Requiere cuenta de Apple Developer, certificado y `Provisioning Profile`:

```bash
brew install xcodegen
xcodegen generate
open CitasMedicas.xcodeproj
# Xcode ▸ equipo de firma ▸ Product ▸ Archive ▸ Distribute App ▸ Development
```

Este es el único camino que produce un `.ipa` **instalable** en un iPhone.

### b) En GitHub Actions, sin firma (archivo de entrega)

Es el método con el que se generó el IPA validado en clase. Un `.ipa` es un ZIP
con una carpeta `Payload/` que contiene el `.app` compilado para **dispositivo
real** (`-sdk iphoneos`). Se puede empaquetar sin firmar; no se podrá instalar,
pero sí entregar y demuestra que el proyecto compila para dispositivo.

Este repositorio incluye ese workflow en [`ci/ipa.yml`](../ci/ipa.yml). Para
activarlo hay que copiarlo a `.github/workflows/ipa.yml`. **Como el token de este
sandbox no tiene permiso `workflows`, ese copiado se hace a mano desde la web de
GitHub** — no hace falta ni clonar el repositorio (§4.6.1).

Después: **Actions** ▸ **«iOS · IPA (sin firma)»** ▸ **Run workflow**. En 10-15
minutos deja el artefacto **`CitasMedicas-ipa-unsigned`**, y dentro
`CitasMedicas_Unsigned.ipa`.

#### 4.6.1 Activar el workflow desde la web (paso a paso, sin terminal)

Antes de empezar: el borrador tiene que estar ya subido a `main`, si no el enlace
del paso 2 dará 404. (Lo está: `ci/ipa.yml` va en el mismo commit que este
documento.)

1. Abre el borrador y **cópialo entero**:
   <https://github.com/aliamas021806-stack/proyecto-swift/blob/main/ci/ipa.yml>
   ▸ botón **«Raw»** (arriba a la derecha del texto) ▸ `Ctrl+A` ▸ `Ctrl+C`.
2. Abre la página de creación de archivo, **ya dentro de la carpeta correcta**:
   <https://github.com/aliamas021806-stack/proyecto-swift/new/main/.github/workflows>
3. En el campo **«Name your file…»** escribe exactamente: `ipa.yml`
   (la ruta completa debe quedar `.github/workflows/ipa.yml` — *no* lo pongas
   dentro de `ci/`).
4. En el editor grande, `Ctrl+A` y `Ctrl+V` para pegar el contenido.
5. Baja hasta el final y pulsa **«Commit changes…»** ▸ deja seleccionado
   **«Commit directly to the `main` branch»** ▸ **«Commit changes»**.
6. Ve a **Actions** (<https://github.com/aliamas021806-stack/proyecto-swift/actions>):
   en la barra lateral izquierda debe aparecer ya **«iOS · IPA (sin firma)»**.
   Es normal que **ya se esté ejecutando solo**: el propio commit del paso 5 toca
   la ruta `.github/workflows/ipa.yml`, que está en los disparadores. Si ya hay
   una ejecución en marcha, sáltate el paso 7.
7. Si no arrancó sola: entra en ese workflow ▸ **«Run workflow»** (derecha) ▸
   rama `main` ▸ **«Run workflow»**.
8. Espera a que el punto se ponga **verde** (≈10-15 min).
9. Entra en la ejecución ▸ sección **«Artifacts»** ▸ descarga
   **`CitasMedicas-ipa-unsigned`**. Al descomprimir el ZIP tienes
   `CitasMedicas_Unsigned.ipa`: ese es el archivo de entrega.
10. Si sale rojo: descarga el artefacto **`xcodebuild-log`** de esa misma
    ejecución, que trae el log completo de `xcodebuild`.

> Alternativa por terminal, si algún día hay una cuenta con permiso `workflows`:
>
> ```bash
> mkdir -p .github/workflows
> cp ci/ipa.yml .github/workflows/ipa.yml
> git add .github/workflows/ipa.yml
> git commit -m "ci: activa el workflow del IPA"
> git push
> ```

Diferencias con el workflow original de `CravApp/CitasMedicas` (porque este
proyecto está organizado de otra forma):

| Detalle | Workflow de clase | Adaptación en este repo |
|---|---|---|
| `.xcodeproj` en el repo | sí, subido | **no** (`.gitignore` lo excluye) → se genera con `xcodegen generate` |
| Núcleo de lógica | no existía | se compila y prueba antes (`swift build` + `swift test`) |
| Tests de interfaz | no | hay un workflow aparte (`ios.yml`) que los corre en simulador |
| Si el `archive` falla | el workflow se queda en rojo | **plan B**: repite con `xcodebuild build` y empaqueta el `.app` de `Release-iphoneos` |

### c) Si más adelante se consigue cuenta de Apple

Se puede añadir un paso de firma al mismo workflow usando *secrets* del
repositorio, sin cambiar una línea del código de la app. Entonces el artefacto
pasaría de «sin firma» a instalable.

---

## 4.7 Conclusión de la relación

> Este repositorio contiene la **versión final** de la aplicación «Citas Médicas»
> que se validó en clase con un IPA. El IPA de clase se generó a partir de la
> versión anterior del mismo proyecto, publicada en
> <https://github.com/CravApp/CitasMedicas>, y se entregó como enlace.
>
> Respecto a aquella versión, esta entrega: (a) separa definitivamente la app iOS
> de la app Android, que antes convivían en el mismo árbol; (b) reorganiza el
> código iOS en capas con un núcleo de lógica independiente y **115 pruebas
> automáticas**; (c) compila y prueba la interfaz en un simulador de iPhone 16
> desde GitHub Actions; y (d) añade los workflows que generan los **dos archivos
> instalables**: el APK de Android y un IPA de iOS sin firma, generado con el
> mismo método que se usó en clase.
>
> Por tanto **no hace falta un repositorio adicional para el IPA**: el enlace al
> repositorio del IPA es `CravApp/CitasMedicas`, y este repositorio es su
> evolución, donde el mismo producto puede volver a producir su propio `.ipa`.
