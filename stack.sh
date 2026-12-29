#!/usr/bin/env bash
# Completa a stack: SQLite e Tauri. Não apaga nada.
set -euo pipefail
export PATH="$HOME/.cargo/bin:$HOME/.bun/bin:$PATH"

# 1. SQLite e bibliotecas que o Tauri precisa para compilar
FALTA=()
for p in sqlite sqlite-devel libwebkit2gtk41-devel gtk+3-devel openssl-devel \
         librsvg-devel libayatana-appindicator-devel libxdo-devel; do
  if xbps-query -R "$p" >/dev/null 2>&1; then
    sudo xbps-install -Sy "$p"
  else
    FALTA+=("$p")
  fi
done

# 2. Ferramenta de linha de comandos do Tauri
bun add -g @tauri-apps/cli

[ ${#FALTA[@]} -eq 0 ] || echo "Pacotes não encontrados: ${FALTA[*]}"
echo "Stack pronta."
