#!/usr/bin/env bash
set -euo pipefail

# 1. Atualizar repositórios e instalar o Lite XL + dependências
sudo xbps-install -Suy lite-xl curl git

# 2. Instalar o lpm (Lite XL Plugin Manager) em ~/.local/bin se não existir
mkdir -p "$HOME/.local/bin"
export PATH="$HOME/.local/bin:$PATH"

if ! command -v lpm >/dev/null 2>&1; then
  echo "A descarregar o lpm..."
  ARCH="$(uname -m)"
  LPM_URL="https://github.com/lite-xl/lite-xl-plugin-manager/releases/latest/download/lpm.${ARCH}-linux"
  curl -fsSL "$LPM_URL" -o "$HOME/.local/bin/lpm"
  chmod +x "$HOME/.local/bin/lpm"
fi

# 3. Plugins essenciais
BASE_PLUGINS=(
  lsp
  lintplus
  editorconfig
  gitstatus
  projectsearch
  bracketinfo
  indentguide
)

# 4. Plugins da tua stack (descomenta os que precisares)
STACK_PLUGINS=(
  # language_python
  # language_js
  # language_ts
  # language_go
  # language_rust
  # language_c
  # language_php
  # language_sql
)

# 5. Instalar plugins
lpm update
for plugin in "${BASE_PLUGINS[@]}" "${STACK_PLUGINS[@]}"; do
  echo "A instalar: $plugin"
  lpm install "$plugin" || echo "Aviso: falha ao instalar $plugin"
done

echo "Concluído! Certifica-te de que ~/.local/bin está no teu PATH."
