---
id: F-04
titulo: Foto de perfil
version: 1.0.0
fecha: 2026-11-17
estado: aprobada
autores: [Equipo del Seminario]
requisitos: [RF-11, RF-12, RF-13, RF-14, RNF-02, RNF-03]
depende_de: [F-03]
---

# F-04 · Foto de perfil

## Objetivo

El oyente pone una foto suya en el perfil, de la galería o de la cámara, y la ve también en la pantalla principal.

## Flujo principal

1. En su perfil, el usuario toca *Cambiar foto*.
2. Desde abajo sube un panel con las opciones de dónde sacar la foto.
3. Elige *Elegir de la galería* y escoge una foto.
4. El panel se cierra y, mientras la foto sube, se ve un indicador sobre el círculo.
5. La foto nueva aparece en el círculo del perfil.

## Flujos alternos

- **A1 · Cámara:** en el panel elige *Tomar una foto*. Ve lo que ve la cámara, toca *Tomar foto* y la foto sigue el paso 4.
- **A2 · Fotos anteriores:** en el panel elige *Mis fotos anteriores*. Ve todas las fotos que ha subido, la actual marcada, y al tocar una pasa a ser su foto de perfil.
- **A3 · Se arrepiente:** cierra el panel, la galería o la cámara sin elegir. La foto no cambia.

## Reglas

- Las fotos no se borran: cada foto subida queda en el historial, aunque ya no sea la del perfil.
- La foto de perfil se ve en el perfil y en el botón de perfil de la pantalla principal. Sin foto, en los dos lugares se ve la inicial.
- La cámara funciona en Android, iOS, web y macOS.

## Estados

- **Cargando:** indicador sobre el círculo mientras sube; *Cambiar foto* deshabilitado.
- **Vacío:** el historial sin fotos dice «Todavía no has subido fotos».
- **Error:** si la foto no sube, aparece «No se pudo subir la foto» y queda la anterior. Si la cámara no abre, la pantalla de la cámara dice «No se pudo abrir la cámara».

## Datos

- Foto de perfil actual y fotos subidas por el usuario.

## Criterios de aceptación

- **CA-1** Dado que está en su perfil, cuando toca *Cambiar foto*, entonces sube un panel desde abajo con *Elegir de la galería*.
- **CA-2** Dado el panel abierto, cuando elige una foto de la galería, entonces el panel se cierra y la foto aparece en el perfil sin reiniciar la app.
- **CA-3** Dado que cambió su foto, cuando cierra y vuelve a abrir la app, entonces su perfil sigue mostrando esa foto.
- **CA-4** Dado el panel abierto, cuando cierra la galería sin elegir, entonces la foto no cambia.
- **CA-5** Dado que no hay conexión, cuando elige una foto, entonces ve «No se pudo subir la foto» y queda la anterior.
- **CA-6** Dado que tiene foto, cuando vuelve a la pantalla principal, entonces la ve en el botón de perfil; si no tiene, ve su inicial.
- **CA-7** Dado el panel abierto en Android, iOS, web o macOS, cuando elige *Tomar una foto* y toca *Tomar foto*, entonces esa foto queda como foto de perfil.
- **CA-8** Dado un equipo sin cámara o sin permiso, cuando elige *Tomar una foto*, entonces ve «No se pudo abrir la cámara».
- **CA-9** Dado que subió tres fotos, cuando elige *Mis fotos anteriores*, entonces ve las tres, la más reciente primero y la actual marcada.
- **CA-10** Dado el historial abierto, cuando toca una foto, entonces vuelve al perfil y esa foto es la de perfil.
- **CA-11** Dado que nunca ha subido fotos, cuando abre *Mis fotos anteriores*, entonces ve «Todavía no has subido fotos».

## Fuera de alcance

- Borrar fotos del historial.
- Recortar o editar la foto.

## Preguntas abiertas

- Ninguna.

## Historial

- 1.0.0 · 2026-11-17 · Aprobada.
- 0.1.0 · 2026-11-16 · Primera versión.
