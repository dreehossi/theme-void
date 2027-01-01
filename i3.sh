#!/usr/bin/env bash
set -euo pipefail

echo "==> Instalando pacotes no Void Linux (i3, BT, Rofi, LightDM, temas)..."
sudo xbps-install -Sy \
  i3 i3status polybar dunst feh alacritty rofi thunar \
  conky jq pulseaudio-utils brightnessctl xdotool \
  bluez blueman nerd-fonts xsetroot \
  lightdm lightdm-gtk-greeter dbus

echo "==> Ativando serviços dbus, bluetoothd e lightdm no runit..."
for svc in dbus bluetoothd; do
  if [ -d "/etc/sv/$svc" ] && [ ! -e "/var/service/$svc" ]; then
    sudo ln -s "/etc/sv/$svc" "/var/service/"
  fi
done

for dm in sddm gdm lxdm slim; do
  [ -L "/var/service/$dm" ] && sudo rm -f "/var/service/$dm"
done

if [ -d /etc/sv/lightdm ] && [ ! -e /var/service/lightdm ]; then
  sudo ln -s /etc/sv/lightdm /var/service/
fi

echo "==> Adicionando utilizador aos grupos video e bluetooth..."
sudo usermod -aG video,bluetooth "$USER" || true

echo "==> Criando estrutura de diretórios..."
mkdir -p ~/.config/{i3,polybar,conky,dunst,eww,rofi,scripts}

# 1. Wallpaper padrão (com fallback sólido #101014)
cat > ~/.config/scripts/wallpaper.sh <<'EOF'
#!/usr/bin/env bash
IMG="${1:-$HOME/Pictures/wallpaper.png}"
if [ -f "$IMG" ]; then
  feh --no-fehbg --bg-fill "$IMG"
else
  xsetroot -solid "#101014"
fi
EOF
chmod +x ~/.config/scripts/wallpaper.sh

# 2. Estado do Bluetooth para a Polybar
cat > ~/.config/scripts/bt-status.sh <<'EOF'
#!/usr/bin/env bash
if ! command -v bluetoothctl >/dev/null 2>&1; then
  echo "BT: N/A"
  exit 0
fi

POWERED=$(bluetoothctl show 2>/dev/null | awk '/Powered:/ {print $2}')
if [ "$POWERED" != "yes" ]; then
  echo "%{F#9E9AA6}󰂲 BT off%{F-}"
  exit 0
fi

DEV=$(bluetoothctl devices Connected 2>/dev/null | head -n1 | cut -d' ' -f3-)
if [ -n "$DEV" ]; then
  echo "%{F#A66B8C}󰂱 ${DEV}%{F-}"
else
  echo "%{F#E8E6EB}󰂯 BT on%{F-}"
fi
EOF
chmod +x ~/.config/scripts/bt-status.sh

# 3. Menu de energia horizontal
cat > ~/.config/scripts/powermenu.sh <<'EOF'
#!/usr/bin/env bash
chosen=$(printf "Shutdown\nReboot\nLogout" | rofi -dmenu -p "Power" -theme ~/.config/rofi/power.rasi)
case "$chosen" in
  Shutdown) sudo poweroff || loginctl poweroff ;;
  Reboot)   sudo reboot || loginctl reboot ;;
  Logout)   i3-msg exit ;;
esac
EOF
chmod +x ~/.config/scripts/powermenu.sh

# 4. Rofi (paleta escura #1C1C23 + #75445F + #A66B8C)
cat > ~/.config/rofi/config.rasi <<'EOF'
configuration {
  modi: "drun,run";
  show-icons: true;
  drun-display-format: "{name}";
  font: "JetBrainsMono Nerd Font 10";
}

window {
  width: 420px;
  border-radius: 14px;
  background-color: #1C1C23;
  border: 2px solid #A66B8C;
  padding: 14px;
}

mainbox {
  background-color: transparent;
}

inputbar {
  background-color: #34343D;
  text-color: #E8E6EB;
  border-radius: 8px;
  padding: 8px 10px;
  margin: 0 0 10px 0;
}

prompt, entry {
  background-color: transparent;
  text-color: #E8E6EB;
}

listview {
  lines: 8;
  scrollbar: false;
  background-color: transparent;
}

element {
  padding: 8px 10px;
  border-radius: 8px;
  background-color: transparent;
  text-color: #E8E6EB;
}

element selected {
  background-color: #75445F;
  text-color: #E8E6EB;
}
EOF

cat > ~/.config/rofi/power.rasi <<'EOF'
window {
  width: 460px;
  border-radius: 12px;
  background-color: #1C1C23;
  border: 2px solid #A66B8C;
  padding: 10px;
}

listview {
  layout: horizontal;
  lines: 1;
  background-color: transparent;
}

