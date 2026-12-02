#!/usr/bin/env bash
# Interview Helper - sobe o servidor em segundo plano (se preciso) e abre o navegador.
# ./start.sh --stop        derruba o servidor desta pasta
# ./start.sh --no-browser  só sobe o servidor
cd "$(dirname "$0")"
HERE="$(pwd)"
PORT=$(grep -E '^[[:space:]]*PORT[[:space:]]*=' .env 2>/dev/null | head -1 | cut -d= -f2 | tr -d '[:space:]')
PORT=${PORT:-8765}
URL="http://127.0.0.1:$PORT"
up() { curl -fs -o /dev/null --max-time 2 "$URL/sw.js"; }

if [ "$1" = "--stop" ]; then
  PLIST="$HOME/Library/LaunchAgents/com.interviewhelper.server.plist"
  UNIT="$HOME/.config/systemd/user/interview-helper.service"
  if [ "$(uname)" = "Darwin" ] && [ -f "$PLIST" ] && grep -q "$HERE/" "$PLIST"; then
    launchctl unload "$PLIST" 2>/dev/null || true
    echo "(início automático pausado até o próximo login)"
  elif [ -f "$UNIT" ] && grep -q "$HERE/" "$UNIT"; then
    systemctl --user stop interview-helper.service 2>/dev/null || true
  fi
  pkill -f "$HERE/run_server.py" 2>/dev/null || true
  echo "Servidor parado."; exit 0
fi

[ -x .venv/bin/python ] || { echo "Ainda não instalado. Rode ./install.sh primeiro."; exit 1; }

if ! up; then
  nohup .venv/bin/python "$HERE/run_server.py" >/dev/null 2>&1 &
  for _ in $(seq 1 30); do up && break; sleep 0.5; done
  up || { echo "O servidor não subiu. Veja server.log"; exit 1; }
fi
[ "$1" = "--no-browser" ] && { echo "Interview Helper em $URL"; exit 0; }
if [ "$(uname)" = "Darwin" ]; then open "$URL"; else xdg-open "$URL" >/dev/null 2>&1 & fi
echo "Interview Helper em $URL"
