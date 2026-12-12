#!/usr/bin/env bash
# =============================================================================
#  Deber 6 · Radiografía de procesos (Linux)              ESQUELETO PARA COMPLETAR
#  Sistemas Operativos · EPN · Semana 6
# -----------------------------------------------------------------------------
#  Autores:   <Integrante 1>, <Integrante 2>
#  Fecha:     <AAAA-MM-DD>
#  Uso de IA: <Declara aquí si usaste IA generativa y para qué, o escribe «No».>
# -----------------------------------------------------------------------------
#  Qué debe hacer: revisar el tablero de platos (procesos) y dar un veredicto.
#    1 · Tablero por estado   cuántos platos hay en cada estado (R, S, D, T, Z, I)
#    2 · Platos por dueño     cuántos procesos tiene cada usuario
#    3 · Los que más consumen los 5 con más %CPU y los 5 con más %MEM
#    4 · Zombis y su padre    fichas por retirar (Z) y quién debería retirarlas (wait)
#    5 · Platos de la casa    servicios en marcha y servicios fallidos
#    6 · Agenda               temporizadores de systemd y crontab del usuario
#    7 · Veredicto            ALERTA/OK por sección; código 0 (todo OK) o 1
#    Secciones 1 y 5    → en el Taller 2 (parte D).
#    Secciones 2, 3, 4, 6 y 7 → en casa.
#  Uso:       chmod +x radiografia_procesos.sh
#             ./radiografia_procesos.sh                    (tablero real)
#             ./radiografia_procesos.sh -m muestras_ps_linux.txt -u 1; echo $?
#             No necesita sudo.
#  Reglas:    ALERTA en 4 si hay UMBRAL zombis o más; ALERTA en 5 si hay algún
#             servicio fallido. Las demás secciones son informativas (OK).
#  Entrega:   semana06/radiografia_procesos.sh en el repositorio de la pareja.
#
#  Cómo completar: reemplaza cada «echo "PENDIENTE ..."» por los comandos que
#  piden las pistas y marca la sección con «marca N OK» o «marca N ALERTA».
# =============================================================================

set -u
export LC_ALL=C

UMBRAL=1                 # zombis a partir de los cuales hay ALERTA
MUESTRA=""               # si se indica (-m), las secciones 1–4 leen este archivo
declare -A ESTADO        # ESTADO[n]=OK|ALERTA  (lo llena «marca»)

while getopts "u:m:h" op; do
    case "$op" in
        u) UMBRAL="$OPTARG" ;;
        m) MUESTRA="$OPTARG" ;;
        *) echo "Uso: $0 [-u UMBRAL_ZOMBIS] [-m ARCHIVO_MUESTRA]"; exit 2 ;;
    esac
done

if [ -n "$MUESTRA" ] && [ ! -r "$MUESTRA" ]; then
    echo "No puedo leer la muestra: $MUESTRA"; exit 2
fi

EQUIPO="$(hostname -s 2>/dev/null || echo equipo)"
SALIDA="radiografia_${EQUIPO}_$(date +%Y%m%d_%H%M).txt"
titulo() { printf '\n=== %s ===\n' "$1"; }
marca()  { ESTADO[$1]="$2"; printf '→ Sección %s: %s\n' "$1" "$2"; }

# El tablero: una línea por plato con  PID PPID USUARIO ESTADO %CPU %MEM NOMBRE
#   columna:                           $1  $2   $3      $4     $5   $6   $7
# Se toma UNA sola foto al empezar (así todas las secciones cuentan lo mismo).
# Con -m se lee la muestra. YA ESTÁ HECHO: úsalo con  tablero | ...
if [ -n "$MUESTRA" ]; then
    FOTO="$(grep -v -e '^ *PID' -e '^#' -e '^ *$' "$MUESTRA")"
else
    FOTO="$(ps -eo pid=,ppid=,user=,stat=,pcpu=,pmem=,comm= | awk '$7 != "ps"')"
fi
tablero() { printf '%s\n' "$FOTO"; }

