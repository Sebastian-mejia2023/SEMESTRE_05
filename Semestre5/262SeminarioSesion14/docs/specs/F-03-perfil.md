---
id: F-03
titulo: Perfil
version: 1.0.0
fecha: 2026-11-17
estado: implementada
autores: [Equipo del Seminario]
requisitos: [RF-09, RF-10]
depende_de: [F-01]
---

# F-03 · Perfil

## Objetivo

El oyente ve sus datos en una pantalla propia.

## Flujo principal

1. Desde su lista, el usuario toca el botón de perfil, arriba a la derecha.
2. El sistema muestra su foto, su nombre y su correo.

## Reglas

- Si el usuario no tiene foto, en su lugar se ve la inicial de su nombre en un círculo.

## Estados

- **Cargando:** un indicador de progreso mientras llegan los datos.

## Datos

- Nombre, correo y foto de perfil.

## Criterios de aceptación

- **CA-1** Dado un usuario registrado como «Ana», cuando abre su perfil, entonces ve «Ana», su correo y una «A» en el círculo.
- **CA-2** Dado que está en su perfil, cuando toca *atrás*, entonces vuelve a su lista.

## Fuera de alcance

- Cambiar la foto: es F-04.
- Editar el nombre o el correo.

## Preguntas abiertas

- Ninguna.

## Historial

- 1.0.0 · 2026-11-17 · Implementada.
- 0.1.0 · 2026-11-16 · Primera versión.
