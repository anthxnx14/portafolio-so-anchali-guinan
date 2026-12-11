# =============================================================================
#  Deber 6 · Radiografía de procesos (Windows)
#  Sistemas Operativos · EPN · Semana 6
# -----------------------------------------------------------------------------
#  Autores:   Jonathan Guiñan, Anthony Anchali
#  Fecha:     2026-12-10
#  Uso de IA: Sí, se utilizó Gemini para apoyo en la sintaxis de PowerShell,
#             filtrado de objetos CIM/procesos y estructuración del reporte.
# -----------------------------------------------------------------------------
#  Qué debe hacer: revisar el tablero de procesos del equipo y dar un veredicto.
#    1 · Tablero              procesos, hilos y procesos que no responden
#    2 · Procesos por dueño   cuántos procesos tiene cada usuario
#    3 · Los que más consumen los 5 con más CPU (s) y los 5 con más memoria (MB)
#    4 · Zombis y huérfanos   Windows no tiene zombis: se listan los huérfanos
#                             (su padre ya no existe) y los que no responden
#    5 · Servicios            en marcha y fallidos (automáticos, detenidos,
#                             con código de salida distinto de 0)
#    6 · Agenda               tareas programadas y su próxima ejecución
#    7 · Veredicto            ALERTA/OK por sección; código 0 (todo OK) o 1
#    Secciones 1 y 5          → en el Taller 2 (parte D).
#    Secciones 2, 3, 4, 6 y 7 → en casa.
#  Uso:       .\radiografia_procesos.ps1
#             .\radiografia_procesos.ps1 -Muestra .\muestras_procesos_windows.csv; $LASTEXITCODE
#             Sin administrador no se ve el dueño de los procesos de otros
#             usuarios: aparecen como «(sin permiso)». Con -Muestra se usan
#             los datos de una laptop tomados como administrador.
#  Reglas:    ALERTA en 4 si hay Umbral procesos o más que no responden;
#             ALERTA en 5 si hay algún servicio fallido. Las demás, informativas.
#             Si Windows bloquea el script, una sola vez:
#             Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
#  Entrega:   semana06/radiografia_procesos.ps1 en el repositorio de la pareja.
# =============================================================================
param(
    [int]$Umbral = 1,
    [string]$Muestra = ""
)

$estado = [ordered]@{}
$equipo = $env:COMPUTERNAME
$salida = "radiografia_{0}_{1}.txt" -f $equipo, (Get-Date -Format "yyyyMMdd_HHmm")

function Titulo([string]$t) { ""; "=== $t ===" }
function Marca([int]$n, [string]$v) { $script:estado["$n"] = $v; "→ Sección ${n}: $v" }

# Una sola foto del tablero, con las mismas columnas venga de donde venga.
# YA ESTÁ HECHO: usa la variable $tablero (una fila por proceso) con estas columnas:
#   Id, ParentId, Name, Owner, CPU (s), MemMB, Threads, Responding
function Foto {
    if ($Muestra) {
        Import-Csv $Muestra | ForEach-Object {
            [pscustomobject]@{
                Id = [int]$_.Id; ParentId = [int]$_.ParentId; Name = $_.Name
                Owner = $_.Owner; CPU = [double]$_.CPU; MemMB = [double]$_.MemMB
                Threads = [int]$_.Threads; Responding = ($_.Responding -eq 'True')
            }
        }
        return
    }
    $cim = @{}
    Get-CimInstance Win32_Process | ForEach-Object { $cim[[int]$_.ProcessId] = $_ }
    foreach ($p in Get-Process) {
        $c = $cim[$p.Id]
        $dueno = "(sin permiso)"
        if ($c) {
            $o = Invoke-CimMethod -InputObject $c -MethodName GetOwner -ErrorAction SilentlyContinue
            if ($o -and $o.ReturnValue -eq 0) { $dueno = $o.User }
        }
        [pscustomobject]@{
            Id = $p.Id; ParentId = $(if ($c) { [int]$c.ParentProcessId } else { 0 })
            Name = $p.ProcessName; Owner = $dueno
            CPU = [math]::Round([double]$p.CPU, 1); MemMB = [math]::Round($p.WorkingSet64 / 1MB, 1)
            Threads = $p.Threads.Count; Responding = $p.Responding
        }
    }
}
$tablero = @(Foto)

# --- 1 · Tablero ---------------------------------------- (Taller 2) --------
function Seccion1 {
    Titulo "1 · Tablero"
    $totalProcesos = $tablero.Count
    $totalHilos    = ($tablero | Measure-Object Threads -Sum).Sum
    $noResponden   = @($tablero | Where-Object { -not $_.Responding }).Count

    "Procesos: $totalProcesos · Hilos: $totalHilos · No responden: $noResponden"

    if (-not $Muestra) {
        "Estados de hilos (sistema real):"
        Get-Process | ForEach-Object { try { $_.Threads } catch { } } |
            Group-Object ThreadState |
            Sort-Object Count -Descending |
            ForEach-Object {
                "  {0,-15} {1,6}" -f $_.Name, $_.Count
            }
    }

    Marca 1 "OK"
}

# --- 2 · Procesos por dueño ----------------------------- (en casa) ---------
function Seccion2 {
    Titulo "2 · Procesos por dueño"
    $tablero |
        Group-Object Owner |
        Sort-Object Count -Descending |
        Select-Object -First 10 |
        ForEach-Object {
            "  {0,-25} {1,5}" -f $_.Name, $_.Count
        }

    Marca 2 "OK"
}

