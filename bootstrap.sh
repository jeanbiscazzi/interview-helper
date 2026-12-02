#!/usr/bin/env bash
# Instala ou atualiza o Interview Helper em ~/interview-helper (macOS / Linux).
# Uso: bash -c "$(curl -fsSL https://raw.githubusercontent.com/jeanbiscazzi/interview-helper/main/bootstrap.sh)"
# Atualizar = rodar o mesmo comando de novo. Suas chaves (.env) e seu perfil (profile.md) são mantidos.
set -e
REPO="${IH_REPO:-jeanbiscazzi/interview-helper}"
BRANCH="${IH_BRANCH:-main}"
DEST="${IH_DEST:-$HOME/interview-helper}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
echo "==> Baixando $REPO ($BRANCH)"
curl -fsSL "https://github.com/$REPO/archive/refs/heads/$BRANCH.tar.gz" -o "$TMP/ih.tar.gz"
tar -xzf "$TMP/ih.tar.gz" -C "$TMP"
SRC="$(find "$TMP" -mindepth 1 -maxdepth 1 -type d | head -1)"
mkdir -p "$DEST"
cp -R "$SRC/." "$DEST/"
chmod +x "$DEST/install.sh" "$DEST/start.sh"
echo "==> Arquivos em $DEST"
cd "$DEST"
exec ./install.sh "$@" < /dev/tty
