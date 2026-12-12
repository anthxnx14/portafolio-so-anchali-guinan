# Semana 6 · Radiografía de procesos del equipo (Deber 6)

- **Asignatura:** Sistemas Operativos — EPN
- **Autores:** Jonathan Guiñan, Anthony Anchali
- **Fecha:** 2026-12-10

---

## Windows · `radiografia_procesos.ps1` (Jonathan Guiñan)

### Archivos
- `radiografia_procesos.ps1`: script en PowerShell que audita 7 controles de procesos, servicios y tareas programadas sin requerir permisos de administrador.
- `radiografia_LAPTOP-1730OMNG_20261210_1923.txt`: informe generado con la ejecución real en Windows 11.
- `muestras_procesos_windows.csv`: captura de prueba para validar el conteo y las alertas.

### Qué revisa
1. **Tablero:** total de procesos, hilos y procesos que no responden (`Get-Process` y `Win32_Process`), más el desglose de `ThreadState` en ejecución real.
2. **Procesos por dueño:** agrupación de procesos por propietario (`GetOwner`), mostrando `(sin permiso)` en procesos ajenos sin elevación.
3. **Los que más consumen:** Top 5 de procesos con mayor tiempo de CPU acumulado (`s`) y Top 5 con mayor consumo de memoria (`MB`).
4. **Zombis y huérfanos:** procesos cuyo `ParentId` ya no existe y procesos sin respuesta frente al umbral (`ALERTA` si hay `Umbral` o más).
5. **Platos de la casa (servicios):** servicios activos y detección de servicios automáticos detenidos con `ExitCode` distinto de `0` (`ALERTA` si existe alguno fallido).
6. **Agenda del gerente:** próximas 10 tareas programadas activas ordenadas por `NextRunTime` (`Get-ScheduledTask`).
7. **Veredicto:** resumen `OK`/`ALERTA` por sección con código de salida `0` (sin alertas) o `1` (con alertas).

### Ejecución
```powershell
cd semana06

# Tablero real del equipo
.\radiografia_procesos.ps1; echo "Código: $LASTEXITCODE"

# Archivo de muestra
.\radiografia_procesos.ps1 -Muestra .\muestras_procesos_windows.csv; echo "Código: $LASTEXITCODE"


---

## Linux · `radiografia_procesos.sh` (Anthony Anchali)

### Archivos
- `radiografia_procesos.sh`: script de Bash.
- `muestras_ps_linux.txt`: archivo de muestra.
- `radiografia_DESKTOP-TGCDG8F_20261211_2025.txt`: informe de prueba con muestra.
- `radiografia_DESKTOP-TGCDG8F_20261211_2026.txt`: informe de ejecución real en Ubuntu 24.04 WSL.

### Qué revisa
1. **Tablero por estado:** procesos R, S, D, T, Z e I.
2. **Procesos por dueño:** agrupación por usuario.
3. **Los que más consumen:** cinco procesos con mayor CPU y memoria.
4. **Zombis y su padre:** identificación de zombis y sus procesos padre.
5. **Platos de la casa:** servicios activos y fallidos.
6. **Agenda:** temporizadores de systemd y tareas cron.
7. **Veredicto:** resultado OK o ALERTA y código de salida 0 o 1.

### Ejecución
```bash
cd semana06

# Tablero real del equipo
./radiografia_procesos.sh

# Archivo de muestra
./radiografia_procesos.sh -m muestras_ps_linux.txt
```
