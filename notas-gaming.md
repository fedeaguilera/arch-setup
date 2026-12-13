# Gaming en Arch — Ryzen 7 5800H (iGPU Vega) + RTX 3050 (dGPU)

Setup híbrido sin MUX: la pantalla está cableada solo a la iGPU AMD, así que
todo se compone ahí. Para que un juego use la dedicada (NVIDIA), hay que
forzar **PRIME render offload** — el juego renderiza en la RTX 3050 y el
frame se pasa a la iGPU para mostrarse en pantalla.

Verificado (2026-08-05):
```
$ glxinfo | grep "OpenGL renderer"
OpenGL renderer string: AMD Radeon Graphics (radeonsi, renoir, ACO, DRM 3.64, 6.18.41-1-lts)

$ prime-run glxinfo | grep "OpenGL renderer"
OpenGL renderer string: NVIDIA GeForce RTX 3050 Laptop GPU/PCIe/SSE2
```
`prime-run` (de `nvidia-prime`) simplemente setea estas variables y ejecuta
el comando:
```
__NV_PRIME_RENDER_OFFLOAD=1 __VK_LAYER_NV_optimus=NVIDIA_only __GLX_VENDOR_LIBRARY_NAME=nvidia "$@"
```

## Herramientas instaladas

- **steam**, **lutris**, **heroic** (heroic-games-launcher-bin, AUR) — launchers.
- **gamemode** + **lib32-gamemode** — optimizaciones temporales (CPU governor,
  prioridad de proceso) mientras el juego corre. Config en
  `~/.config/gamemode.ini` (override de usuario, ya ajustado para este hardware).
- **mangohud** + **lib32-mangohud** — overlay de FPS/stats en juego.
- **protonup-qt** (AUR) — instala versiones de Proton-GE / Wine-GE para
  Steam, Lutris y Heroic sin hacerlo a mano.
- **goverlay** — GUI para armar presets de MangoHud sin editar el config a mano.

Nota: tenés que estar en el grupo `gamemode` para que `renice` funcione
(`sudo usermod -aG gamemode $USER`, ya lo hace el script de instalación) —
hace falta cerrar sesión una vez para que tome efecto.

## Opciones de lanzamiento por launcher

### Steam
`Botón derecho al juego → Propiedades → General → Opciones de lanzamiento`:

```
gamemoderun mangohud prime-run %command%
```

- `gamemoderun` — pide las optimizaciones de gamemode (equivalente a
  `LD_PRELOAD=libgamemodeauto.so.0`).
- `mangohud` — activa el overlay (opcional, sacalo si no lo querés siempre).
- `prime-run` — fuerza el render en la RTX 3050.

Si algún juego no arranca con esa combinación, probá versiones más simples
en este orden: `prime-run %command%` solo, después sumá `mangohud`, después
`gamemoderun`.

Proton: usá **ProtonUp-Qt** para instalar GE-Proton (queda disponible en
Steam → Configuración → Compatibilidad → herramienta de compatibilidad de Steam Play).

### Lutris
No hace falta escribir nada a mano para gamemode/mangohud — Lutris los tiene
como toggles nativos:

`Configurar el juego → pestaña "System options"`:
- ✅ **Feral GameMode** (activa gamemode solo)
- ✅ **FPS counter (MangoHud)**
- **Command prefix**: `prime-run`

Si un runner específico no respeta "Command prefix", como alternativa poné
esto en la pestaña **Environment variables**:
```
__NV_PRIME_RENDER_OFFLOAD=1
__VK_LAYER_NV_optimus=NVIDIA_only
__GLX_VENDOR_LIBRARY_NAME=nvidia
```

Proton-GE / Wine-GE para Lutris también se instalan con **ProtonUp-Qt**
(elegí Lutris como destino ahí).

### Heroic Games Launcher
`Configuración del juego (ícono de engranaje) → Advanced/Other Settings`:
- ✅ **Enable GameMode** (toggle nativo, no hace falta `gamemoderun`)
- ✅ **Enable MangoHud** (toggle nativo)
- **Wrapper command**: `prime-run`

