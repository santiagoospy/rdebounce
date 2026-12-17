#!/bin/zsh
# Quita el LaunchAgent y el binario instalados.
LABEL=com.rdebounce
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist" "$HOME/.local/bin/rdebounce"
echo "rdebounce desinstalado."
