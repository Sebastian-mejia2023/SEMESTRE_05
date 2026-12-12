---
id: F-01
titulo: Cuenta y sesión
version: 1.0.0
fecha: 2026-11-11
estado: implementada
autores: [Equipo del Seminario]
requisitos: [RF-01, RF-02, RF-03, RF-04]
depende_de: []
---

# F-01 · Cuenta y sesión

## Objetivo

El oyente crea su cuenta, entra y sale, y la app lo recuerda al volver a abrirla.

## Flujo principal

1. El usuario abre la app por primera vez y ve la pantalla de entrada.
2. Toca *Regístrate*, escribe nombre, correo, contraseña y la repite.
3. El sistema crea la cuenta con su perfil y lo lleva a su lista de canciones.
4. El usuario cierra la sesión desde la lista y vuelve a la pantalla de entrada.

## Flujos alternos

- **A1 · Ya tiene cuenta:** escribe correo y contraseña en la entrada y llega a su lista.
- **A2 · Vuelve a abrir la app:** si no cerró la sesión, llega directo a su lista.

## Reglas

- La contraseña tiene al menos 6 caracteres y debe coincidir con la repetida.
- Ningún campo puede quedar vacío.

## Estados

- **Error:** el mensaje del servidor aparece bajo el formulario y los datos escritos se conservan.

## Datos

- Nombre, correo y contraseña.

## Criterios de aceptación

- **CA-1** Dado un correo nuevo, cuando el usuario se registra con datos válidos, entonces llega a su lista vacía.
- **CA-2** Dado un correo ya registrado, cuando intenta registrarse, entonces ve «User already registered».
- **CA-3** Dada una contraseña equivocada, cuando intenta entrar, entonces ve «Invalid login credentials».
- **CA-4** Dado que entró y no salió, cuando cierra y abre la app, entonces llega a su lista sin escribir nada.
- **CA-5** Dado que está en su lista, cuando cierra la sesión, entonces vuelve a la entrada y no puede volver con *atrás*.

## Fuera de alcance

- Recuperar la contraseña.

## Preguntas abiertas

- Ninguna.

## Historial

- 1.0.0 · 2026-11-11 · Implementada.
- 0.1.0 · 2026-11-05 · Primera versión.
