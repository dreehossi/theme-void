
#!/usr/bin/env bash
set -Eeuo pipefail

# Void Purple Minimal
# Para Void Linux com runit e glibc.

if [ "$(id -u)" -eq 0 ]; then
    echo "Não executes este script como root."
    echo "Usa: bash install.sh"
    exit 1
fi

if ! command -v xbps-install >/dev/null 2>&1; then
    echo "Este script é exclusivo para Void Linux."
    exit 1
fi

echo "== Void Purple Minimal =="

sudo -v

echo "== A atualizar o sistema =="
sudo xbps-install -Syu

echo "== A instalar os pacotes essenciais =="

PACKAGES=(
    xorg
    xrandr
    setxkbmap
    i3
    i3status
    dmenu
    i3lock
    lightdm
    lightdm-gtk3-greeter
    dbus
    NetworkManager
    pipewire
    wireplumber
    alsa-pipewire
    epiphany
    thunar
    mpv
    feh
    zathura
    zathura-pdf-poppler
    git
    curl
    unzip
    base-devel
    pkg-config
    clang
    cmake
    dejavu-fonts-ttf
)

sudo xbps-install -y "${PACKAGES[@]}"

echo "== A preparar os diretórios =="

mkdir -p \
    "$HOME/.config/i3" \
    "$HOME/.config/gtk-3.0" \
    "$HOME/Downloads" \
    "$HOME/Documents" \
    "$HOME/Projects" \
    "$HOME/Music" \
    "$HOME/Videos" \
    "$HOME/Pictures/Wallpapers"

echo "== A guardar a configuração anterior =="

if [ -f "$HOME/.config/i3/config" ]; then
    BACKUP="$HOME/config-backup-$(date +%Y%m%d-%H%M%S)"
    mkdir -p "$BACKUP"
    cp -a "$HOME/.config/i3" "$BACKUP/"
    echo "Backup guardado em: $BACKUP"
fi

echo "== A configurar o i3 =="

cat > "$HOME/.config/i3/config" <<'EOF'
set $mod Mod4

font pango:DejaVu Sans Mono 10

# Terminal
bindsym $mod+Return exec xterm

# Aplicações
bindsym $mod+e exec thunar
bindsym $mod+b exec epiphany
bindsym $mod+m exec mpv
bindsym $mod+i exec feh
bindsym $mod+p exec zathura

# Bloquear e terminar sessão
bindsym $mod+Shift+x exec i3lock
bindsym $mod+Shift+e exec "i3-nagbar -t warning -m 'Terminar sessão?' -B 'Sair' 'i3-msg exit'"

# Navegação
bindsym $mod+h focus left
bindsym $mod+j focus down
bindsym $mod+k focus up
bindsym $mod+l focus right

# Mover janelas
bindsym $mod+Shift+h move left
bindsym $mod+Shift+j move down
bindsym $mod+Shift+k move up
bindsym $mod+Shift+l move right

# Layout
bindsym $mod+v split v
bindsym $mod+o split h
bindsym $mod+f fullscreen toggle
bindsym $mod+Shift+space floating toggle

# Workspaces
bindsym $mod+1 workspace number 1
bindsym $mod+2 workspace number 2
bindsym $mod+3 workspace number 3
bindsym $mod+4 workspace number 4

# Recarregar e reiniciar i3
bindsym $mod+Shift+c reload
bindsym $mod+Shift+r restart

# Teclado português
exec --no-startup-id setxkbmap -layout pt

# Áudio
exec --no-startup-id sh -c 'pgrep -x pipewire >/dev/null || pipewire'
exec --no-startup-id sh -c 'pgrep -x wireplumber >/dev/null || wireplumber'
exec --no-startup-id sh -c 'pgrep -x pipewire-pulse >/dev/null || pipewire-pulse'

# Barra
bar {
    status_command i3status
    position bottom
    colors {
        background #101014
        statusline #eeeeee
        separator #7030a0
        focused_workspace #7030a0 #7030a0 #ffffff
        inactive_workspace #101014 #101014 #888888
    }
}
EOF

echo "== A configurar serviços runit =="

for service in dbus NetworkManager lightdm; do
    if [ -d "/etc/sv/$service" ]; then
        if [ ! -e "/var/service/$service" ]; then
            sudo ln -s "/etc/sv/$service" "/var/service/$service"
        fi
    else
        echo "Aviso: serviço $service não encontrado."
    fi
done

echo "== A instalar Bun =="

if ! command -v bun >/dev/null 2>&1; then
    curl -fsSL https://bun.sh/install | bash
fi

export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

echo "== A instalar Rust =="

if ! command -v rustc >/dev/null 2>&1; then
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \
        | sh -s -- -y
fi

if [ -f "$HOME/.cargo/env" ]; then
    # shellcheck disable=SC1091
    source "$HOME/.cargo/env"
fi

echo "== A instalar ferramentas TypeScript =="

if command -v bun >/dev/null 2>&1; then
    bun add -g typescript typescript-language-server
fi

echo
echo "=================================="
echo " Void Purple Minimal instalado!"
echo "=================================="
echo
echo "Reinicia o computador para iniciar o LightDM."
echo "Depois, escolhe a sessão i3."
echo
echo "Nota: confirma o áudio e a ligação Wi-Fi após reiniciar."
