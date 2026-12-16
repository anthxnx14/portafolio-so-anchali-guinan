# =============================================================================
# Deber 7 - Informe del jefe de cocina (Windows)
# Sistemas Operativos - EPN - Semana 7
# -----------------------------------------------------------------------------
# Autores: Anthony Anchali y Jonathan Guinan
# Fecha: 2026-12-15
# Uso de IA: Se utilizo IA generativa como apoyo para completar,
# revisar y documentar el script. Las pruebas se ejecutaron en Windows.
# -----------------------------------------------------------------------------
# Secciones:
# 1. Cores y SMT
# 2. Carga del sistema
# 3. Procesos con mas hilos
# 4. Cambios de contexto
# 5. Prioridades
# 6. Veredicto
#
# Uso:
# .\informe_jefe_cocina.ps1
# .\informe_jefe_cocina.ps1 -Muestra .\muestras_jefe_windows.json
# .\informe_jefe_cocina.ps1 -Muestra .\muestras_jefe_windows.json -Umbral 3
#
# No necesita permisos de administrador.
# =============================================================================

param(
    [double]$Umbral = 2,
    [string]$Muestra = ""
)

$estado = [ordered]@{}
$equipo = $env:COMPUTERNAME

if (-not $equipo) {
    $equipo = "equipo"
}

$salida = "jefe_cocina_{0}_{1}.txt" -f $equipo, (Get-Date -Format "yyyyMMdd_HHmmss")

function Titulo([string]$t) {
    ""
    "=== $t ==="
}

function Marca([int]$n, [string]$v) {
    $script:estado["$n"] = $v
    "Seccion ${n}: $v"
}

# -----------------------------------------------------------------------------
# DATOS DEL EQUIPO O DE LA MUESTRA
# -----------------------------------------------------------------------------

function Datos {

    if ($Muestra) {
        return (Get-Content $Muestra -Raw -Encoding UTF8 | ConvertFrom-Json)
    }

    # Informacion del procesador
    $cpu = @(Get-CimInstance Win32_Processor)

    # Informacion general del sistema
    $sis = Get-CimInstance Win32_PerfFormattedData_PerfOS_System

    # Uso total del procesador
    $tot = Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'"

    # Procesos y numero de hilos
    $procs = foreach ($p in Get-Process) {

        try {
            [pscustomobject]@{
                Id = $p.Id
                Name = $p.ProcessName
                Threads = $p.Threads.Count
                BasePriority = $p.BasePriority
            }
        }
        catch {
            continue
        }
    }

    # Relacion entre identificadores y nombres de procesos
    $nombres = @{}

    foreach ($p in $procs) {
        $nombres[[int]$p.Id] = $p.Name
    }

    # Cambios de contexto por segundo de los hilos
    $cambios = Get-CimInstance Win32_PerfFormattedData_PerfProc_Thread -ErrorAction SilentlyContinue |
        Where-Object {
            $_.IDProcess -gt 0
        } |
        Group-Object IDProcess |
        ForEach-Object {

            [pscustomobject]@{
                Id = [int]$_.Name
                Name = $nombres[[int]$_.Name]
                CambiosPorSeg = ($_.Group |
                    Measure-Object ContextSwitchesPersec -Sum).Sum
            }
        }

    # Unificar los datos obtenidos
    [pscustomobject]@{

        Procesador = [pscustomobject]@{
            Cores = ($cpu | Measure-Object NumberOfCores -Sum).Sum
            Logicos = ($cpu | Measure-Object NumberOfLogicalProcessors -Sum).Sum
        }

        Sistema = [pscustomobject]@{
            ColaListos = $sis.ProcessorQueueLength
            CambiosPorSeg = $sis.ContextSwitchesPersec
            CpuPct = $tot.PercentProcessorTime
        }

        Procesos = @($procs)
        Cambios = @($cambios)
    }
}

$d = Datos

# -----------------------------------------------------------------------------
# SECCION 1 - CORES Y SMT
# -----------------------------------------------------------------------------

function Seccion1 {

    Titulo "1 - Cores y SMT (procesadores logicos)"

    $cores = [int]$d.Procesador.Cores
    $logicos = [int]$d.Procesador.Logicos

    $smt = $logicos -gt $cores

    "CPU logicas: $logicos"
    "Cores fisicos: $cores"

    if ($smt) {
        "SMT: Si"
    }
    else {
        "SMT: No"
    }

    if ($cores -gt 0) {
        $relacion = $logicos / $cores
        "Hilos de hardware por core: {0:N2}" -f $relacion
    }

    Marca 1 "OK"
}

