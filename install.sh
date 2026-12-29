#!/usr/bin/env bash
# Void Linux (glibc) + i3wm | MacBook Air 2011 | preto, roxo, branco
# Pára no primeiro erro, para não continuar a meio
set -euo pipefail

KB="pt"   # layout do teclado: "pt" ou "us"

# Tem de correr como utilizador normal; o sudo é pedido quando preciso
[ "$EUID" -ne 0 ] || { echo "Corre sem sudo."; exit 1; }
DIR="$(cd "$(dirname "$0")" && pwd)"
sudo -v

# ===== 1. ATUALIZAR O SISTEMA =====
# Atualiza o gestor de pacotes, o sistema e ativa o repositório nonfree (microcode Intel)
sudo xbps-install -Syu xbps || true
sudo xbps-install -Syu
sudo xbps-install -Sy void-repo-nonfree
sudo xbps-install -S

# ===== 2. INSTALAR PACOTES =====
PKGS=(
  # gráfica, vídeo e microcode do processador
  mesa-dri libva-intel-driver intel-ucode
  # firmware de Wi-Fi e Bluetooth
  linux-firmware-intel linux-firmware-network linux-firmware-broadcom
  # Bluetooth, som e controlo da ventoinha do Mac
  bluez libspa-bluetooth pipewire wireplumber alsa-pipewire mbpfan
  # servidor gráfico, teclado, touchpad e sessão
  xorg-minimal xf86-input-libinput xrandr setxkbmap dbus elogind
  # ecrã de login
  lightdm lightdm-gtk3-greeter
  # i3, bloqueio, barra, pesquisa, relógio, wallpaper, notificações
  i3 i3lock polybar rofi conky feh dunst
  # terminal, browser, capturas, brilho, media, imagens
  alacritty surf maim xclip brightnessctl playerctl ImageMagick
  # fonte de reserva
  dejavu-fonts-ttf
  # desenvolvimento
  git curl unzip base-devel pkg-config clang rustup neovim tmux ripgrep
)
# Só instala o NetworkManager se ainda não houver gestor de rede ativo
REDE_NOVA=0
if [ ! -e /var/service/dhcpcd ] && [ ! -e /var/service/wpa_supplicant ]; then
  PKGS+=(NetworkManager); REDE_NOVA=1
fi
# Confirma que cada pacote existe, para um nome errado não travar tudo
OK=(); FALTA=()
for p in "${PKGS[@]}"; do
  if xbps-query -R "$p" >/dev/null 2>&1; then OK+=("$p"); else FALTA+=("$p"); fi
done
sudo xbps-install -y "${OK[@]}"

# ===== 3. FONTE JETBRAINS MONO =====
# Descarrega a fonte oficial e instala-a para todo o sistema
curl -fL -o /tmp/jbmono.zip https://github.com/JetBrains/JetBrainsMono/releases/download/v2.304/JetBrainsMono-2.304.zip
sudo mkdir -p /usr/share/fonts/JetBrainsMono
sudo unzip -n -j /tmp/jbmono.zip 'fonts/ttf/*' -d /usr/share/fonts/JetBrainsMono
sudo fc-cache -f

# ===== 4. RUST E BUN =====
# Instala o Rust (com autocompletar e linter) e o Bun
[ -x "$HOME/.cargo/bin/rustup" ] || rustup-init -y
export PATH="$HOME/.cargo/bin:$HOME/.bun/bin:$PATH"
rustup default stable
rustup component add rust-analyzer clippy rustfmt
command -v bun >/dev/null || curl -fsSL https://bun.sh/install | bash
# Suporte a TypeScript no editor
bun add -g typescript@5 typescript-language-server
# Ferramenta do Tree-sitter (a compilação demora)
command -v tree-sitter >/dev/null || cargo install --locked tree-sitter-cli
# Deixa o cargo e o bun disponíveis no terminal e no i3
LINHA='export PATH="$HOME/.cargo/bin:$HOME/.bun/bin:$PATH"'
for f in ~/.bashrc ~/.profile ~/.xprofile; do
  grep -qxF "$LINHA" "$f" 2>/dev/null || echo "$LINHA" >> "$f"
done