# --- 1 · Tablero por estado ---------------------------- (Taller 2) ---------
seccion1() {
    titulo "1 · Tablero por estado"
    # Pista: tablero | wc -l                              → cuántos platos hay
    # Pista: la PRIMERA letra de STAT es el estado:  awk '{print substr($4,1,1)}'
    #        (las otras letras son detalles: s líder, l con hilos, + en primer plano)
    # Pista: ... | sort | uniq -c | sort -rn             → cuántos hay de cada letra
    # Extra: traduce cada letra (R ejecución/listo, S bloqueado, T apartado, Z zombi = ficha por retirar...)
    #        con un case dentro de un  while read -r n e; do ... done
    # Regla: informativa → marca 1 OK
    # TODO
        total=$(tablero | wc -l)
    echo "Total de platos: $total"
    echo "Cantidad por estado:"

    tablero | awk '{print substr($4,1,1)}' | sort | uniq -c | sort -rn |
        while read -r n e; do
        case "$e" in
            R) descripcion="En ejecución o listos" ;;
            S) descripcion="Bloqueados" ;;
            D) descripcion="Espera no interrumpible" ;;
            T) descripcion="Detenidos" ;;
            Z) descripcion="Zombis" ;;
            I) descripcion="Inactivos del kernel" ;;
            *) descripcion="Otro estado" ;;
        esac

        printf "  %s: %s (%s)\n" "$e" "$n" "$descripcion"
    done < <(tablero | awk '{print substr($4,1,1)}' | sort | uniq -c | sort -rn)

    marca 1 OK
}

# --- 2 · Platos por dueño ------------------------------ (en casa) ----------
seccion2() {
    titulo "2 · Platos por dueño"
    # Pista: tablero | awk '{print $3}' | sort | uniq -c | sort -rn | head -n 10
    # Regla: informativa → marca 2 OK
    # TODO
    echo "Procesos por usuario:"
    tablero | awk '{print $3}' | sort | uniq -c | sort -rn | head -n 10
    marca 2 OK
}

# --- 3 · Los que más consumen -------------------------- (en casa) ----------
seccion3() {
    titulo "3 · Los que más consumen"
    # Pista: tablero | sort -k5,5 -rn | head -n 5     → los 5 con más %CPU
    # Pista: tablero | sort -k6,6 -rn | head -n 5     → los 5 con más %MEM
    # Muestra PID, dueño, porcentaje y nombre (awk '{printf ...}').
    # Regla: informativa → marca 3 OK
    # TODO
    echo "Cinco procesos con mayor uso de CPU:"
    tablero | sort -k5,5nr | head -n 5 |
    awk '{printf "PID: %-7s Usuario: %-10s CPU: %s%% Nombre: %s\n", $1,$3,$5,$7}'

    echo "Cinco procesos con mayor uso de memoria:"
    tablero | sort -k6,6nr | head -n 5 |
    awk '{printf "PID: %-7s Usuario: %-10s MEM: %s%% Nombre: %s\n", $1,$3,$6,$7}'

    marca 3 OK
}

# --- 4 · Zombis y su padre ----------------------------- (en casa) ----------
seccion4() {
    titulo "4 · Zombis y su padre (umbral: $UMBRAL)"
    # Pista: tablero | awk 'substr($4,1,1)=="Z"'      → las fichas por retirar (zombis)
    # Pista: el padre es la columna 2; su nombre lo buscas en el mismo tablero:
    #        tablero | awk -v p="$ppid" '$1==p {print $7}'
    # Regla: ALERTA si hay UMBRAL zombis o más. Explica en una línea cómo
    #        se hacen desaparecer (Taller 1, reto).
    # TODO
    zombis=$(tablero | awk 'substr($4,1,1)=="Z"')
    cantidad=$(printf '%s\n' "$zombis" | awk 'NF {n++} END {print n+0}')

    echo "Cantidad de zombis: $cantidad"

    if [ -n "$zombis" ]; then
        while read -r pid ppid usuario estado cpu mem nombre; do
            padre=$(tablero | awk -v p="$ppid" '$1==p {print $7; exit}')
            [ -n "$padre" ] || padre="No encontrado"

            echo "PID: $pid | PPID: $ppid | Padre: $padre"
        done <<< "$zombis"
    fi

    echo "El padre debe recoger el proceso mediante wait(); si termina, systemd puede adoptarlo y recogerlo."

    if (( cantidad >= UMBRAL )); then
        marca 4 ALERTA
    else
        marca 4 OK
    fi
}

