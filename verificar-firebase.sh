#!/usr/bin/env bash
# Verifica la conexión con Firebase (SOLO LECTURA, no modifica nada).
#
# Uso:
#   ./verificar-firebase.sh                          # prueba sin sesión
#   ./verificar-firebase.sh correo@x.com miclave     # prueba con tu cuenta
#
# Requiere Swift instalado (macOS ya lo trae).
set -u
cd "$(dirname "$0")"

if ! command -v swift >/dev/null 2>&1; then
  echo "❌ No encuentro Swift. En macOS: xcode-select --install"
  exit 1
fi

if [ -f Firebase.xcconfig ]; then
  CFG="--config Firebase.xcconfig"
else
  CFG=""
fi

if [ $# -ge 2 ]; then
  swift run FirebaseCheck $CFG --email "$1" --password "$2"
else
  echo "ℹ️  Sin cuenta: se comprueba que el proyecto responde y que las reglas"
  echo "   deniegan la lectura sin sesión (lo correcto)."
  echo "   Para ver tus datos: ./verificar-firebase.sh CORREO CLAVE"
  echo
  swift run FirebaseCheck $CFG
fi