# ===== 5. BACKUP =====
# COPIA as configurações antigas; os originais não são removidos
BK="$HOME/config-backup-$(date +%F-%H%M%S)"
mkdir -p "$BK"
for c in i3 polybar rofi conky alacritty dunst nvim tmux; do
  if [ -e "$HOME/.config/$c" ]; then cp -a "$HOME/.config/$c" "$BK/"; fi
done
mkdir -p ~/.config/{i3,polybar,rofi,conky,alacritty,dunst,nvim,tmux} \
         ~/.local/bin ~/Imagens/wallpapers

# ===== 6. WALLPAPER =====
# Usa as imagens da pasta wallpapers/ do repositório; sem ela, cria um fundo de pontos
if [ -d "$DIR/wallpapers" ]; then
  cp -r "$DIR/wallpapers/." ~/Imagens/wallpapers/
else
  convert -size 40x40 xc:'#0b0b0b' -fill '#211a2e' -draw 'circle 20,20 20,8' /tmp/dot.png
  convert -size 1440x900 tile:/tmp/dot.png ~/Imagens/wallpapers/pontos.png
fi
# Fundo do ecrã de login e do bloqueio
sudo mkdir -p /usr/share/backgrounds
convert -size 40x40 xc:'#0b0b0b' -fill '#211a2e' -draw 'circle 20,20 20,8' /tmp/dot.png
convert -size 1440x900 tile:/tmp/dot.png /tmp/dree.png
sudo cp /tmp/dree.png /usr/share/backgrounds/dree.png

# ===== 7. i3: JANELAS E ATALHOS =====
cat > ~/.config/i3/config <<'EOF'
# Mod4 = tecla Cmd do Mac
set $mod Mod4
font pango:JetBrains Mono 10
floating_modifier $mod
default_border pixel 2
default_floating_border pixel 2
gaps inner 8
# cores das bordas: borda fundo texto indicador filho
client.focused          #a855f7 #a855f7 #ffffff #c084fc #a855f7
client.unfocused        #1a1a1a #0b0b0b #888888 #1a1a1a #1a1a1a
client.focused_inactive #2e1a47 #0b0b0b #ffffff #2e1a47 #2e1a47

# pesquisa rápida (Spotlight) e pesquisa de ficheiros
bindsym $mod+space exec rofi -show combi -modes combi -combi-modes "drun,window,run"
bindsym $mod+Shift+f exec rofi -show filebrowser -modes filebrowser
# programas
bindsym $mod+Return exec alacritty
bindsym $mod+b exec surf https://duckduckgo.com
# janelas
bindsym $mod+q kill
bindsym $mod+f fullscreen toggle
bindsym $mod+Shift+space floating toggle
bindsym $mod+h focus left
bindsym $mod+j focus down
bindsym $mod+k focus up
bindsym $mod+l focus right
bindsym $mod+Shift+h move left
bindsym $mod+Shift+j move down
bindsym $mod+Shift+k move up
bindsym $mod+Shift+l move right
bindsym $mod+v split v
bindsym $mod+g split h
# áreas de trabalho
bindsym $mod+1 workspace number 1
bindsym $mod+2 workspace number 2
bindsym $mod+3 workspace number 3
bindsym $mod+4 workspace number 4
bindsym $mod+5 workspace number 5
bindsym $mod+Shift+1 move container to workspace number 1
bindsym $mod+Shift+2 move container to workspace number 2
bindsym $mod+Shift+3 move container to workspace number 3
bindsym $mod+Shift+4 move container to workspace number 4
bindsym $mod+Shift+5 move container to workspace number 5
# sistema: reiniciar i3, sair, bloquear, captura
bindsym $mod+Shift+r restart
bindsym $mod+Shift+e exec i3-msg exit
bindsym $mod+Shift+x exec i3lock -i /usr/share/backgrounds/dree.png
bindsym Print exec sh -c 'maim -s | xclip -selection clipboard -t image/png'
bindsym $mod+Shift+s exec sh -c 'maim -s | xclip -selection clipboard -t image/png'
# som
bindsym XF86AudioRaiseVolume exec wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+
bindsym XF86AudioLowerVolume exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
bindsym XF86AudioMute exec wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
bindsym XF86AudioPlay exec playerctl play-pause
# brilho do ecrã (F1/F2)
bindsym XF86MonBrightnessUp exec brightnessctl set 5%+
bindsym XF86MonBrightnessDown exec brightnessctl -n set 5%-
# luz do teclado (F5/F6)
bindsym XF86KbdBrightnessUp exec brightnessctl -d smc::kbd_backlight set 10%+
bindsym XF86KbdBrightnessDown exec brightnessctl -d smc::kbd_backlight set 10%-

