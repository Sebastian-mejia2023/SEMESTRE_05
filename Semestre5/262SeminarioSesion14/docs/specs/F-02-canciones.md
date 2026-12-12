---
id: F-02
titulo: Canciones
version: 1.0.0
fecha: 2026-11-11
estado: implementada
autores: [Equipo del Seminario]
requisitos: [RF-05, RF-06, RF-07, RF-08]
depende_de: [F-01]
---

# F-02 · Canciones

## Objetivo

El oyente lleva la lista de canciones que quiere recordar.

## Flujo principal

1. El usuario ve su lista de canciones, cada una con imagen, nombre y artista.
2. Toca *Crear track*, escribe nombre, artista y la dirección de la imagen, y guarda.
3. La canción aparece al final de su lista.

## Flujos alternos

- **A1 · Borrar:** toca una canción, ve su detalle, toca *Eliminar* y la canción sale de la lista.

## Reglas

- Nombre y artista son obligatorios. Si no hay imagen, se usa una por defecto.
- Cada usuario ve solo las canciones que él agregó.

## Estados

- **Vacío:** la lista sin canciones muestra solo el botón *Crear track*.

## Datos

- Canción: nombre, artista e imagen.

## Criterios de aceptación

- **CA-1** Dado que el usuario guarda una canción, cuando vuelve a la lista, entonces la ve al final.
- **CA-2** Dado que borra una canción desde su detalle, cuando vuelve a la lista, entonces ya no está.
- **CA-3** Dados dos usuarios con canciones, cuando cada uno entra, entonces ve solo las suyas.

## Fuera de alcance

- Editar una canción.

## Preguntas abiertas

- Ninguna.

## Historial

- 1.0.0 · 2026-11-11 · Implementada.
- 0.1.0 · 2026-11-05 · Primera versión.
