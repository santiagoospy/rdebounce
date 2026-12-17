#!/bin/zsh
# Compila, instala en ~/.local/bin y registra un LaunchAgent que arranca al iniciar sesión.
# Uso: ./install.sh [opciones de rdebounce, p. ej. --key r,t --ms 80]
set -e
cd "$(dirname "$0")"

LABEL=com.rdebounce
BIN="$HOME/.local/bin/rdebounce"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG="$HOME/Library/Logs/rdebounce.log"

make
mkdir -p "$HOME/.local/bin" "$HOME/Library/LaunchAgents"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
cp rdebounce "$BIN"

{
  echo '<?xml version="1.0" encoding="UTF-8"?>'
  echo '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">'
  echo '<plist version="1.0"><dict>'
  echo "  <key>Label</key><string>$LABEL</string>"
  echo '  <key>ProgramArguments</key><array>'
  echo "    <string>$BIN</string>"
  for a in "$@"; do echo "    <string>$a</string>"; done
  echo '  </array>'
  echo '  <key>RunAtLoad</key><true/>'
  echo '  <key>KeepAlive</key><true/>'
  echo '  <key>ThrottleInterval</key><integer>30</integer>'
  echo "  <key>StandardOutPath</key><string>$LOG</string>"
  echo "  <key>StandardErrorPath</key><string>$LOG</string>"
  echo '</dict></plist>'
} > "$PLIST"

launchctl bootstrap "gui/$(id -u)" "$PLIST"

cat <<EOF

Instalado: $BIN
Falta el permiso (una sola vez). En Ajustes del Sistema > Privacidad y seguridad,
agrega este binario en Accesibilidad y en Monitorización de entrada:
  $BIN
(En el selector de archivos usa Cmd+Shift+G y pega esa ruta.)
Log: $LOG
Si recompilas/reinstalas, macOS puede pedir el permiso de nuevo.
EOF