element {
  padding: 14px 18px;
  margin: 0 6px;
  border-radius: 8px;
  background-color: #34343D;
  text-color: #E8E6EB;
}

element selected {
  background-color: #75445F;
  text-color: #E8E6EB;
}
EOF

# 5. Dunst (notificações #1C1C23 + moldura #75445F)
cat > ~/.config/dunst/dunstrc <<'EOF'
[global]
    font = JetBrainsMono Nerd Font 10
    frame_width = 2
    frame_color = "#75445F"
    separator_color = "#34343D"
    corner_radius = 10
    padding = 12
    horizontal_padding = 14
    offset = 20x52

[urgency_low]
    background = "#1C1C23"
    foreground = "#9E9AA6"
    frame_color = "#34343D"
    timeout = 5

[urgency_normal]
    background = "#1C1C23"
    foreground = "#E8E6EB"
    frame_color = "#75445F"
    timeout = 8

[urgency_critical]
    background = "#75445F"
    foreground = "#E8E6EB"
    frame_color = "#A66B8C"
    timeout = 0
EOF

# 6. Alternar painel inferior esquerdo (eww com fallback)
cat > ~/.config/scripts/toggle-panel.sh <<'EOF'
#!/usr/bin/env bash
if command -v eww >/dev/null 2>&1; then
  eww daemon --no-daemonize >/dev/null 2>&1 &
  sleep 0.2
  eww open sidepanel --toggle
else
  dunstctl history-pop
  VOL=$(pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | awk '{print $5}' | head -n1)
  BRI=$(brightnessctl -m 2>/dev/null | awk -F, '{print $4}')
  BT=$(bluetoothctl show 2>/dev/null | awk '/Powered:/ {print $2}')
  notify-send "Painel Rápido" "Volume: ${VOL:-N/A} | Brilho: ${BRI:-N/A} \vert{} BT:${BT:-N/A}"
fi
EOF
chmod +x ~/.config/scripts/toggle-panel.sh

# 7. Polybar (barra superior #1C1C23 + foco #75445F + borda #34343D)
cat > ~/.config/polybar/config.ini <<'EOF'
[colors]
bg       = #1C1C23
bg-pill  = #34343D
fg       = #E8E6EB
muted    = #9E9AA6
accent   = #75445F
border   = #A66B8C

[bar/top]
width = 96%
offset-x = 2%
offset-y = 10
height = 30
radius = 14
background = ${colors.bg}
foreground = ${colors.fg}
border-size = 1
border-color = ${colors.bg-pill}
padding-left = 14
padding-right = 14
module-margin = 8
modules-left = i3
modules-right = bluetooth cpu memory date

[module/i3]
type = internal/i3
pin-workspaces = true
label-focused = " %name% "
label-focused-background = ${colors.accent}
label-focused-foreground = ${colors.fg}
label-focused-underline  = ${colors.border}
label-unfocused = " %name% "
label-unfocused-background = ${colors.bg-pill}
label-unfocused-foreground = ${colors.muted}
label-urgent = " %name% "
label-urgent-background = #D9536F
label-urgent-foreground = ${colors.fg}

[module/bluetooth]
type = custom/script
exec = ~/.config/scripts/bt-status.sh
interval = 5
click-left = blueman-manager &
click-right = bluetoothctl power toggle

[module/cpu]
type = internal/cpu
label = "CPU %percentage%%"

[module/memory]
type = internal/memory
label = "RAM %percentage_used%%"

[module/date]
type = internal/date
date = "%H:%M"
label = "%date%"
EOF

# 8. Conky (canto superior direito com gráficos #75445F e #A66B8C)
cat > ~/.config/conky/conky.conf <<'EOF'
conky.config = {
    own_window = true,
    own_window_type = 'desktop',
    own_window_transparent = true,
    own_window_argb_visual = true,
    alignment = 'top_right',
    gap_x = 40,
    gap_y = 70,
    double_buffer = true,
    use_xft = true,
    font = 'JetBrainsMono Nerd Font:size=9',
    default_color = 'E8E6EB',
};

conky.text = [[
${color A66B8C}SYS MONITOR${color}
CPU ${cpu cpu0}% ${goto 90}${cpugraph cpu0 24,140 75445F A66B8C -t}
RAM $memperc% ${goto 90}${memgraph 24,140 75445F A66B8C -t}
NET ${downspeed eth0} ${goto 90}${downspeedgraph eth0 24,140 75445F A66B8C -t}
]];
EOF

