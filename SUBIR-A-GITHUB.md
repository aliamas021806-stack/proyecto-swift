# Cómo subir este proyecto a GitHub

**Situación:** yo (el asistente) soy **colaborador** de este proyecto. El sandbox
es del propietario, y las credenciales de GitHub nunca se colocan aquí para un
colaborador. Por eso **no puedo hacer el `push` yo mismo** — no es un fallo que
se arregle reintentando ni reconectando GitHub.

Pero el proyecto **está listo para subir**: árbol limpio, 12 commits en local y
solo 1,3 MB de código rastreado.

Repositorio destino: `https://github.com/aliamas021806-stack/proyecto-swift`
rama `main`.

---

## Opción A — Subirlo tú desde tu computadora (recomendada)

Es la más segura: el único que tiene permiso de escritura eres tú, y tus
credenciales nunca salen de tu equipo.

### 1. Descarga el paquete

Descarga `flutter_app-repo.tar.gz` desde el enlace que te dejé en el chat y
descomprímelo:

```bash
tar -xzf flutter_app-repo.tar.gz
cd flutter_app
```

Contiene el código **y el historial de git completo** (los 12 commits), así que
no pierdes nada de lo hecho.

### 2. Comprueba que estás en el proyecto correcto

```bash
git log --oneline -3
git remote -v
```

Debe mostrar los commits y el remoto apuntando a
`aliamas021806-stack/proyecto-swift`.

### 3. Sube

Si el repositorio remoto **está vacío** (recién creado):

```bash
git push -u origin main
```

Si el remoto **ya tiene commits** (por ejemplo un README inicial), primero
integra lo que hay allí y luego sube:

```bash
git pull --rebase origin main
git push -u origin main
```

> ⚠️ **Nunca uses `--force`**. Si `git push` se queja de que las historias no
> están relacionadas, es que el remoto ya tenía commits; en ese caso:
>
> ```bash
> git pull --rebase --allow-unrelated-histories origin main
> git push -u origin main
> ```

### 4. Autenticación

GitHub ya no acepta tu contraseña de la cuenta. Usa **una de estas dos**:

- **Token personal (PAT)**: créalo en
  <https://github.com/settings/tokens> → «Generate new token (classic)» →
  marca `repo` → cópialo. Cuando git pida contraseña, **pega el token**.
- **GitHub CLI** (más cómodo):
  ```bash
  gh auth login
  gh auth setup-git
  git push -u origin main
  ```

---

## Opción B — Que lo suba el propietario del proyecto

Si el proyecto es tuyo pero estás trabajando desde otra cuenta, entra con la
cuenta **propietaria**, abre la pestaña **GitHub** del proyecto, elige
`aliamas021806-stack/proyecto-swift` y desde ahí el push sí funciona. También
puede autorizar tu cuenta como **colaborador con permiso de escritura** en
*Settings → Collaborators*.

---

## Opción C — Descargar solo el código (sin historial)

Si prefieres empezar de cero en el repositorio:

```bash
tar -xzf flutter_app-src.tar.gz
cd flutter_app
git init
git add .
git commit -m "Citas Médicas iOS — SwiftUI + SwiftData + Firebase REST"
git remote add origin https://github.com/aliamas021806-stack/proyecto-swift.git
git branch -M main
git push -u origin main
```

---

## Qué NO se sube (y está bien así)

El `.gitignore` ya excluye lo que nunca debe llegar al repositorio:

| Excluido | Motivo |
|---|---|
| `Firebase.xcconfig` | contiene la API key |
| `FirebaseCredentials.plist` | credenciales de Firebase |
| `GoogleService-Info.plist` | credenciales de Firebase |
| `preview/build/`, `preview/.dart_tool/` | artefactos de compilación |
| `.build/`, `DerivedData/` | artefactos de Swift |

Los valores **públicos** del proyecto (project id, API key web) están en
`Firebase.xcconfig.example`, que sí se sube y sirve de plantilla.

---

## Antes de subir: dos cosas pendientes de tu lado

1. **Cuentas huérfanas en Firebase Authentication.** Durante las pruebas se
   crearon cuentas que ya no sirven. Bórralas en
   *Firebase Console → Authentication*: `prueba.*`, `rol.test.*`,
   `registro.real.*`, `medico.nuevo.*`, `bug403@`, `seq1@`, `post403@`,
   `diag.fresh@`, `arreglo@`, `nuevo.medico.test@`.
2. **`medico.demo04@example.com`** existe en Authentication con la contraseña
   del primer intento fallido. No te registres otra vez con ese correo: inicia
   sesión con la clave que usaste.

---

## Estado del proyecto en este momento

- Rama `main`, **árbol limpio** (nada sin confirmar).
- **115 tests** de Swift en verde · **28 tests** del simulador en verde.
- Simulador funcionando en
  <https://5060-ix1i6mwnm22e9h8jqdzgb-2b54fc91.sandbox.novita.ai>
- Último commit: `4070afd`.