# --- 5 · Platos de la casa ----------------------------- (Taller 2) ---------
seccion5() {
    titulo "5 · Platos de la casa (servicios)"
    # Pista: systemctl list-units --type=service --state=running --no-legend --plain | wc -l
    # Pista: systemctl list-units --type=service --state=failed  --no-legend --plain | awk '{print $1}'
    # Regla: ALERTA si hay algún servicio fallido; si no, OK.
    # TODO
        activos=$(systemctl list-units --type=service --state=running --no-legend --plain | wc -l)

    fallidos=$(systemctl list-units --type=service --state=failed --no-legend --plain | awk '{print $1}')

    echo "Servicios en marcha: $activos"

    if [ -n "$fallidos" ]; then
        echo "Servicios fallidos:"
        echo "$fallidos"
        marca 5 ALERTA
    else
        echo "Servicios fallidos: 0"
        marca 5 OK
    fi
}

# --- 6 · Agenda (temporizadores) ----------------------- (en casa) ----------
seccion6() {
    titulo "6 · Agenda del gerente (temporizadores)"
    # Pista: systemctl list-timers --no-pager --no-legend | head -n 10
    #        (muestra el nombre de cada .timer y cuándo toca la próxima vez)
    # Pista: crontab -l 2>/dev/null   → la agenda clásica de tu usuario (puede estar vacía)
    # Regla: informativa → marca 6 OK
    # TODO
    echo "Temporizadores de systemd:"
    systemctl list-timers --no-pager --no-legend | head -n 10

    echo
    echo "Tareas programadas con cron:"

    agenda=$(crontab -l 2>/dev/null || true)

    if [ -n "$agenda" ]; then
        echo "$agenda"
    else
        echo "No hay tareas cron configuradas para este usuario."
    fi

    marca 6 OK
}

# --- 7 · Veredicto ------------------------------------- (en casa) ----------
seccion7() {
    titulo "7 · Veredicto"
    # Pista: recorre  for n in 1 2 3 4 5 6  y muestra ${ESTADO[$n]}.
    #        Cuenta las ALERTA y termina con «return 0» si no hay ninguna o «return 1» si hay alguna.
    # TODO
    alertas=0

    echo "Estado de las secciones:"

    for n in 1 2 3 4 5 6; do
        estado="${ESTADO[$n]:-SIN REGISTRO}"
        echo "Sección $n: $estado"

        if [[ "$estado" != "OK" ]]; then
            alertas=$((alertas + 1))
        fi
    done

    if (( alertas == 0 )); then
        echo "VEREDICTO GENERAL: OK"
        return 0
    else
        echo "VEREDICTO GENERAL: ALERTA ($alertas secciones)"
        return 1
    fi
    return 0
}

principal() {
    echo "Radiografía de procesos · $EQUIPO · $(date '+%Y-%m-%d %H:%M')${MUESTRA:+ · muestra: $MUESTRA}"
    seccion1; seccion2; seccion3; seccion4; seccion5; seccion6; seccion7
}

# Las secciones se ejecutan en este mismo shell (para compartir ESTADO) y la
# salida se guarda también en un archivo.
exec > >(tee "$SALIDA")
principal
codigo=$?
echo
echo "Informe guardado en: $SALIDA"
exit "$codigo"

# -----------------------------------------------------------------------------
#  Subir al portafolio (GitHub), desde la carpeta del repositorio de la pareja:
#    git pull
#    git add semana06/radiografia_procesos.sh semana06/radiografia_*.txt
#    git commit -m "Semana 6: radiografía de procesos (Linux), secciones 1 y 5"
#    git push
#  Haz un commit al terminar el taller y otro al terminar en casa.
#  Cada integrante hace al menos un commit con su parte (criterio B4 de la rúbrica).
# -----------------------------------------------------------------------------
