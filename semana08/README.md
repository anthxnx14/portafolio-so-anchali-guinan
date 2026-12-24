# Semana 08 · Lanzador de tareas (Taller 1 y Deber 8)

**Asignatura:** Sistemas Operativos · 2026B  
**Institución:** Escuela Politécnica Nacional (EPN)  
**Repositorio:** `portafolio-so-anchali-guinan`  
**Autores:** Anthony Anchali (Windows) · Jonathan Guiñan (Linux)  
**Fecha:** 2026-12-19

## Descripción

Implementación paralela en Bash (Linux) y PowerShell (Windows) de un lanzador de tareas por lotes (equivalente al paso 4 del taller, `paso4_lanzador.c`). Cada script lee una lista de órdenes desde un archivo de texto, descarta líneas vacías y comentarios (`#`), lanza cada orden como un proceso hijo en segundo plano, espera a cada hijo en el orden real en que finaliza, mide su duración y código de salida, e imprime una tabla resumen con un veredicto final.

**Códigos de salida del lanzador:**
- `0`: todas las tareas terminaron con código `0` (`VEREDICTO: OK`).
- `1`: una o más tareas terminaron con código distinto de `0` (`VEREDICTO: FALLA`).
- `2`: error de uso (falta argumento, archivo ilegible o lista vacía).


## Ejecución en Linux (AlmaLinux)

**Ejecutar el lanzador:**

```bash
./semana08/lanzador_tareas.sh semana08/tareas_linux.txt
echo "Código de salida: $?"
```

**Generar el informe (`informe_linux.txt`):**

```bash
{
  ./semana08/lanzador_tareas.sh semana08/tareas_linux.txt 2>&1
  echo "Código de salida del lanzador: $?"
} | tee semana08/informe_linux.txt
```

### Evidencia registrada (`informe_linux.txt`)
 

- **Tareas leídas:** `5`
- **PPID del script lanzador:** `5425`
- **Orden real de finalización:** `[3]` → `[2]` → `[4]` → `[5]` → `[1]`
- **Resultado:** `VEREDICTO: FALLA (2/5 tareas terminaron con código distinto de 0)` — esperado por las dos órdenes con error intencional (`ls /carpeta/que/no/existe` y `exit 3`).
- **Código de salida del lanzador:** `1` (y `2` verificado al ejecutarlo sin argumentos).

| N | PID | Código | Duración | Tarea |
| :--- | :--- | :--- | :--- | :--- |
| 1 | 5427 | 0 | 2.0 s | `sleep 2` |
| 2 | 5429 | 0 | 0.0 s | `ls /etc > /dev/null` |
| 3 | 5431 | 0 | 0.0 s | `grep -q root /etc/passwd` |
| 4 | 5434 | 2 | 0.0 s | `ls /carpeta/que/no/existe` |
| 5 | 5436 | 3 | 1.0 s | `sleep 1; exit 3` |


## Ejecución en Windows (PowerShell 7)

**Requisitos:** PowerShell 7 instalado. No requiere permisos de administrador.

**Ejecutar el lanzador:**

```powershell
pwsh -ExecutionPolicy Bypass -File ".\semana08\lanzador_tareas.ps1" ".\semana08\tareas_windows.txt"
```

**Consultar el código de salida:**

```powershell
$LASTEXITCODE
```

**Generar el informe (`informe_windows.txt`):**

```powershell
$salida = & pwsh -ExecutionPolicy Bypass -File ".\semana08\lanzador_tareas.ps1" ".\semana08\tareas_windows.txt" 2>&1
$codigo = $LASTEXITCODE
$salida | Out-File ".\semana08\informe_windows.txt" -Encoding utf8
Add-Content ".\semana08\informe_windows.txt" "`nCódigo de salida del lanzador: $codigo"
```

### Evidencia registrada (`informe_windows.txt`)

- **Tareas leídas:** 5.
- **Procesos hijos creados:** 5.
- **Tareas correctas:** 3, con código de salida `0`.
- **Tareas fallidas:** 2, con códigos `1` y `3`.
- **Espera:** se detecta la finalización de los procesos mediante `HasExited` y se recupera el código con `ExitCode`.
- **Resultado:** `VEREDICTO: FALLA (2/5 tareas terminaron con código distinto de 0)`.
- **Código de salida del lanzador:** `1`.

Las dos tareas fallidas son intencionales. Una intenta acceder a una ruta inexistente y la otra termina explícitamente con código `3`.
