---
id: F-09
titulo: Foto de perfil
version: 0.1.0
fecha: 2026-12-01
estado: implementada
autores: [Juan Felipe Castro Reyes]
requisitos: [RF-17, RNF-04]
depende_de: [F-01]
---

# F-09 · Foto de perfil

## Objetivo

Cada miembro pone su foto de perfil para que su equipo lo reconozca. La foto se guarda en Supabase Storage y sigue ahí al cerrar y abrir la app.

## Flujo principal

1. Desde la lista de eventos, el usuario elige "Mi perfil".
2. El sistema muestra su foto (o sus iniciales si no tiene), su nombre, su correo, su organización y su rol.
3. El usuario elige "Cambiar foto" y escoge una imagen de la galería de su dispositivo.
4. El sistema sube la imagen, guarda su ruta en el miembro y muestra la foto nueva.

## Flujos alternos

- **A1 · Cancela la galería:** el usuario cierra la galería sin escoger; la foto no cambia.
- **A2 · Falla la subida:** sin conexión o si Supabase rechaza el archivo, el sistema muestra "No se pudo subir la foto. Intenta de nuevo" y conserva la foto anterior.
- **A3 · Sin foto:** un miembro que nunca subió foto ve un círculo con sus iniciales.

## Reglas

- Solo el propio miembro cambia su foto.
- La imagen se reduce a 512 píxeles de ancho antes de subirla.
- La base de datos guarda solo la ruta del archivo, nunca la imagen (AD-06).

## Estados

- **Cargando:** al abrir el perfil, un indicador mientras se leen los datos; al subir, "Subiendo foto…" con el botón deshabilitado.
- **Vacío:** sin foto, las iniciales del nombre.
- **Error:** al abrir sin conexión, "No se pudo conectar. Revisa tu conexión" con la opción de reintentar; al subir, el mensaje de A2.

## Datos

- Miembro: ruta de la foto en el bucket `avatars` (vacía si no tiene).
- Archivo: la imagen en Supabase Storage.

## Criterios de aceptación

- **CA-1** Dado un miembro con sesión, cuando elige "Cambiar foto" y escoge una imagen, entonces ve la foto nueva en su perfil.
- **CA-2** Dado un miembro que subió su foto, cuando cierra la app, la vuelve a abrir y entra a su perfil, entonces ve la misma foto.
- **CA-3** Dado un miembro sin foto, cuando entra a su perfil, entonces ve sus iniciales.
- **CA-4** Dado un miembro, cuando cierra la galería sin escoger, entonces su foto no cambia.
- **CA-5** Dado que no hay conexión, cuando el miembro intenta subir una foto, entonces ve "No se pudo subir la foto. Intenta de nuevo" y conserva la anterior.

## Fuera de alcance

- Tomar la foto con la cámara.
- Recortar o editar la imagen.
- Ver la foto de otros miembros.

## Preguntas abiertas

- Ninguna por ahora.

## Historial

- 0.1.0 · 2026-12-01 · Primera versión, por RF-17 y la rúbrica de la entrega final (Supabase Storage).
