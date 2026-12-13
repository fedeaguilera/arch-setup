#!/usr/bin/env bash
# Limpia la caché de paquetes de pacman (/var/cache/pacman/pkg).
# Deja solo la última versión de cada paquete instalado y borra
# todo lo de paquetes desinstalados. Pide la contraseña de sudo.
set -euo pipefail

echo "Caché antes:"; du -sh /var/cache/pacman/pkg

if ! command -v paccache >/dev/null; then
    echo "Instalando pacman-contrib (trae paccache)..."
    sudo pacman -S --needed --noconfirm pacman-contrib
fi

sudo paccache -rk1    # instalados: conservar 1 versión
sudo paccache -ruk0   # desinstalados: no conservar ninguna

echo; echo "Caché después:"; du -sh /var/cache/pacman/pkg
echo; df -h /home | tail -1
read -rp "Listo. Enter para cerrar..."
