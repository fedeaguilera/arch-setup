# FortiClient ZTNA (VPN del trabajo)

Lo instala `modules/13-forticlient.sh` (versión 7.4, la que pide IT). Este
archivo explica lo que queda a mano y los problemas que ya se resolvieron.

## Después de formatear: qué hay que pedirle a IT

Nada de la configuración de la VPN vive en la computadora: **la manda el EMS**
(el servidor de gestión de FortiClient de la empresa). Así que después de
reinstalar alcanza con:

1. Abrir FortiClient y **registrarlo en el EMS**, con la dirección del EMS y el
   código de invitación que da IT. Anotalos en un lugar privado (no en este
   repo, que es público).
2. Esperar a que baje el perfil de la VPN (aparece solo, tipo "Corporate").
3. Conectar: pide usuario, contraseña y **código OTP** del token.

No conviene respaldar y restaurar `/opt/forticlient`: el registro está atado a
un certificado de cliente y a un ID de equipo que el EMS emite. Un respaldo
restaurado puede quedar como un equipo "duplicado" o con el certificado
inválido. Registrarse de nuevo es más rápido y es lo que IT espera.

## Problemas ya resueltos

- **Queda en "Connecting" y no aparece la ventana de usuario/contraseña.**
  FortiClient (Electron, con keytar) consulta el llavero del sistema antes de
  abrir la ventana. Sin un servicio `org.freedesktop.secrets` la consulta falla
  y la ventana nunca se crea. Solución: `gnome-keyring` (lo instala el módulo).
  La primera vez pide crear una contraseña para el llavero.
- **La ventanita de login aparece detrás de la ventana principal** (Hyprland).
  FortiClient re-enfoca su ventana principal justo después de abrirla. Hay una
  regla en `dotfiles/hypr/hyprland.lua` que la abre flotando, centrada, fijada
  encima y con el foco.
- **"Keystore error: The name is not activatable"** en `forticlient-cli`:
  mismo problema del llavero.
- **"incorrect account credentials"**: mirá en
  `/var/log/forticlient/ipsecvpn.log` (necesita root) qué método EAP pide el
  servidor. FortiClient en Linux solo tiene EAP-MSCHAPv2 y EAP-GTC, no
  EAP-PEAP. Si el servidor pide PEAP, eso lo tiene que cambiar IT.
- **"FortiClient VPN trial has expired"** con el servicio detenido: es un
  mensaje engañoso, aparece cuando `forticlient.service` no está corriendo.
  Arrancalo con `sudo systemctl start forticlient`.

## Actualizaciones

El módulo agrega `IgnorePkg = forticlient` en `/etc/pacman.conf`, porque en
AUR hay otro paquete `forticlient` con la 8.0 y `paru -Syu` lo ofrecería.
Actualizar no borra el registro en el EMS (vive en `/opt/forticlient/data` y
`ems_*.crt`, que no son del paquete), pero el salto 7.4 → 8.0 migra la
configuración interna. Para hacerlo a propósito: sacar `forticlient` de
`IgnorePkg` y correr `paru -S forticlient`.

## Uso diario

- Conectar y desconectar desde la ventana de FortiClient o el ícono de la bandeja.
- Mientras la VPN está conectada, **todas** las consultas DNS (también las
  personales) van al DNS de la empresa. El tráfico de internet sigue saliendo
  por tu conexión (split tunnel).
- Aunque la VPN esté desconectada, el servicio se reporta al EMS cada 30 s
  (estado del equipo, software, vulnerabilidades). Para cortarlo del todo:
  `sudo systemctl stop forticlient`.
- Para entrar en la sesión X11 (XFCE), que solo hace falta para la asistencia
  remota con AnyDesk: elegí "Xfce Session" en SDDM y después volvé a Hyprland
  (SDDM recuerda la última sesión elegida).