# 9. eww (painel inferior esquerdo com a nova paleta)
cat > ~/.config/eww/eww.yuck <<'EOF'
(defwindow sidepanel
  :monitor 0
  :geometry (geometry :x "24px" :y "48px" :width "280px" :height "340px" :anchor "bottom left")
  :stacking "fg"
  :windowtype "dock"
  (box :orientation "v" :space-evenly false :class "panel"
    (label :text "Notificações & Controles" :class "title")
    (box :orientation "h" :spacing 8
      (label :text "☀")
      (scale :min 0 :max 100 :value 60 :onchange "brightnessctl s {}%"))
    (box :orientation "h" :spacing 8
      (label :text "♪")
      (scale :min 0 :max 100 :value 50 :onchange "pactl set-sink-volume @DEFAULT_SINK@ {}%"))
    (box :orientation "h" :spacing 8 :class "actions"
      (button :onclick "bluetoothctl power on && blueman-manager &" "󰂯 BT On")
      (button :onclick "bluetoothctl power off" "󰂲 BT Off"))
    (box :orientation "h" :spacing 10 :class "actions"
      (button :onclick "dunstctl history-pop" "Hist")
      (button :onclick "dunstctl close-all" "Limpar")
      (button :onclick "rofi -show drun" "Apps"))))
EOF

cat > ~/.config/eww/eww.scss <<'EOF'
.panel {
  background-color: rgba(28, 28, 35, 0.94);
  border: 1px solid #34343D;
  border-radius: 16px;
  padding: 14px;
  color: #E8E6EB;
}
.title {
  font-weight: bold;
  margin-bottom: 10px;
  color: #A66B8C;
}
.actions { margin-top: 8px; }
.actions button {
  background-color: #34343D;
  color: #E8E6EB;
  border-radius: 10px;
  padding: 6px 10px;
}
.actions button:hover {
  background-color: #75445F;
}
EOF

# 10. Configuração do i3 (Paleta + Tiling + Floating + Scratchpad + Rofi + Powermenu)
cat > ~/.config/i3/rice-snippet.conf <<'EOF'
# Paleta de cores
set $bg-wall    #101014
set $bg-bar     #1C1C23
set $fg         #E8E6EB
set $inactive   #34343D
set $focused    #75445F
set $border-act #A66B8C
set $urgent     #D9536F

# class                 border       background   text      indicator    child_border
client.focused          $border-act  $focused$fg       $border-act$border-act
client.focused_inactive $inactive    $bg-bar$fg       $inactive$inactive
client.unfocused        $inactive$bg-bar      #9E9AA6   $inactive$inactive
client.urgent           $urgent      $urgent$fg       $urgent$urgent
client.placeholder      $bg-wall     $bg-wall$fg       $bg-wall$bg-wall
client.background       $bg-wall

gaps inner 10
gaps outer 6
smart_gaps on
default_border pixel 2
default_floating_border pixel 2

bindsym $mod+Shift+space floating toggle
bindsym $mod+space focus mode_toggle
bindsym $mod+s sticky toggle
floating_modifier $mod

for_window [window_role="pop-up"] floating enable
for_window [window_role="task_dialog"] floating enable
for_window [window_type="dialog"] floating enable
for_window [class="Pavucontrol|Nm-connection-editor|Lxappearance|Nitrogen|Arandr|Thunar"] floating enable, move position center
for_window [class="Blueman-manager"] floating enable, resize set 650 450, move position center
for_window [class="Gnome-calculator|Galculator"] floating enable, resize set 340 460, move position center

for_window [instance="dropdown_term"] floating enable, resize set 900 500, move position center, move scratchpad
exec_always --no-startup-id alacritty --class Alacritty,dropdown_term
bindsym $mod+grave [instance="dropdown_term"] scratchpad show

exec_always --no-startup-id ~/.config/scripts/wallpaper.sh
exec_always --no-startup-id pkill -x polybar; polybar top &
exec_always --no-startup-id pkill -x conky; conky -c ~/.config/conky/conky.conf &
exec_always --no-startup-id pkill -x dunst; dunst &

bindsym $mod+d exec --no-startup-id rofi -show drun
bindsym $mod+n exec --no-startup-id ~/.config/scripts/toggle-panel.sh
bindsym $mod+Shift+e exec --no-startup-id ~/.config/scripts/powermenu.sh
EOF

if ! grep -q "rice-snippet.conf" ~/.config/i3/config 2>/dev/null; then
  echo "include ~/.config/i3/rice-snippet.conf" >> ~/.config/i3/config
fi

# 11. LightDM GTK Greeter (alinhado com a paleta escura)
sudo mkdir -p /etc/lightdm
sudo tee /etc/lightdm/lightdm-gtk-greeter.conf >/dev/null <<'EOF'
[greeter]
background = #101014
theme-name = Adwaita-dark
icon-theme-name = Papirus
font-name = JetBrainsMono Nerd Font 11
position = 50%,center 50%,center
panel-position = top
EOF

echo "==> Pronto! Recarrega o i3 com Mod+Shift+r (ou reinicia para usar o LightDM)."