Wine-GE/Proton-GE para Heroic también vía **ProtonUp-Qt**.

## Verificar que todo esté andando

```bash
# Confirmar que un proceso arbitrario usa la NVIDIA
prime-run glxinfo | grep "OpenGL renderer"

# Confirmar Vulkan por la NVIDIA (necesita vulkan-tools, ya instalado)
prime-run vulkaninfo --summary | grep -i "deviceName\|driverName"

# Mientras un juego corre con gamemoderun, chequear que gamemode lo detectó:
gamemoded -s
```

`gamemoded -s` con el juego corriendo debería listar el PID del juego como
cliente activo. Si devuelve vacío, revisá que estés en el grupo `gamemode`
(`groups` tiene que incluirlo) y que hayas reiniciado sesión después de
correr el script de instalación.

### Verificar un juego que ya está corriendo

```bash
# ¿Usa la NVIDIA? (tiene que aparecer el .exe del juego)
nvidia-smi --query-compute-apps=pid,name,used_memory --format=csv

# Si arrancó sin gamemode, activarlo sin reiniciar el juego:
gamemoded -r<PID>     # ej: gamemoded -r252105
```

Si `nvidia-smi` dice *"Driver/library version mismatch"*, se actualizó el
driver de NVIDIA y falta reiniciar: hasta entonces los juegos caen a la iGPU.

Juegos con Proton/DXVK (DX11/DX12 → Vulkan) eligen la RTX 3050 solos aunque
no tengan `prime-run`; `prime-run` sigue haciendo falta para OpenGL.

## Path of Exile 2 (Steam, appid 2694490)

- **Pesa mucho:** ~145 GB de descarga y ~154 GB instalado; Steam reserva
  ~130 GB de una. El disco de Linux es una sola partición btrfs de 261 GB,
  así que con PoE2 instalado no entran Elden Ring ni Diablo IV al mismo tiempo.
- Si Steam dice *"Not enough disk space"* habiendo espacio, mirá
  `~/.local/share/Steam/logs/content_log.txt`: si hay *"manifest mismatch"*,
  una descarga a medias quedó inválida tras un update del juego. Borrar
  `~/.local/share/Steam/steamapps/downloading/2694490` (y los
  `state_2694490_*.patch`) y reanudar.
- Opciones de lanzamiento: `gamemoderun %command%`. El script
  `~/.local/bin/poe2-launch-options.sh` las escribe en `localconfig.vdf`
  (espera a que Steam se cierre, porque Steam pisa ese archivo al salir, y
  deja un `.bak` con fecha).
- Liberar espacio: `~/.local/bin/limpiar-cache-pacman.sh` (paccache; la caché
  de pacman llegó a 23 GB → 3 GB).

## Joystick Xbox (Series X|S) por Bluetooth

Driver: **xpadneo-dkms** (AUR, en `packages/aur.txt`). Compila con DKMS para
los dos kernels (necesita `linux-headers` y `linux-lts-headers`).

Emparejar: mantener el botón chico de emparejar (arriba, al lado del USB)
hasta que el logo parpadee rápido, y:

```bash
bluetoothctl scan on      # esperar "Xbox Wireless Controller"
bluetoothctl pair <MAC>; bluetoothctl trust <MAC>; bluetoothctl connect <MAC>
```

**Ojo:** la primera conexión puede quedar con IDs `0005:0000:0000` y tomarlo
`hid-generic` (sin vibración, mapeo raro). Desconectar y reconectar lo arregla:

```bash
bluetoothctl disconnect <MAC>; bluetoothctl connect <MAC>
# chequear que lo maneje xpadneo:
for d in /sys/bus/hid/devices/*; do grep -qi xbox $d/uevent && basename $(readlink -f $d/driver); done
```

Después se reconecta solo con el botón de Xbox. En juegos con soporte nativo
de joystick (PoE2), si los controles se duplican: Steam → Propiedades del
juego → Controlador → "Desactivar Steam Input".
