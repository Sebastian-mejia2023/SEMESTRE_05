# Reporte de specs · Recomendador de Eventos para Peewah

Fecha: 2026-12-01 · Revisado: prd 0.2.0 · requisitos 0.3.0 · spine 0.3.0 · modelo 0.1.1 · 8 specs

## Métricas

- **Completitud** (verde): 15/15 · 100 %
- **Trazabilidad** (verde): RF → objetivo 15/15 · 100 %; spec → RF 8/8 · 100 %
- **Verificabilidad** (verde): 54/54 · 100 % (ninguna spec sin criterios)
- **Ambigüedad** (verde): 0 (había 2 en F-08, corregidas)
- **Consistencia** (verde): 0 (había 2, corregidas)
- **Atomicidad** (verde): 0
- **Pureza funcional** (verde): 0
- **Preguntas abiertas:** 8 (F-01: 1, F-03: 1, F-04: 3, F-05: 1, F-06: 1, F-08: 1)
- **Avance de implementación:** 4/4 · 100 % sobre specs aprobadas o implementadas (4 de 8 implementadas: F-02, F-05, F-06 y F-07; 0 aprobadas; 4 en borrador: F-01, F-03, F-04 y F-08)
- **Estabilidad:** sin cambios mayores (F-07 y F-08 en 0.3.0; F-02, F-04, F-05 y F-06 en 0.2.0; F-01 y F-03 en 0.1.0)

## Correcciones aplicadas

1. **F-07 · Flujo principal, Reglas, Datos, Criterios de aceptación y Fuera de alcance (`v0.3.0`) y F-08 · Flujo principal, Estados y Criterios de aceptación (`v0.3.0`).** El envío de recordatorios queda únicamente en F-08 (`depende_de: [F-05, F-06]`), mientras F-07 muestra el estado de envío de cada recordatorio (`pendiente`, `no enviado`, `enviado` con el número de enviados y de fallidos, o `sin destinatarios`) sin acciones ni botones (CA-6).
2. **F-08 · Flujos alternos (A2) y Criterios de aceptación (CA-4) (`v0.3.0`).** Se eliminó el reintento automático de envío en `A2` y `CA-4` para alinear F-08 con `AD-10` de `docs/architectural_spine.md` (una llamada a EmailJS por inscrito).
3. **F-08 · Reglas, Flujo principal, Estados · Error y Criterios de aceptación (CA-1, CA-4, CA-6) (`v0.3.0`).** Se reemplazaron `"varios"` por `"uno o más recordatorios, los que quedaron en F-05"` y `"algunos"` por `"Si se envió al menos un correo y falló al menos otro"`, aclarando que el recordatorio queda `"Enviado"` con el número de enviados y de fallidos.

## Correcciones propuestas

- Ninguna pendiente. Quedan las 8 preguntas abiertas de las specs para que el equipo las responda.

## Lo que está bien

- **Completitud y trazabilidad al 100 %:** los 15 RF (`RF-01` a `RF-15`) están asignados a objetivos del PRD (`O-01` a `O-03`) y cubiertos por las 8 specs; todas las specs citan al menos un RF y `F-08` respeta la prioridad *Podría* de `RF-14`.
- **Verificabilidad al 100 %:** los 54 criterios de aceptación usan el formato Dado / cuando / entonces con un resultado observable, y todas las specs contemplan escenarios de error y estados vacío/cargando.
- **Consistencia, ambigüedad, pureza funcional y atomicidad en 0:** no quedan contradicciones entre specs, spine y modelo, ni términos ambiguos o tecnológicos.
- **Alineación general con `docs/modelo.md`:** los datos de todas las specs corresponden a las tablas y atributos del modelo (incluida `envios_recordatorio` para `F-08` y el cálculo de la curva desde `inscripciones`).