# arranque automático: som, notificações, wallpaper, barra, relógio
exec --no-startup-id pipewire
exec --no-startup-id dunst
exec_always --no-startup-id feh --randomize --bg-fill ~/Imagens/wallpapers
exec_always --no-startup-id sh -c 'pkill -x polybar; polybar main'
exec_always --no-startup-id sh -c 'pkill -x conky; sleep 1; conky -c ~/.config/conky/conky.conf'
EOF

# ===== 8. BARRA DE CIMA =====
# Áreas de trabalho, hora, Wi-Fi, volume e bateria
cat > ~/.config/polybar/config.ini <<'EOF'
[bar/main]
width = 100%
height = 26
background = #0b0b0b
foreground = #ffffff
font-0 = JetBrains Mono:size=10;3
padding = 2
module-margin = 2
modules-left = ws
modules-center = date
modules-right = wifi audio battery

[module/ws]
type = internal/xworkspaces
label-active = ●
label-active-foreground = #a855f7
label-occupied = ●
label-empty = ○
label-active-padding = 1
label-occupied-padding = 1
label-empty-padding = 1

[module/date]
type = internal/date
date = %d/%m
time = %H:%M
label = %date%  %time%

[module/wifi]
type = internal/network
interface-type = wireless
label-connected = %essid%
label-disconnected = sem rede

[module/audio]
type = internal/pulseaudio
label-volume = vol %percentage%%
label-muted = mudo

[module/battery]
type = internal/battery
battery = BAT0
adapter = ADP1
label-charging = bat %percentage%%+
label-discharging = bat %percentage%%
label-full = bat 100%
EOF

