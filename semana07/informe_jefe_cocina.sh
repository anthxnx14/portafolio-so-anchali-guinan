#!/usr/bin/env bash
# =============================================================================
#  Deber 7 · Informe del jefe de cocina (Linux)
#  Sistemas Operativos · EPN · Semana 7
# -----------------------------------------------------------------------------
#  Autores:   Jonathan Guiñan, Anthony Anchali
#  Fecha:     2026-12-15
#  Uso de IA: Sí, asistencia para estructurar awk/Bash de las secciones 1 a 6.
# -----------------------------------------------------------------------------
#  Qué debe hacer: revisar cómo reparte el jefe de cocina (planificador) los
#  cocineros (cores) entre las líneas de pasos (hilos) del equipo y dar un veredicto.
#    1 · Cores y SMT             cores físicos, CPU lógicas y si hay SMT
#    2 · Carga                   carga promedio frente a CPU lógicas
#    3 · Procesos con más hilos  los 5 procesos con más hilos y el total de hilos
#    4 · Cambios involuntarios   los 5 con más cambios de contexto involuntarios
#    5 · Prioridades             procesos con nice distinto de 0 o en tiempo real
#    6 · Veredicto               ALERTA/OK por sección; código 0 (todo OK) o 1
#  Uso:       chmod +x informe_jefe_cocina.sh
#             ./informe_jefe_cocina.sh                              (equipo real)
#             ./informe_jefe_cocina.sh -m muestras_jefe_linux.txt; echo $?
#             ./informe_jefe_cocina.sh -m muestras_jefe_linux.txt -u 1.5; echo $?
#             No necesita sudo.
#  Regla:     ALERTA en 2 si la carga de 1 minuto supera CPU_lógicas × UMBRAL
#             (UMBRAL 1.0 por defecto). Las demás secciones son informativas (OK).
#  Entrega:   semana07/informe_jefe_cocina.sh en el repositorio de la pareja.
# =============================================================================
set -u
export LC_ALL=C

UMBRAL=1.0               # carga por CPU lógica a partir de la cual hay ALERTA
MUESTRA=""
declare -A ESTADO

while getopts "u:m:h" op; do
    case "$op" in
        u) UMBRAL="$OPTARG" ;;
        m) MUESTRA="$OPTARG" ;;
        *) echo "Uso: $0 [-u UMBRAL_POR_CPU] [-m ARCHIVO_MUESTRA]"; exit 2 ;;
    esac
done
if [ -n "$MUESTRA" ] && [ ! -r "$MUESTRA" ]; then
    echo "No puedo leer la muestra: $MUESTRA"; exit 2
fi

EQUIPO="$(hostname -s 2>/dev/null || echo equipo)"
SALIDA="jefe_cocina_${EQUIPO}_$(date +%Y%m%d_%H%M).txt"
titulo() { printf '\n=== %s ===\n' "$1"; }
marca()  { ESTADO[$1]="$2"; printf '→ Sección %s: %s\n' "$1" "$2"; }

# --- Datos -------------------------------------------------------------------
seccion_muestra() { awk -v s="### $1" '$0==s{f=1;next} /^### /{f=0} f && NF' "$MUESTRA"; }
dato_lscpu()   { if [ -n "$MUESTRA" ]; then seccion_muestra lscpu;   else lscpu; fi; }
dato_loadavg() { if [ -n "$MUESTRA" ]; then seccion_muestra loadavg; else cat /proc/loadavg; fi; }
# ps: PID NLWP NI CLS NOMBRE   (NLWP = número de hilos; CLS = clase: TS normal, FF/RR tiempo real)
dato_ps()      { if [ -n "$MUESTRA" ]; then seccion_muestra ps;      else ps -eo pid=,nlwp=,ni=,cls=,comm=; fi; }
# ctxt: PID NOMBRE VOLUNTARIOS INVOLUNTARIOS   (de /proc/<PID>/status)
dato_ctxt() {
    if [ -n "$MUESTRA" ]; then seccion_muestra ctxt; return; fi
    for f in /proc/[0-9]*/status; do
        awk '/^Name:/{n=$2} /^Pid:/{p=$2} /^voluntary_ctxt_switches:/{v=$2}
             /^nonvoluntary_ctxt_switches:/{i=$2} END{if(p!="") print p, n, v, i}' "$f" 2>/dev/null
    done
}

LOGICAS=1   # CPU lógicas: lo llena la sección 1 y lo usa la sección 2

# --- 1 · Cores y SMT ---------------------------------------------------------
seccion1() {
    titulo "1 · Cores y SMT (CPU lógicas)"
    local cpu_logicas threads_core cores_socket sockets cores_fisicos smt_estado
    cpu_logicas=$(dato_lscpu | awk -F: '/^CPU\(s\):/{gsub(/ /,"",$2); print $2}')
    threads_core=$(dato_lscpu | awk -F: '/^Thread\(s\) per core:/{gsub(/ /,"",$2); print $2}')
    cores_socket=$(dato_lscpu | awk -F: '/^Core\(s\) per socket:/{gsub(/ /,"",$2); print $2}')
    sockets=$(dato_lscpu | awk -F: '/^Socket\(s\):/{gsub(/ /,"",$2); print $2}')

    LOGICAS="${cpu_logicas:-1}"
    cores_fisicos=$(( ${cores_socket:-1} * ${sockets:-1} ))

    if [ "${threads_core:-1}" -gt 1 ]; then
        smt_estado="sí (${threads_core} hilos de hardware por core)"
    else
        smt_estado="no (${threads_core:-1} hilo de hardware por core)"
    fi

    printf 'CPU lógicas:   %s\n' "$LOGICAS"
    printf 'Cores físicos:  %s (%s por socket x %s socket(s))\n' "$cores_fisicos" "${cores_socket:-1}" "${sockets:-1}"
    printf 'SMT:           %s\n' "$smt_estado"
    marca 1 OK
}

