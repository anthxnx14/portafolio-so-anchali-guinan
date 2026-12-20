#!/usr/bin/env bash
# =============================================================================
#  lanzador_tareas.sh · Deber 8 · Sistemas Operativos · EPN
# -----------------------------------------------------------------------------
#  Lanza cada orden de una lista como un proceso hijo, las deja correr a la vez,
#  espera a cada una, anota su código de salida y su duración, e imprime un
#  veredicto.  Código de salida: 0 si todas terminaron con 0; 1 si alguna falló;
#  2 si hay un error de uso.
#  Uso:  ./lanzador_tareas.sh tareas_linux.txt
#  Autores:     Anthony Anchali · Jonathan Guiñan
#  Fecha:       2026-12-19
#  Uso de IA:   Se utilizó IA generativa únicamente como apoyo para la elaboración y revisión del código Bash
# =============================================================================

ARCHIVO="${1:-}"

# ---------------------------------------------------------------- 1 · leer la lista
echo "== 1 · Lista de tareas =="
if [ -z "$ARCHIVO" ] || [ ! -r "$ARCHIVO" ]; then
    echo "Uso: $0 <archivo de tareas>" >&2
    exit 2
fi
TAREAS=()
while IFS= read -r linea || [ -n "$linea" ]; do
    linea="${linea%$'\r'}"
    case "$linea" in
        ''|\#*) continue ;;
    esac
    [[ "$linea" =~ ^[[:space:]]*$ ]] && continue
    TAREAS+=("$linea")
done < "$ARCHIVO"

echo "Tareas leídas: ${#TAREAS[@]}"
[ "${#TAREAS[@]}" -eq 0 ] && { echo "La lista está vacía."; exit 2; }

# ------------------------------------------------- 2 · lanzar cada tarea (fork + exec)
echo
echo "== 2 · Lanzamiento (el shell hace fork + exec por cada una) =="
PIDS=()
INICIO=()
declare -A INDICE
for i in "${!TAREAS[@]}"; do
    INICIO[$i]=$(date +%s.%N)
    bash -c "${TAREAS[$i]}" &
    PIDS[$i]=$!
    INDICE["${PIDS[$i]}"]=$i
    printf "[%d] PID %d PPID %d %s\n" $((i + 1)) "${PIDS[$i]}" "$$" "${TAREAS[$i]}"
done

# ------------------------- 3 · esperar a cada una en el orden en que terminan (wait = retirar la ficha)
echo
echo "== 3 · Espera y códigos de salida =="
CODIGOS=()
DURACION=()
TOTAL="${#TAREAS[@]}"
for ((k = 0; k < TOTAL; k++)); do
    TERMINO=""
    wait -n -p TERMINO
    CODIGO=$?
    FIN=$(date +%s.%N)
    if [ -z "$TERMINO" ] || [ -z "${INDICE[$TERMINO]+x}" ]; then
        echo "Aviso: wait -n no devolvió un PID válido (código $CODIGO)." >&2
        continue
    fi
    i="${INDICE[$TERMINO]}"
    CODIGOS[$i]=$CODIGO
    DURACION[$i]=$(LC_ALL=C awk -v ini="${INICIO[$i]}" -v fin="$FIN" 'BEGIN { printf "%.1f", fin - ini }')
    printf "[%d] PID %d terminó con código %d (%s s)\n" $((i + 1)) "$TERMINO" "$CODIGO" "${DURACION[$i]}"
done

# ------------------------------------------------------------- 4 · tabla y veredicto
echo
echo "== 4 · Resumen =="
printf "%-3s %-8s %-8s %-11s %s\n" "N" "PID" "CÓDIGO" "DURACIÓN" "TAREA"
printf "%-3s %-8s %-7s %-10s %s\n" "---" "--------" "-------" "----------" "------------------------------"
FALLOS=0
for i in "${!TAREAS[@]}"; do
    if [ "${CODIGOS[$i]:-1}" -ne 0 ]; then
        FALLOS=$((FALLOS + 1))
    fi
    printf "%-3d %-8d %-7d %-10s %s\n" \
        $((i + 1)) "${PIDS[$i]}" "${CODIGOS[$i]:-1}" "${DURACION[$i]:-0.0} s" "${TAREAS[$i]}"
done

echo
if [ "$FALLOS" -eq 0 ]; then
    echo "VEREDICTO: OK ($TOTAL/$TOTAL tareas terminaron con código 0)"
    exit 0
else
    echo "VEREDICTO: FALLA ($FALLOS/$TOTAL tareas terminaron con código distinto de 0)"
    exit 1
fi