# ===== 9. RELÓGIO DE PONTOS (como no vídeo) =====
# Desenha cada número numa grelha de pontos
cat > ~/.local/bin/dotclock <<'EOF'
#!/usr/bin/env bash
declare -A D=(
 [0]="01110 10001 10011 10101 11001 10001 01110"
 [1]="00100 01100 00100 00100 00100 00100 01110"
 [2]="01110 10001 00001 00110 01000 10000 11111"
 [3]="11110 00001 00001 01110 00001 00001 11110"
 [4]="00010 00110 01010 10010 11111 00010 00010"
 [5]="11111 10000 11110 00001 00001 10001 01110"
 [6]="01110 10000 10000 11110 10001 10001 01110"
 [7]="11111 00001 00010 00100 01000 01000 01000"
 [8]="01110 10001 10001 01110 10001 10001 01110"
 [9]="01110 10001 10001 01111 00001 00001 01110"
 [:]="0 0 1 0 1 0 0"
)
t=$(date +%H:%M)
for r in {0..6}; do
  line=""
  for ((i=0; i<${#t}; i++)); do
    c=${t:i:1}
    read -ra g <<< "${D[$c]}"
    bits=${g[r]}; s=""
    for ((j=0; j<${#bits}; j++)); do
      if [ "${bits:j:1}" = 1 ]; then s+="● "; else s+="  "; fi
    done
    if [ "$c" = ":" ]; then s='${color1}'"$s"'${color}'; fi
    line+="$s  "
  done
  echo "$line"
done
EOF
chmod +x ~/.local/bin/dotclock

# Mostra o relógio no meio do ambiente de trabalho
cat > ~/.config/conky/conky.conf <<'EOF'
conky.config = {
  own_window = true, own_window_type = 'override',
  own_window_transparent = true, double_buffer = true,
  alignment = 'middle_middle', use_xft = true,
  font = 'JetBrains Mono:size=11', update_interval = 5,
  default_color = 'ffffff', color1 = 'a855f7',
}
conky.text = [[
${execpi 5 ~/.local/bin/dotclock}
${alignc}${color1}${execi 60 date +%d/%m/%Y}
]]
EOF

# ===== 10. PESQUISA, TERMINAL E NOTIFICAÇÕES =====
# Aparência do Spotlight
cat > ~/.config/rofi/config.rasi <<'EOF'
configuration { font: "JetBrains Mono 11"; }
* { background-color: #0b0b0b; text-color: #ffffff; }
window { width: 35%; border: 2px; border-color: #a855f7; border-radius: 8px; }
inputbar { padding: 12px; children: [ entry ]; }
entry { placeholder: "Pesquisar..."; }
listview { lines: 7; }
element { padding: 6px 12px; }
element selected { background-color: #a855f7; }
element-text { background-color: inherit; text-color: inherit; }
EOF

# Cores e fonte do terminal
cat > ~/.config/alacritty/alacritty.toml <<'EOF'
[window]
padding = { x = 10, y = 10 }
[font]
normal = { family = "JetBrains Mono" }
size = 10
[colors.primary]
background = "#0b0b0b"
foreground = "#ffffff"
[colors.cursor]
cursor = "#a855f7"
text = "#0b0b0b"
[colors.selection]
background = "#4c1d95"
text = "#ffffff"
EOF

# Aparência das notificações
cat > ~/.config/dunst/dunstrc <<'EOF'
[global]
font = JetBrains Mono 10
frame_color = "#a855f7"
corner_radius = 6
[urgency_low]
background = "#0b0b0b"
foreground = "#ffffff"
[urgency_normal]
background = "#0b0b0b"
foreground = "#ffffff"
EOF

# ===== 11. TMUX (dividir o terminal) =====
cat > ~/.config/tmux/tmux.conf <<'EOF'
set -g prefix C-a
unbind C-b
bind C-a send-prefix
set -g mouse on
set -g base-index 1
set -sg escape-time 10
set -g default-terminal "tmux-256color"
set -as terminal-features ",alacritty:RGB"
bind | split-window -h -c "#{pane_current_path}"
bind - split-window -v -c "#{pane_current_path}"
set -g status-style "bg=#0b0b0b,fg=#ffffff"
set -g window-status-current-style "fg=#a855f7,bold"
set -g pane-active-border-style "fg=#a855f7"
set -g status-left "#[fg=#a855f7,bold] #S "
set -g status-right " %H:%M "
EOF

# ===== 12. NEOVIM =====
# Tema, árvore de ficheiros, cores de sintaxe e autocompletar
cat > ~/.config/nvim/init.lua <<'EOF'
vim.g.mapleader = " "
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1
local o = vim.opt
o.number, o.relativenumber, o.termguicolors = true, true, true
o.expandtab, o.shiftwidth, o.tabstop = true, 2, 2
o.clipboard = "unnamedplus"
o.completeopt = { "menuone", "noselect", "popup" }

-- gestor de plugins
local lazy = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazy) then
  vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim", lazy })
end
o.rtp:prepend(lazy)

require("lazy").setup({
  -- tema preto, roxo e branco
  { "folke/tokyonight.nvim", priority = 1000, config = function()
      require("tokyonight").setup({
        style = "night",
        on_colors = function(c)
          c.bg, c.bg_dark, c.fg = "#0b0b0b", "#0b0b0b", "#ffffff"
          c.blue, c.cyan = "#a855f7", "#c084fc"
        end,
      })
      vim.cmd.colorscheme("tokyonight")
    end },
  -- árvore de ficheiros (Espaço+E)
  { "nvim-tree/nvim-tree.lua", config = function()
      require("nvim-tree").setup({ renderer = { icons = { show = {
        file = false, folder = false, git = false } } } })
      vim.keymap.set("n", "<leader>e", "<cmd>NvimTreeToggle<cr>")
    end },
  { "nvim-treesitter/nvim-treesitter", branch = "main", lazy = false },
  { "neovim/nvim-lspconfig" },
})

-- cores de sintaxe
vim.api.nvim_create_autocmd("FileType", {
  callback = function() pcall(vim.treesitter.start) end,
})

-- ajuda inteligente para TypeScript e Rust
local bun = vim.env.HOME .. "/.bun/bin/"
vim.lsp.config("ts_ls", {
  cmd = { bun .. "bun", "--bun", bun .. "typescript-language-server", "--stdio" },
})
vim.lsp.enable({ "ts_ls", "rust_analyzer" })
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(a)
    vim.lsp.completion.enable(true, a.data.client_id, a.buf, { autotrigger = true })
  end,
})
EOF
# Descarrega já os plugins e as linguagens
nvim --headless "+Lazy! sync" +qa
nvim --headless -c "lua require('nvim-treesitter').install({'rust','typescript','javascript','tsx','vue','html','css','json','toml','lua','bash'}):wait(600000)" -c qa

# ===== 13. LOGIN, TECLADO E TOUCHPAD =====
sudo mkdir -p /etc/lightdm/lightdm.conf.d /etc/X11/xorg.conf.d
# Diz ao ecrã de login para abrir o i3
printf '[Seat:*]\ngreeter-session=lightdm-gtk-greeter\nuser-session=i3\n' |
  sudo tee /etc/lightdm/lightdm.conf.d/50-i3.conf >/dev/null
# Aparência do ecrã de login
printf '[greeter]\nbackground=/usr/share/backgrounds/dree.png\ntheme-name=Adwaita-dark\nfont-name=JetBrains Mono 11\n' |
  sudo tee /etc/lightdm/lightdm-gtk-greeter.conf >/dev/null
# Layout do teclado, toque para clicar e scroll natural
sudo tee /etc/X11/xorg.conf.d/00-input.conf >/dev/null <<EOF
Section "InputClass"
  Identifier "teclado"
  MatchIsKeyboard "on"
  Option "XkbLayout" "$KB"
EndSection
Section "InputClass"
  Identifier "touchpad"
  MatchIsTouchpad "on"
  Driver "libinput"
  Option "Tapping" "on"
  Option "NaturalScrolling" "true"
EndSection
EOF

# ===== 14. LUZ DO TECLADO DO MAC =====
# Carrega o módulo da Apple e permite mudar a luz sem sudo
sudo mkdir -p /etc/modules-load.d /etc/udev/rules.d
echo applesmc | sudo tee /etc/modules-load.d/applesmc.conf >/dev/null
echo 'ACTION=="add", SUBSYSTEM=="leds", KERNEL=="smc::kbd_backlight", RUN+="/bin/chgrp input /sys/class/leds/%k/brightness", RUN+="/bin/chmod g+w /sys/class/leds/%k/brightness"' |
  sudo tee /etc/udev/rules.d/90-kbd-backlight.rules >/dev/null

# ===== 15. SOM =====
# Liga o PipeWire ao WirePlumber e às aplicações
sudo mkdir -p /etc/pipewire/pipewire.conf.d /etc/alsa/conf.d
sudo ln -sf /usr/share/examples/wireplumber/10-wireplumber.conf /etc/pipewire/pipewire.conf.d/
sudo ln -sf /usr/share/examples/pipewire/20-pipewire-pulse.conf /etc/pipewire/pipewire.conf.d/
sudo ln -sf /usr/share/alsa/alsa.conf.d/50-pipewire.conf /etc/alsa/conf.d/
sudo ln -sf /usr/share/alsa/alsa.conf.d/99-pipewire-default.conf /etc/alsa/conf.d/

# ===== 16. PERMISSÕES E SERVIÇOS =====
# Dá ao teu utilizador acesso a som, vídeo, rede e Bluetooth
sudo usermod -aG audio,video,input,network,bluetooth "$USER"
# Aplica o microcode no arranque
sudo xbps-reconfigure -f "linux$(uname -r | cut -d. -f1,2)" || true
# Ativa um serviço só se existir e ainda não estiver ativo
ativar() {
  if [ -d "/etc/sv/$1" ] && [ ! -e "/var/service/$1" ]; then
    sudo ln -s "/etc/sv/$1" /var/service/
  fi
}
ativar dbus; ativar bluetoothd; ativar mbpfan
if [ "$REDE_NOVA" = 1 ]; then ativar NetworkManager; fi

# ===== 17. FIM =====
[ ${#FALTA[@]} -eq 0 ] || echo "Pacotes não encontrados: ${FALTA[*]}"
if [ "$REDE_NOVA" = 1 ]; then echo "Wi-Fi: depois de reiniciar, usa nmtui."; fi
read -rp "Feito. Carrega Enter para reiniciar no ecrã de login..."
ativar lightdm
sudo reboot
