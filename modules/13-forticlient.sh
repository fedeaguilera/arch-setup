#!/usr/bin/env bash
# FortiClient ZTNA 7.4 (VPN del trabajo, gestionada por el EMS de IT).
#
# - Se compila desde pkgbuilds/forticlient-7.4 (no desde AUR, que trae la 8.0).
# - gnome-keyring es obligatorio: FortiClient busca credenciales guardadas en el
#   llavero ANTES de abrir la ventana de usuario/contrasena; sin llavero falla
#   en silencio y la VPN queda en "Connecting" para siempre.
# - La regla de Hyprland que trae la ventanita de login al frente ya viene en
#   dotfiles/hypr/hyprland.lua (08-dotfiles.sh).
# - Lo que NO se puede automatizar: registrar el equipo en el EMS. El perfil de
#   la VPN lo baja el EMS solo despues de registrarse. Ver ~/notas-forticlient.md.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

if is_done "13-forticlient"; then log "13-forticlient: ya hecho, salteo"; exit 0; fi

log "Instalando gnome-keyring (llavero que necesita FortiClient)"
install_pacman gnome-keyring

log "Compilando FortiClient 7.4 desde pkgbuilds/forticlient-7.4"
build_dir="$(mktemp -d)"
cp "$REPO_DIR/pkgbuilds/forticlient-7.4/PKGBUILD" "$build_dir/"
( cd "$build_dir" && makepkg -s --noconfirm )
sudo pacman -U --noconfirm "$build_dir"/forticlient-*.pkg.tar.zst
rm -rf "$build_dir"

# AUR tiene otro paquete llamado `forticlient` (8.0): sin esto, `paru -Syu`
# ofreceria "actualizar" a la 8.0. El salto 7.4 -> 8.0 se hace a proposito.
if ! grep -qE '^IgnorePkg\s*=.*\bforticlient\b' /etc/pacman.conf; then
    log "Fijando forticlient en 7.4 (IgnorePkg en /etc/pacman.conf)"
    if grep -qE '^IgnorePkg\s*=' /etc/pacman.conf; then
        sudo sed -i -E 's/^(IgnorePkg\s*=.*)$/\1 forticlient/' /etc/pacman.conf
    else
        sudo sed -i -E 's/^#IgnorePkg\s*=.*$/IgnorePkg   = forticlient/' /etc/pacman.conf
    fi
fi

log "Habilitando forticlient.service"
sudo systemctl enable --now forticlient.service

log "Copiando notas-forticlient.md a ~/"
cp -f "$REPO_DIR/notas-forticlient.md" ~/notas-forticlient.md

mark_done "13-forticlient"
ok "13-forticlient listo. Falta a mano: registrar FortiClient en el EMS (ver ~/notas-forticlient.md)."
