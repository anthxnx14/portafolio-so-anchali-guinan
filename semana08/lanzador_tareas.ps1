# =============================================================================
# lanzador_tareas.ps1 - Deber 8 - Sistemas Operativos - EPN
# Autores: Anthony Anchali (Windows) - Jonathan Guinan (Linux)
# Fecha: 2026-12-24
# Uso de IA: IA generativa utilizada como apoyo para elaborar y revisar codigo.
# Uso: pwsh -ExecutionPolicy Bypass -File .\lanzador_tareas.ps1 .\tareas_windows.txt
# Codigos: 0 = OK, 1 = alguna tarea fallo, 2 = error de uso.
# =============================================================================

param([string]$Archivo)

# ---------------------------------------------------------------------------
# 1. LEER Y FILTRAR LAS TAREAS
# ---------------------------------------------------------------------------

function Read-TaskList {
    param([string]$Path)

    if ([string]::IsNullOrWhiteSpace($Path) -or
        -not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "No se encontro el archivo de tareas."
    }

    $tasks = [System.Collections.Generic.List[string]]::new()

    foreach ($line in Get-Content -LiteralPath $Path) {
        $cleanLine = $line.Trim()

        if ($cleanLine.Length -gt 0 -and
            -not $cleanLine.StartsWith('#')) {
            $tasks.Add($cleanLine)
        }
    }

    if ($tasks.Count -eq 0) {
        throw "La lista de tareas esta vacia."
    }

    return $tasks.ToArray()
}

# ---------------------------------------------------------------------------
# 2. LANZAR CADA TAREA COMO PROCESO HIJO
# ---------------------------------------------------------------------------

function Start-Tasks {
    param([string[]]$Tasks)

    $pwshExe = (Get-Process -Id $PID).Path
    $processes = [System.Collections.Generic.List[object]]::new()

    for ($i = 0; $i -lt $Tasks.Count; $i++) {

        $start = Get-Date

        $p = Start-Process -FilePath $pwshExe `
            -ArgumentList @('-NoProfile', '-Command', $Tasks[$i]) `
            -NoNewWindow -PassThru

        $null = $p.Handle

        $item = [PSCustomObject]@{
            N        = $i + 1
            Proceso  = $p
            PID      = $p.Id
            Inicio   = $start
            Tarea    = $Tasks[$i]
            Codigo   = $null
            Duracion = $null
        }

        $processes.Add($item)

        Write-Host "[$($item.N)] PID $($item.PID) PPID $PID $($item.Tarea)"
    }

    return ,$processes.ToArray()
}

# ---------------------------------------------------------------------------
# 3. ESPERAR A LOS PROCESOS Y RECUPERAR SUS RESULTADOS
# ---------------------------------------------------------------------------

function Wait-Tasks {
    param([object[]]$Processes)

    $pending = [System.Collections.Generic.List[object]]::new()

    foreach ($item in $Processes) {
        $pending.Add($item)
    }

    while ($pending.Count -gt 0) {

        $finishedIndex = -1

        for ($i = 0; $i -lt $pending.Count; $i++) {
            if ($pending[$i].Proceso.HasExited) {
                $finishedIndex = $i
                break
            }
        }

        if ($finishedIndex -eq -1) {
            Start-Sleep -Milliseconds 50
            continue
        }

        $finished = $pending[$finishedIndex]

        $finished.Proceso.WaitForExit()
        $finished.Codigo = $finished.Proceso.ExitCode

        $finished.Duracion = [math]::Round(
            ($finished.Proceso.ExitTime - $finished.Inicio).TotalSeconds,
            1
        )

        Write-Host "[$($finished.N)] PID $($finished.PID) termino con codigo $($finished.Codigo) ($($finished.Duracion) s)"

        $pending.RemoveAt($finishedIndex)
    }
}

# ---------------------------------------------------------------------------
# 4. MOSTRAR LA TABLA Y DETERMINAR EL VEREDICTO
# ---------------------------------------------------------------------------

function Show-Summary {
    param([object[]]$Processes)

    $Processes |
        Sort-Object N |
        Format-Table N, PID, Codigo, Duracion, Tarea -AutoSize |
        Out-Host

    $failures = @(
        $Processes | Where-Object { $_.Codigo -ne 0 }
    ).Count

    $total = $Processes.Count

    if ($failures -eq 0) {
        Write-Host "VEREDICTO: OK ($total/$total tareas terminaron con codigo 0)"
        return 0
    }

    Write-Host "VEREDICTO: FALLA ($failures/$total tareas terminaron con codigo distinto de 0)"
    return 1
}

# ---------------------------------------------------------------------------
# PROGRAMA PRINCIPAL
# ---------------------------------------------------------------------------

Write-Host "== 1. Lista de tareas =="

try {
    [string[]]$tasks = Read-TaskList -Path $Archivo
}
catch {
    Write-Error $_
    exit 2
}

Write-Host "Tareas leidas: $($tasks.Count)"

Write-Host ""
Write-Host "== 2. Lanzamiento =="

try {
    [object[]]$processes = Start-Tasks -Tasks $tasks

    Write-Host ""
    Write-Host "== 3. Espera y codigos de salida =="

    Wait-Tasks -Processes $processes

    Write-Host ""
    Write-Host "== 4. Resumen =="

    $result = Show-Summary -Processes $processes

    exit $result
}
catch {
    Write-Error "Error durante la ejecucion: $_"
    exit 2
}
