#!/usr/bin/env bash
# Run from a text console (Ctrl+Alt+F3) when the screen stays black after waking up.
# 1) Saves Hyprland's log and state (they live in /run and are lost on reboot).
# 2) Turns the screen off and on again and returns to the Hyprland session.

dir=~/logs/pantalla-negra-$(date +%F_%H%M%S)
mkdir -p "$dir"

inst=$(ls -t "$XDG_RUNTIME_DIR"/hypr/ | head -1)
cp "$XDG_RUNTIME_DIR/hypr/$inst/hyprland.log" "$dir/" 2>/dev/null
export HYPRLAND_INSTANCE_SIGNATURE=$inst
hyprctl monitors all > "$dir/monitors.txt" 2>&1
journalctl -b --since "-30min" --no-pager > "$dir/journal.txt"
journalctl -b -k --no-pager | grep -iE "amdgpu|drm|edp" > "$dir/kernel-gpu.txt"
for s in /sys/class/drm/card*-eDP-*; do
    echo "$s: $(cat "$s/status") $(cat "$s/enabled") dpms=$(cat "$s/dpms")"
done > "$dir/edp.txt"
echo "Logs guardados en $dir"

[ "$1" = "--solo-logs" ] && exit 0

echo "Apagando y prendiendo la pantalla..."
hyprctl dispatch 'hl.dsp.dpms({ action = "disable" })'
sleep 1
hyprctl dispatch 'hl.dsp.dpms({ action = "enable" })'

# Back to the graphical session (the VT switch forces a fresh modeset)
session=$(loginctl list-sessions --no-legend | awk -v u="$USER" '$3==u && $4=="seat0"{print $1}' | while read -r s; do
    [ "$(loginctl show-session "$s" -p Type --value)" = wayland ] && echo "$s"
done | head -1)
echo "Volviendo a Hyprland (sesión $session)..."
sleep 1
loginctl activate "$session"