# --- 2 · Carga frente a cocineros --------------------------------------------
seccion2() {
    titulo "2 · Carga frente a CPU lógicas (umbral: $UMBRAL por CPU)"
    local l1 l5 l15 tareas carga_por_cpu limite
    read -r l1 l5 l15 tareas _ < <(dato_loadavg)

    carga_por_cpu=$(awk -v l="$l1" -v c="$LOGICAS" 'BEGIN{printf "%.2f", l / c}')
    limite=$(awk -v c="$LOGICAS" -v u="$UMBRAL" 'BEGIN{printf "%.2f", c * u}')

    printf 'Carga promedio: 1 min = %s · 5 min = %s · 15 min = %s\n' "$l1" "$l5" "$l15"
    printf 'Tareas (ejecución/total): %s\n' "$tareas"
    printf 'Carga 1 min por CPU lógica: %s (límite umbral: %s en %s CPU)\n' "$carga_por_cpu" "$limite" "$LOGICAS"

    if awk -v l="$l1" -v c="$LOGICAS" -v u="$UMBRAL" 'BEGIN{exit !(l > c*u)}'; then
        marca 2 ALERTA
    else
        marca 2 OK
    fi
}

# --- 3 · Más líneas de pasos -------------------------------------------------
seccion3() {
    titulo "3 · Los 5 procesos con más hilos"
    dato_ps | sort -k2,2 -rn | head -n 5 | awk '{printf "  PID %-6s · %-4s hilos · %s\n", $1, $2, $5}'
    dato_ps | awk '{p++; h+=$2} END{printf "Total: %d procesos y %d hilos\n", p, h}'
    marca 3 OK
}

# --- 4 · A quiénes les quitan el cocinero ------------------------------------
seccion4() {
    titulo "4 · Los 5 con más cambios de contexto involuntarios"
    dato_ctxt | sort -k4,4 -rn | head -n 5 | awk '{
        tipo = ($4 > $3) ? "cálculo" : "E/S o espera"
        printf "  PID %-6s · %-16s · inv: %-8s · vol: %-8s (%s)\n", $1, $2, $4, $3, tipo
    }'
    marca 4 OK
}

# --- 5 · Prioridades ---------------------------------------------------------
seccion5() {
    titulo "5 · Procesos con prioridad distinta de la normal"
    local urgentes sin_apuro tiempo_real
    urgentes=$(dato_ps | awk '$3 != "-" && ($3 + 0) < 0 {c++} END{print c+0}')
    sin_apuro=$(dato_ps | awk '$3 != "-" && ($3 + 0) > 0 {c++} END{print c+0}')
    tiempo_real=$(dato_ps | awk '$4 == "FF" || $4 == "RR" {c++} END{print c+0}')

    printf 'Nice < 0 (más urgentes):  %d\n' "$urgentes"
    printf 'Nice > 0 (sin apuro):     %d\n' "$sin_apuro"
    printf 'Tiempo real (FF / RR):    %d\n' "$tiempo_real"

    if [ $((urgentes + sin_apuro + tiempo_real)) -gt 0 ]; then
        echo "Detalle (PID · NI · CLS · NOMBRE):"
        dato_ps | awk '$3 != "0" || $4 == "FF" || $4 == "RR" {
            printf "  PID %-6s · NI %-4s · CLS %-4s · %s\n", $1, $3, $4, $5
        }'
    fi
    marca 5 OK
}

# --- 6 · Veredicto -----------------------------------------------------------
seccion6() {
    titulo "6 · Veredicto"
    local alertas=0 n est
    for n in 1 2 3 4 5; do
        est="${ESTADO[$n]:-SIN_DATO}"
        printf '  Sección %s: %s\n' "$n" "$est"
        if [ "$est" = "ALERTA" ]; then
            alertas=$((alertas + 1))
        fi
    done

    if [ "$alertas" -gt 0 ]; then
        printf 'Resultado global: ALERTA (%d sección(es) superaron el umbral)\n' "$alertas"
        return 1
    else
        printf 'Resultado global: OK (planificador sin saturación)\n'
        return 0
    fi
}

principal() {
    echo "Informe del jefe de cocina · $EQUIPO · $(date '+%Y-%m-%d %H:%M')${MUESTRA:+ · muestra: $MUESTRA}"
    seccion1; seccion2; seccion3; seccion4; seccion5; seccion6
}

exec > >(tee "$SALIDA")
principal
codigo=$?
echo
echo "Informe guardado en: $SALIDA"
exit "$codigo"
