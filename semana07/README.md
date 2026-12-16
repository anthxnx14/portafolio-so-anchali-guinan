
# Semana 07 - Hilos, Planificación y Paralelismo Real

**Asignatura:** Sistemas Operativos - EPN (2026B)

**Integrantes:**
- Jonathan Guiñan - Linux (Bash).
- Anthony Anchali - Windows (PowerShell).

**Repositorio:** `portafolio-so-anchali-guinan/semana07`

## 1. Descripción general

Esta carpeta contiene los scripts desarrollados para analizar el funcionamiento del planificador de los sistemas operativos Linux y Windows.

Los programas permiten consultar los núcleos físicos y procesadores lógicos, revisar la carga del sistema, identificar los procesos con mayor cantidad de hilos, analizar los cambios de contexto y comprobar las prioridades de ejecución.

## 2. Contenido de la carpeta

| Archivo | Plataforma | Descripción |
|---|---|---|
| `informe_jefe_cocina.sh` | Linux | Script de diagnóstico del planificador, con seis secciones. |
| `jefe_cocina_localhost_20261215_1301.txt` | Linux | Informe de ejecución en AlmaLinux. |
| `informe_jefe_cocina.ps1` | Windows | Script de diagnóstico del planificador mediante PowerShell. |
| `jefe_cocina_DESKTOP-TGCDG8F_20261215_215536.txt` | Windows | Informe de ejecución real del equipo. |
| `jefe_cocina_DESKTOP-TGCDG8F_20261215_220053.txt` | Windows | Informe de prueba con umbral 2. |
| `jefe_cocina_DESKTOP-TGCDG8F_20261215_220107.txt` | Windows | Informe de prueba con umbral 3. |

## 3. Funcionamiento de los scripts

### Linux - Bash

El script utiliza comandos como `lscpu`, `awk`, `ps`, `sort`, `head` y archivos del directorio `/proc` para obtener información del procesador, carga, procesos, cambios de contexto y prioridades.

Las seis secciones permiten revisar el estado del planificador y generar un informe de texto.

**Ejecución:**

```bash
chmod +x informe_jefe_cocina.sh
./informe_jefe_cocina.sh

# Prueba con una muestra
./informe_jefe_cocina.sh -m muestras_jefe_linux.txt
echo $?

# Prueba con umbral personalizado
./informe_jefe_cocina.sh -m muestras_jefe_linux.txt -u 1.5
echo $?
```

### Windows - PowerShell

El script utiliza `Get-CimInstance`, `Get-Process`, `Sort-Object`, `Select-Object` y `Measure-Object` para obtener información del procesador y de los procesos activos.

También utiliza las clases CIM de rendimiento para consultar la cola de procesadores y los cambios de contexto.

**Ejecución real:**

```powershell
.\informe_jefe_cocina.ps1
```

**Pruebas con muestras:**

```powershell
.\informe_jefe_cocina.ps1 -Muestra "$HOME\Downloads\muestras_planificador_windows.json" -Umbral 2

.\informe_jefe_cocina.ps1 -Muestra "$HOME\Downloads\muestras_planificador_windows.json" -Umbral 3
```

## 4. Resultados obtenidos en Windows

La ejecución real identificó 4 cores físicos y 8 procesadores lógicos, con SMT habilitado.

Se registraron 244 procesos y 3837 hilos. La cola de procesadores fue de 0 y el uso de CPU registrado fue del 5 %.

Las pruebas con muestras permitieron comprobar el funcionamiento del umbral:

| Prueba | Cola de listos | Límite | Resultado | Código |
|---|---:|---:|---|---:|
| Umbral 2 | 19 | 16 | ALERTA | 1 |
| Umbral 3 | 19 | 24 | OK | 0 |

El programa genera un archivo `.txt` con los resultados de cada ejecución.

## 5. Veredicto del programa

El script devuelve el código 0 cuando no existen alertas y el código 1 cuando la cola de procesadores supera el límite establecido.

Las demás secciones presentan información del equipo y se marcan como OK.

## 6. Organización y contribuciones

- Jonathan Guiñan: desarrollo y ejecución del script Bash para Linux.
- Anthony Anchali: desarrollo y ejecución del script PowerShell para Windows.

Los archivos fuente, informes y registros de trabajo se encuentran organizados en esta carpeta del repositorio.