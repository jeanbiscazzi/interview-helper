#!/usr/bin/env bash
# Interview Helper - instalador Linux / macOS
# Uso: ./install.sh            (interativo)
#      GROQ_API_KEY=... OPENROUTER_API_KEY=... ./install.sh --autostart --no-launch
set -e
cd "$(dirname "$0")"
HERE="$(pwd)"
AUTOSTART=""; LAUNCH=1
for a in "$@"; do
  case "$a" in
    --autostart) AUTOSTART=yes ;;
    --no-autostart) AUTOSTART=no ;;
    --no-launch) LAUNCH=0 ;;
  esac
done
step() { printf '\n==> %s\n' "$1"; }
die()  { printf '\nERRO: %s\n' "$1" >&2; exit 1; }

step "Procurando Python 3.10 ou mais novo"
PY=""
for c in python3 python; do
  if command -v "$c" >/dev/null 2>&1 && "$c" -c 'import sys; sys.exit(0 if sys.version_info >= (3,10) else 1)' 2>/dev/null; then
    PY="$c"; break
  fi
done
[ -n "$PY" ] || die "Python 3.10+ não encontrado. macOS: baixe o instalador em https://www.python.org/downloads/macos/ (ou brew install python) e rode de novo. Linux: sudo apt install python3 python3-venv"
echo "Python OK: $($PY --version)"

step "Criando ambiente Python isolado (.venv) e instalando dependências"
if [ ! -x .venv/bin/python ]; then
  if ! "$PY" -m venv .venv 2>/dev/null; then
    # Ubuntu/Zorin sem python3-venv: cria sem pip e instala o pip depois
    rm -rf .venv
    "$PY" -m venv --without-pip .venv || die "Falha ao criar .venv (tente: sudo apt install python3-venv)"
    curl -fsSL https://bootstrap.pypa.io/get-pip.py -o /tmp/get-pip.py
    .venv/bin/python /tmp/get-pip.py -q
  fi
fi
.venv/bin/python -m pip install -q --upgrade pip
.venv/bin/python -m pip install -q -r requirements.txt || die "Falha ao instalar dependências"
echo "Dependências OK"

step "Configurando chaves de API"
if [ -f .env ]; then
  echo ".env já existe, mantendo. Para trocar as chaves, edite o arquivo .env."
else
  if [ -z "$GROQ_API_KEY" ]; then
    echo "Groq (transcrição do áudio, gratuito): crie em https://console.groq.com/keys"
    read -r -p "Cole sua GROQ_API_KEY (começa com gsk_): " GROQ_API_KEY
  fi
  if [ -z "$OPENROUTER_API_KEY" ]; then
    echo "OpenRouter (gera as respostas, pago por uso): crie em https://openrouter.ai/keys"
    read -r -p "Cole sua OPENROUTER_API_KEY (começa com sk-or-): " OPENROUTER_API_KEY
  fi
  GROQ_API_KEY="$GROQ_API_KEY" OPENROUTER_API_KEY="$OPENROUTER_API_KEY" .venv/bin/python - <<'PY'
import os, re, pathlib
t = pathlib.Path(".env.example").read_text(encoding="utf-8")
t = re.sub(r"(?m)^GROQ_API_KEY=.*$", lambda m: "GROQ_API_KEY=" + os.environ["GROQ_API_KEY"].strip(), t)
t = re.sub(r"(?m)^OPENROUTER_API_KEY=.*$", lambda m: "OPENROUTER_API_KEY=" + os.environ["OPENROUTER_API_KEY"].strip(), t)
pathlib.Path(".env").write_text(t, encoding="utf-8")
PY
  chmod 600 .env
  echo ".env criado"
fi

if [ ! -f profile.md ]; then
  cp profile.example.md profile.md
  echo "profile.md criado a partir do modelo. Preencha com o seu histórico (em inglês)."
fi
chmod +x start.sh

if [ -z "$AUTOSTART" ]; then
  read -r -p "Iniciar o servidor automaticamente no login? (s/N) " ans
  case "$ans" in [sSyY]*) AUTOSTART=yes ;; *) AUTOSTART=no ;; esac
fi
if [ "$AUTOSTART" = yes ]; then
  step "Configurando início automático"
  if [ "$(uname)" = "Darwin" ]; then
    PLIST="$HOME/Library/LaunchAgents/com.interviewhelper.server.plist"
    mkdir -p "$(dirname "$PLIST")"
    cat > "$PLIST" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.interviewhelper.server</string>
  <key>ProgramArguments</key><array><string>$HERE/.venv/bin/python</string><string>$HERE/run_server.py</string></array>
  <key>WorkingDirectory</key><string>$HERE</string>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
</dict></plist>
PL
    launchctl unload "$PLIST" 2>/dev/null || true
    launchctl load "$PLIST"
    echo "LaunchAgent criado: $PLIST"
  else
    UNIT="$HOME/.config/systemd/user/interview-helper.service"
    mkdir -p "$(dirname "$UNIT")"
    cat > "$UNIT" <<UN
[Unit]
Description=Interview Helper (local)

[Service]
WorkingDirectory=$HERE
ExecStart=$HERE/.venv/bin/python $HERE/run_server.py
Restart=on-failure

[Install]
WantedBy=default.target
UN
    systemctl --user daemon-reload
    systemctl --user enable --now interview-helper.service
    echo "Serviço systemd do usuário ativo: interview-helper.service"
  fi
fi

if [ "$(uname)" = "Darwin" ]; then
  step "Criando o app 'Interview Helper' em ~/Applications"
  mkdir -p "$HOME/Applications"
  APP="$HOME/Applications/Interview Helper.app"
  rm -rf "$APP"
  if osacompile -o "$APP" -e "do shell script quoted form of \"$HERE/start.sh\"" >/dev/null 2>&1; then
    echo "Pronto: abra pelo Spotlight (Cmd+Espaço, digite Interview Helper) ou arraste o app para o Dock."
  else
    echo "Não consegui criar o app; use ./start.sh"
  fi
fi

printf '\nInstalação concluída.\nPara abrir: app Interview Helper (macOS) ou ./start.sh  (use Chrome, Edge ou Brave; Safari e Firefox não capturam áudio de aba)\n'
[ "$LAUNCH" = 1 ] && ./start.sh || true
