---
documento: requisitos
proyecto: Tracks
version: 1.1.0
fecha: 2026-11-17
estado: aprobado
basado_en: prd 1.1.0
---

# Requisitos · Tracks

## Funcionales

### O-01 · El oyente tiene una cuenta propia

- **RF-01** El sistema debe permitir crear una cuenta con nombre, correo y contraseña. *Debe*
- **RF-02** El sistema debe permitir entrar con correo y contraseña. *Debe*
- **RF-03** El sistema debe permitir cerrar la sesión. *Debe*
- **RF-04** El sistema debe recordar la sesión al cerrar y volver a abrir la app. *Debe*

### O-02 · El oyente lleva su lista de canciones

- **RF-05** El sistema debe mostrar la lista de canciones del usuario. *Debe*
- **RF-06** El sistema debe permitir agregar una canción con nombre, artista e imagen. *Debe*
- **RF-07** El sistema debe mostrar el detalle de una canción y permitir borrarla. *Debe*
- **RF-08** El sistema debe mostrar a cada usuario solo sus canciones. *Debe*

### O-03 · El oyente se reconoce en la app

- **RF-09** El sistema debe mostrar el perfil del usuario con su nombre y su correo. *Debe*
- **RF-10** El sistema debe mostrar la inicial del nombre cuando el usuario no tiene foto. *Debe*
- **RF-11** El sistema debe permitir cambiar la foto de perfil eligiéndola de la galería. *Debe*
- **RF-12** El sistema debe permitir cambiar la foto de perfil tomándola con la cámara. *Debería*
- **RF-13** El sistema debe mostrar la foto de perfil en la pantalla principal. *Debería*
- **RF-14** El sistema debe guardar todas las fotos que el usuario sube y permitirle elegir cualquiera como foto de perfil. *Debería*

## No funcionales

- **RNF-01** La app debe correr en Android, iOS, web y macOS. (O-01, O-02, O-03) *Debe*
- **RNF-02** Una foto de perfil subida no debe pesar más de 200 KB. (O-03) *Debe*
- **RNF-03** La foto nueva debe verse en el perfil apenas termina de subir, sin reiniciar la app. (O-03) *Debe*

## Preguntas abiertas

- Ninguna.

## Historial

- 1.1.0 · 2026-11-17 · RF-10 a RF-14 y RNF-02, RNF-03 para la foto de perfil.
- 1.0.0 · 2026-11-04 · Aprobado.
- 0.1.0 · 2026-11-03 · Primera versión.