# --- 3 · Los que más consumen --------------------------- (en casa) ---------
function Seccion3 {
    Titulo "3 · Los que más consumen"
    "Top 5 por CPU (s):"
    $tablero |
        Sort-Object CPU -Descending |
        Select-Object -First 5 |
        ForEach-Object {
            "  {0,6}  {1,-18} {2,8:N1} s   {3}" -f $_.Id, $_.Owner, $_.CPU, $_.Name
        }

    "Top 5 por Memoria (MB):"
    $tablero |
        Sort-Object MemMB -Descending |
        Select-Object -First 5 |
        ForEach-Object {
            "  {0,6}  {1,-18} {2,8:N1} MB  {3}" -f $_.Id, $_.Owner, $_.MemMB, $_.Name
        }

    Marca 3 "OK"
}

# --- 4 · Zombis y huérfanos ----------------------------- (en casa) ---------
function Seccion4 {
    Titulo "4 · Zombis y huérfanos (umbral de «no responde»: $Umbral)"
    "Windows no tiene estado zombi: el kernel destruye el bloque del proceso al finalizar sin esperar a que el padre lea su estado."

    $ids = @{}
    $tablero | ForEach-Object { $ids[$_.Id] = $true }

    $huerfanos = @($tablero | Where-Object { $_.ParentId -gt 4 -and -not $ids.ContainsKey($_.ParentId) })
    "Huérfanos (padre inexistente): $($huerfanos.Count)"
    $huerfanos | Select-Object -First 10 | ForEach-Object {
        "  {0,6} (PPID {1,6})  {2,-18} {3}" -f $_.Id, $_.ParentId, $_.Owner, $_.Name
    }

    $noResp = @($tablero | Where-Object { -not $_.Responding })
    "No responden: $($noResp.Count)"
    $noResp | ForEach-Object {
        "  {0,6}  {1,-18} {2}" -f $_.Id, $_.Owner, $_.Name
    }

    if ($noResp.Count -ge $Umbral) {
        Marca 4 "ALERTA"
    } else {
        Marca 4 "OK"
    }
}

# --- 5 · Servicios -------------------------------------- (Taller 2) --------
function Seccion5 {
    Titulo "5 · Platos de la casa (servicios)"
    $serv     = @(Get-CimInstance Win32_Service)
    $enMarcha = @($serv | Where-Object State -eq 'Running')
    $fallidos = @($serv | Where-Object { $_.StartMode -eq 'Auto' -and $_.State -eq 'Stopped' -and $_.ExitCode -ne 0 })

    "Servicios en marcha: $($enMarcha.Count)"
    "Servicios fallidos: $($fallidos.Count)"
    $fallidos | ForEach-Object {
        "  {0,-28} ExitCode={1}" -f $_.Name, $_.ExitCode
    }

    if ($fallidos.Count -gt 0) {
        Marca 5 "ALERTA"
    } else {
        Marca 5 "OK"
    }
}

# --- 6 · Agenda ----------------------------------------- (en casa) ---------
function Seccion6 {
    Titulo "6 · Agenda del gerente (tareas programadas)"
    $tareas = @(Get-ScheduledTask -ErrorAction SilentlyContinue |
        Where-Object State -ne 'Disabled' |
        Get-ScheduledTaskInfo -ErrorAction SilentlyContinue |
        Where-Object { $_.NextRunTime } |
        Sort-Object NextRunTime |
        Select-Object -First 10)

    if ($tareas.Count -eq 0) {
        "  (Sin tareas con próxima ejecución programada)"
    } else {
        $tareas | ForEach-Object {
            "  {0,-22} {1}" -f ($_.NextRunTime.ToString("yyyy-MM-dd HH:mm:ss")), $_.TaskName
        }
    }

    Marca 6 "OK"
}

# --- 7 · Veredicto -------------------------------------- (en casa) ---------
function Seccion7 {
    Titulo "7 · Veredicto"
    $alertas = 0
    foreach ($n in 1..6) {
        $est = $script:estado["$n"]
        "  Sección ${n}: $est"
        if ($est -eq "ALERTA") { $alertas++ }
    }

    if ($alertas -gt 0) {
        "Veredicto global: ALERTA ($alertas sección(es) con alerta)"
        $script:codigo = 1
    } else {
        "Veredicto global: OK (todas las secciones sin alertas)"
        $script:codigo = 0
    }
}

$script:codigo = 0
& {
    $m = if ($Muestra) { " · muestra: $Muestra" } else { "" }
    "Radiografía de procesos · $equipo · $(Get-Date -Format 'yyyy-MM-dd HH:mm')$m"
    Seccion1; Seccion2; Seccion3; Seccion4; Seccion5; Seccion6; Seccion7
} | Tee-Object -FilePath $salida
""
"Informe guardado en: $salida"
exit $script:codigo

# -----------------------------------------------------------------------------
#  Subir al portafolio (GitHub), desde la carpeta del repositorio de la pareja:
#    git pull
#    git add semana06/radiografia_procesos.ps1 semana06/radiografia_*.txt
#    git commit -m "Semana 6: radiografía de procesos (Windows), secciones 1 y 5"
#    git push
#  Haz un commit al terminar el taller y otro al terminar en casa.
#  Cada integrante hace al menos un commit con su parte (criterio B4 de la rúbrica).
# -----------------------------------------------------------------------------