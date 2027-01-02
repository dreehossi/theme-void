sed -i -E '/^[[:space:]]*bindsym[[:space:]]+\$mod\+(Shift\+space|space|d|Shift\+[eE])[[:space:]]/s/^/#/' ~/.config/i3/config && i3 -C