# -----------------------------------------------------------------------------
# SECCION 2 - CARGA DEL SISTEMA
# -----------------------------------------------------------------------------

function Seccion2 {

    Titulo "2 - Cola de listos frente a procesadores logicos"

    $cola = [double]$d.Sistema.ColaListos
    $logicos = [int]$d.Procesador.Logicos
    $limite = $logicos * $Umbral

    "Cola de listos: $cola"
    "Cambios de contexto por segundo: $($d.Sistema.CambiosPorSeg)"
    "Uso de CPU: $($d.Sistema.CpuPct)%"

    if ($logicos -gt 0) {
        "Cola por procesador: {0:N2}" -f ($cola / $logicos)
    }

    "Umbral: $Umbral"
    "Limite permitido: $limite"

    if ($cola -gt $limite) {
        Marca 2 "ALERTA"
    }
    else {
        Marca 2 "OK"
    }
}

# -----------------------------------------------------------------------------
# SECCION 3 - PROCESOS CON MAS HILOS
# -----------------------------------------------------------------------------

function Seccion3 {

    Titulo "3 - Los 5 procesos con mas hilos"

    $top = $d.Procesos |
        Sort-Object Threads -Descending |
        Select-Object -First 5 Id, Name, Threads

    $top | Format-Table -AutoSize |
        Out-String -Width 120

    $totalProcesos = @($d.Procesos).Count

    $totalHilos = ($d.Procesos |
        Measure-Object Threads -Sum).Sum

    "Total de procesos: $totalProcesos"
    "Total de hilos: $totalHilos"

    Marca 3 "OK"
}

# -----------------------------------------------------------------------------
# SECCION 4 - CAMBIOS DE CONTEXTO
# -----------------------------------------------------------------------------

function Seccion4 {

    Titulo "4 - Procesos con mas cambios de contexto por segundo"

    $top = $d.Cambios |
        Sort-Object CambiosPorSeg -Descending |
        Select-Object -First 5 Id, Name, CambiosPorSeg

    $top | Format-Table -AutoSize |
        Out-String -Width 120

    Marca 4 "OK"
}

# -----------------------------------------------------------------------------
# SECCION 5 - PRIORIDADES
# -----------------------------------------------------------------------------

function Seccion5 {

    Titulo "5 - Procesos con prioridad distinta de Normal (8)"

    $otros = @(
        $d.Procesos | Where-Object {
            $_.BasePriority -ne 8 -and $_.Id -ne 0
        }
    )

    $urgentes = @(
        $otros | Where-Object {
            $_.BasePriority -gt 8
        }
    ).Count

    $sinApuro = @(
        $otros | Where-Object {
            $_.BasePriority -lt 8
        }
    ).Count

    "Procesos con prioridad mayor que 8: $urgentes"
    "Procesos con prioridad menor que 8: $sinApuro"

    $otros |
        Select-Object Id, Name, BasePriority |
        Format-Table -AutoSize |
        Out-String -Width 120

    Marca 5 "OK"
}

# -----------------------------------------------------------------------------
# SECCION 6 - VEREDICTO
# -----------------------------------------------------------------------------

function Seccion6 {

    Titulo "6 - Veredicto"

    foreach ($n in 1..5) {

        "Seccion ${n}: $($script:estado["$n"])"
    }

    $alertas = @(
        $script:estado.Values |
            Where-Object {
                $_ -eq "ALERTA"
            }
    ).Count

    if ($alertas -gt 0) {

        $script:codigo = 1
        "Resultado global: ALERTA"
    }
    else {

        $script:codigo = 0
        "Resultado global: OK"
    }

    "Codigo de salida: $script:codigo"
}

# -----------------------------------------------------------------------------
# EJECUCION DEL INFORME
# -----------------------------------------------------------------------------

$script:codigo = 0

& {

    "Informe del jefe de cocina - $equipo - $(Get-Date -Format 'yyyy-MM-dd HH:mm')"

    if ($Muestra) {
        "Muestra utilizada: $Muestra"
    }

    Seccion1
    Seccion2
    Seccion3
    Seccion4
    Seccion5
    Seccion6

} | Tee-Object -FilePath $salida

""
"Informe guardado en: $salida"

exit $script:codigo

# -----------------------------------------------------------------------------
# FIN DEL SCRIPT
# -----------------------------------------------------------------------------
