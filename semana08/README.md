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

## Estructura de `semana08/`

| Archivo | Sistema | Responsable | Función |
| :--- | :--- | :--- | :--- |
| `lanzador_tareas.sh` | Linux (Bash) | Jonathan Guiñan | Script lanzador con las secciones 1 a 4 |
| `tareas_linux.txt` | Linux | Jonathan Guiñan | Lista de entrada con 5 órdenes de prueba |
| `informe_linux.txt` | Linux | Jonathan Guiñan | Salida real capturada de la ejecución |
| `lanzador_tareas.ps1` | Windows (PowerShell) | Anthony Anchali | Script lanzador equivalente en PowerShell |
| `tareas_windows.txt` | Windows | Anthony Anchali | Lista de entrada de órdenes para Windows |
| `informe_windows.txt` | Windows | Anthony Anchali | Salida real capturada en PowerShell |
| `README.md` | Ambos | Pareja | Documentación de la práctica y evidencia |

## Secciones implementadas

1. **Lista de tareas:** lee el archivo línea por línea (`while IFS= read -r` en Bash / `Get-Content` en PowerShell), elimina comentarios y líneas en blanco, e imprime `Tareas leídas: N`.
2. **Lanzamiento:** ejecuta cada orden en segundo plano (`bash -c "..." &` y `$!` en Bash / `Start-Process -PassThru` en PowerShell) y registra `[N] PID <pid> PPID <ppid> <orden>`.
3. **Espera y códigos de salida:** espera a cada proceso hijo conforme va terminando (`wait -n -p TERMINO` en Bash / `HasExited` y `WaitForExit()` en PowerShell) para registrar su código de salida y su duración real.
4. **Resumen y veredicto:** muestra la tabla `N · PID · CÓDIGO · DURACIÓN · TAREA`, cuenta las tareas fallidas y devuelve el código correspondiente (`0` o `1`).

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

<<<<<<< HEAD
> **Por qué se usa `wait -n -p` y no `wait "${PIDS[$i]}"` en orden:** si la tarea 1 (`sleep 2`) tarda más que la tarea 5 (`sleep 1; exit 3`), esperar primero por el PID de la tarea 1 bloquearía la medición y la tarea 5 parecería haber durado 2.0 s en lugar de 1.0 s. Con `wait -n -p` cada hijo se recoge en el instante en que realmente termina. 
=======
> **Por qué se usa `wait -n -p` y no `wait "${PIDS[$i]}"` en orden:** si la tarea 1 (`sleep 2`) tarda más que la tarea 5 (`sleep 1; exit 3`), esperar primero por el PID de la tarea 1 bloquearía la medición y la tarea 5 parecería haber durado 2.0 s en lugar de 1.0 s. Con `wait -n -p` cada hijo se recoge en el instante en que realmente termina.
>>>>>>> 6655c68c57c54413507e40bf2ea8f66a474a63d7
