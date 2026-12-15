# Semana 07 · Hilos, Planificación y Paralelismo Real

**Asignatura:** Sistemas Operativos · EPN (2026B)  
**Integrantes:** Jonathan Guiñan (Linux) · Anthony Anchali (Windows)  
**Repositorio:** `portafolio-so-anchali-guinan/semana07`

---

## 1. Descripción general

Esta carpeta contiene las herramientas de diagnóstico del planificador del sistema operativo («Informe del jefe de cocina») desarrolladas en Bash (Linux) y PowerShell (Windows), junto con sus respectivos reportes de ejecución. Los scripts evalúan la topología de núcleos físicos y lógicos (SMT/Hyper-Threading), la carga o cola de CPU frente a un umbral configurable, los procesos con mayor número de hilos, los cambios de contexto involuntarios y las prioridades de planificación.

---

## 2. Contenido de la carpeta

| Archivo | Plataforma | Descripción |
| :--- | :--- | :--- |
| `informe_jefe_cocina.sh` | Linux (Bash) | Script de auditoría del planificador (secciones 1 a 6) con soporte para modo muestra (`-m`) y umbral configurable (`-u`). |
| `jefe_cocina_localhost_20261215_1301.txt` | Linux (AlmaLinux) | Reporte generado en la máquina virtual `localhost` (4 CPU lógicas, veredicto global `OK`). |
| `informe_jefe_cocina.ps1` | Windows (PowerShell) | Script equivalente en PowerShell para inspección de núcleos, carga de CPU, hilos, cambios de contexto y prioridades. |
| `jefe_cocina_<EQUIPO>_<FECHA>.txt` | Windows | Reporte generado en el equipo anfitrión Windows. |

---

## 3. Instrucciones de ejecución

### Linux (`informe_jefe_cocina.sh`)
```bash
chmod +x semana07/informe_jefe_cocina.sh
cd semana07

# Ejecución en el equipo real (umbral por defecto: 1.0 por CPU lógica)
./informe_jefe_cocina.sh

# Ejecución con umbral personalizado
./informe_jefe_cocina.sh -u 1.5