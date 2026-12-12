#!/usr/bin/env bash
# Reemplaza al "systemctl suspend" del listener de 20 min de hypridle.
#
# Problema: Steam NO toma un inhibidor de suspensión mientras descarga, así
# que hypridle suspendía la compu en medio de una descarga.
#
# Solución: si Steam está descargando, esperar y volver a chequear cada minuto;
# suspender recién cuando la descarga terminó (o se pausó). Si el usuario vuelve
# a tocar la compu, hypridle corre "--cancelar" en on-resume y esto se corta.
#
# Uso:
#   suspender-si-libre.sh             # lo llama hypridle (on-timeout)
#   suspender-si-libre.sh --cancelar  # lo llama hypridle (on-resume)
#   suspender-si-libre.sh --estado    # diagnóstico: ¿está descargando Steam?

set -u

STEAM_DIR="${STEAM_DIR:-$HOME/.local/share/Steam}"
VENTANA="${VENTANA:-180}"      # seg: actividad de descarga más reciente que esto = "descargando"
INTERVALO="${INTERVALO:-60}"     # seg entre chequeos mientras se espera
BATERIA_MIN=15    # % : con batería por debajo de esto y desenchufada, suspender igual
PIDFILE="${XDG_RUNTIME_DIR:-/tmp}/suspender-si-libre.pid"

log() { logger -t suspender-si-libre -- "$*"; }

# ¿Steam está descargando/instalando algo ahora mismo?
steam_descargando() {
    pgrep -x steam >/dev/null || return 1

    # 1) Mientras descarga, Steam escribe "Current download rate" en
    #    content_log.txt aproximadamente cada 60 s.
    local clog="$STEAM_DIR/logs/content_log.txt" ultima ts
    if [[ -f $clog ]]; then
        ultima=$(grep -a "Current download rate" "$clog" | tail -n1 | sed -nE 's/^\[([^]]+)\].*/\1/p')
        if [[ -n $ultima ]]; then
            ts=$(date -d "$ultima" +%s 2>/dev/null) || ts=0
            (( $(date +%s) - ts < VENTANA )) && return 0
        fi
    fi

    # 2) Staging/commit/preallocating: se escriben archivos en
    #    steamapps/downloading de alguna biblioteca.
    local vdf="$STEAM_DIR/steamapps/libraryfolders.vdf" lib
    local -a libs=("$STEAM_DIR")
    if [[ -f $vdf ]]; then
        while IFS= read -r lib; do libs+=("$lib"); done \
            < <(sed -nE 's/^[[:space:]]*"path"[[:space:]]*"([^"]+)".*/\1/p' "$vdf")
    fi
    for lib in "${libs[@]}"; do
        local d="$lib/steamapps/downloading"
        [[ -d $d ]] || continue
        if [[ -n $(find "$d" -newermt "-$VENTANA seconds" -print -quit 2>/dev/null) ]]; then
            return 0
        fi
    done
    return 1
}

bateria_critica() {
    local b st cap
    for b in /sys/class/power_supply/BAT*; do
        [[ -r $b/status && -r $b/capacity ]] || continue
        st=$(<"$b/status"); cap=$(<"$b/capacity")
        [[ $st == Discharging ]] && (( cap <= BATERIA_MIN )) && return 0
    done
    return 1
}

case "${1:-}" in
    --cancelar)
        if [[ -f $PIDFILE ]]; then
            pid=$(<"$PIDFILE")
            if [[ -n $pid ]] && kill -0 "$pid" 2>/dev/null; then
                kill "$pid" && log "cancelado: el usuario volvió (pid $pid)"
            fi
            rm -f "$PIDFILE"
        fi
        exit 0
        ;;
    --estado)
        if steam_descargando; then echo "Steam descargando: SÍ (no se suspende)"; else echo "Steam descargando: no"; fi
        if bateria_critica; then echo "Batería crítica: SÍ (se suspende igual)"; fi
        exit 0
        ;;
esac

# Evitar dos instancias esperando a la vez.
if [[ -f $PIDFILE ]] && kill -0 "$(<"$PIDFILE")" 2>/dev/null; then
    exit 0
fi
echo $$ > "$PIDFILE"
trap 'rm -f "$PIDFILE"' EXIT

avisado=0
while steam_descargando && ! bateria_critica; do
    if (( ! avisado )); then
        log "Steam está descargando: postergo la suspensión hasta que termine"
        avisado=1
    fi
    sleep "$INTERVALO" & wait $!
done

(( avisado )) && log "la descarga terminó: suspendiendo"
bateria_critica && log "batería crítica: suspendiendo igual"
rm -f "$PIDFILE"
exec systemctl suspend
