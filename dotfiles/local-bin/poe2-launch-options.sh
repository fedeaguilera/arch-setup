#!/usr/bin/env bash
# Agrega opciones de lanzamiento a Path of Exile 2 (appid 2694490) en Steam.
# Steam pisa localconfig.vdf al cerrarse, así que espera a que Steam esté cerrado.
set -euo pipefail

APPID=2694490
OPTS='gamemoderun %command%'
CFG=$HOME/.local/share/Steam/userdata/64145109/config/localconfig.vdf

while pgrep -x steam >/dev/null; do sleep 5; done
sleep 3   # margen para que Steam termine de escribir

cp -- "$CFG" "$CFG.bak-$(date +%Y%m%d-%H%M%S)"

python3 -I - "$CFG" "$APPID" "$OPTS" <<'PY'
import re, sys
path, appid, opts = sys.argv[1:]
txt = open(path, encoding="utf-8").read()
# bloque: \t\t\t\t\t"APPID"\n\t\t\t\t\t{\n ... \t\t\t\t\t}
m = re.search(r'(\n\t{5}"%s"\n\t{5}\{\n)(.*?)(\n\t{5}\})' % appid, txt, re.S)
if not m:
    sys.exit("No encontré el bloque del juego en localconfig.vdf")
body = m.group(2)
line = '\t\t\t\t\t\t"LaunchOptions"\t\t"%s"' % opts
if '"LaunchOptions"' in body:
    body = re.sub(r'\t{6}"LaunchOptions"\t\t"[^"\n]*"', lambda _: line, body)
else:
    body = line + "\n" + body
txt = txt[:m.start(2)] + body + txt[m.end(2):]
open(path, "w", encoding="utf-8").write(txt)
print("LaunchOptions de", appid, "=", opts)
PY
