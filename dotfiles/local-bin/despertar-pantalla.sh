#!/usr/bin/env bash
# Turns the screen back on after waking up, without racing the seat.
# On resume hypridle used to fire dpms enable before logind handed the DRM device back
# to Hyprland ("Couldn't commit output eDP-2 for DPMS = true"); Hyprland gave up and the
# panel stayed dark while the session was alive. Here we wait for the session to be
# active and then toggle off/on so a real commit happens.

session=$(loginctl list-sessions --no-legend | awk -v u="$USER" '$3==u && $4=="seat0"{print $1}' | while read -r s; do
    [ "$(loginctl show-session "$s" -p Type --value)" = wayland ] && echo "$s"
done | head -1)

if [ -z "$HYPRLAND_INSTANCE_SIGNATURE" ]; then
    export HYPRLAND_INSTANCE_SIGNATURE=$(ls -t "$XDG_RUNTIME_DIR"/hypr/ | head -1)
fi

# Up to 15 s for the session to be active (it isn't while another VT is in front)
for _ in $(seq 30); do
    [ "$(loginctl show-session "$session" -p Active --value)" = yes ] && break
    sleep 0.5
done
sleep 1

hyprctl dispatch 'hl.dsp.dpms({ action = "disable" })'
sleep 0.5
hyprctl dispatch 'hl.dsp.dpms({ action = "enable" })'
