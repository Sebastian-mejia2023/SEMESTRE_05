---
documento: architectural_spine
proyecto: Recomendador de Eventos para Peewah
version: 0.4.0
fecha: 2026-12-01
estado: borrador
basado_en: [prd 0.2.0, requisitos 0.4.0]
---

# Architectural spine · Recomendador de Eventos para Peewah

## Resumen

Aplicación para la recomendación y configuración de eventos recurrentes en Peewah.
Se ejecuta en plataformas móvil, escritorio y web construida sobre el framework Flutter.
Utiliza Supabase (Auth, Postgres vía PostgREST y Storage) como backend sin servidor propio, y EmailJS para enviar los recordatorios por correo cuando el administrador lo pide. Las sugerencias las arma la capa de servicios a partir del historial de eventos guardado en la base de datos.

## Stack

- **Framework y lenguaje:** Flutter 3.x y Dart 3.x.
- **Cliente backend:** `supabase_flutter`.
- **Imágenes del dispositivo:** `image_picker`, para elegir la foto de perfil de la galería (RF-17).
- **Correo:** EmailJS, un servicio de correo gratuito pensado para usarse desde el cliente, sin servidor propio.
- **Plataformas de ejecución:** Android, escritorio y web, en anchos de 360 a 1920 píxeles (RNF-01).

## Diagrama

```mermaid
flowchart LR
  user([Administrador o colaborador]) --> app[App Flutter]
  app --> services[lib/services]
  services --> sdk[supabase_flutter]
  services --> email[EmailJS · recordatorios]
  sdk --> auth[Auth]
  sdk --> storage[Storage · fotos de perfil]
  sdk --> db[(Base de datos · organizaciones, eventos y recomendaciones)]
```

## Qué cubre cada servicio

- **Supabase Auth:** Registro de una organización nueva, inicio y cierre de sesión de administradores y colaboradores, y sesión guardada en el dispositivo; asignación de identidad única (`uuid`).
- **Supabase Storage:** Fotos de perfil de los miembros en el bucket público `avatars`, en `<uuid de Auth>/<marca de tiempo>.<extensión>`, para que cada foto nueva tenga su propia URL. La base de datos guarda solo la ruta (AD-06).
- **Supabase Postgres (PostgREST):** Persistencia relacional de organizaciones, usuarios, categorías, eventos, campos de formulario, cronogramas, tareas, inscripciones, respuestas, recomendaciones, bloques y recordatorios, cargando inicialmente el dataset sintético como datos semilla. Detalle en `docs/modelo.md`.
- **EmailJS:** Envío de cada recordatorio a los inscritos cuando el administrador pulsa *Enviar recordatorio* (F-08). El texto del correo vive en una plantilla de EmailJS; la app le pasa el nombre, la fecha y la modalidad del evento y el correo de cada inscrito. Para Android y escritorio hay que permitir en la cuenta de EmailJS las llamadas desde aplicaciones que no son navegador.

## Invariantes

### AD-01 · Sin backend propio
- **Regla:** La aplicación Flutter se comunica directamente con Supabase (a través de `supabase_flutter`) y con EmailJS mediante su capa de servicios, sin desplegar un servidor backend intermedio.
- **Evita:** Desplegar, configurar y costear infraestructura de servidores adicionales innecesaria para el MVP.

### AD-02 · Capa de servicios obligatoria
- **Regla:** Solo las clases de la capa de servicios interactúan con Supabase y con EmailJS; las pantallas y widgets únicamente consumen dichos servicios.
- **Evita:** Consultas duplicadas, lógica de red dispersa en la interfaz y acoplamiento directo de las pantallas con la infraestructura.

### AD-03 · Identidad referenciada a Auth
- **Regla:** Todo registro perteneciente a un usuario en la base de datos almacena el `uuid` generado por Supabase Auth.
- **Evita:** Duplicidad de identidades o desincronización entre credenciales de acceso y perfiles de usuario.

### AD-04 · Credenciales fuera del código
- **Regla:** La URL del proyecto y la publishable key de Supabase, y la public key, el id del servicio y el id de la plantilla de EmailJS, se leen desde un archivo de configuración local que no se sube al repositorio, nunca fijas en el código fuente. Ningún secreto viaja dentro de la app: la publishable key de Supabase y la public key de EmailJS son públicas por diseño.
- **Evita:** Subir credenciales al repositorio y tener que modificar código para cambiar de entorno o llaves.

### AD-05 · Recomendación completa y trazable
- **Regla:** El recomendador (`RecomendadorService`) arma siempre los tres bloques (formulario, cronograma y tareas) y las fechas sugeridas a partir de los eventos similares de la organización; si no hay, usa la configuración típica de la categoría. Cada bloque guarda de qué eventos salió.
- **Evita:** Recomendaciones incompletas o de origen desconocido que el administrador no puede evaluar.

### AD-06 · Sin almacenamiento binario en base de datos
- **Regla:** La base de datos relacional almacena únicamente datos estructurados y texto; no se persisten archivos binarios ni imágenes en Postgres. Los archivos van a Supabase Storage y la tabla guarda su ruta.
- **Evita:** La saturación de espacio y la degradación del rendimiento de Postgres.

### AD-07 · La recomendación se guarda antes de mostrarse
- **Regla:** Cada bloque que arma el recomendador se guarda como bloque de recomendación con decisión pendiente, y la decisión del administrador lo actualiza.
- **Evita:** Perder recomendaciones y no poder medir aceptación (RF-15).

### AD-08 · El historial sale de la base de datos
- **Regla:** Las sugerencias se arman con los eventos guardados en las tablas, nunca con datos escritos en el código.
- **Evita:** Amarrar el dataset sintético al código y no poder cambiarlo por datos reales.

### AD-09 · Cada organización solo ve lo suyo
- **Regla:** Toda consulta de los servicios filtra por la organización del usuario con sesión, y el recomendador solo usa eventos de esa organización o configuraciones típicas de la categoría.
- **Evita:** Que una organización vea o reciba sugerencias con los eventos de otra mientras RLS está diferido.

### AD-10 · El correo sale solo cuando el administrador lo pide
- **Regla:** Un recordatorio se envía únicamente cuando el administrador pulsa *Enviar recordatorio* el día programado o después; el servicio de correo llama a EmailJS una vez por inscrito y guarda el resultado (enviados y fallidos) en `envios_recordatorio` antes de mostrarlo.
- **Evita:** Prometer envíos automáticos que una app Flutter no puede hacer sola, porque no se despierta sin que alguien la abra, y reenviar un recordatorio que ya salió.

## Diferido

- **Envío automático de recordatorios:** Que los correos salgan solos el día programado, sin que el administrador lo pida, necesita un servidor que se ejecute sin la app abierta. En el MVP el envío es bajo demanda (AD-10).
- **Archivos pesados en Storage:** Afiches, documentos o videos de los eventos. En el MVP Storage solo guarda la foto de perfil de cada miembro.
- **Supabase Edge Functions, Realtime y RLS:** Funciones serverless, sincronización en tiempo real por WebSockets y políticas avanzadas por fila diferidas para mantener la arquitectura ligera. Mientras tanto, AD-09 aísla las organizaciones desde la capa de servicios.
- **Modelos estadísticos avanzados:** Algoritmos nativos en backend (k-NN, forecasting de series temporales, descomposición estacional) aplazados para cuando la plataforma disponga de un volumen representativo de datos reales.
- **Paquetes externos adicionales:** Se difiere la integración de librerías adicionales a `supabase_flutter`, `image_picker` y la de EmailJS hasta acordar su necesidad con el equipo.

## Historial

- 0.4.0 · 2026-12-01 · Entra Supabase Storage para la foto de perfil (RF-17): se agrega al resumen, al stack (`image_picker`), al diagrama y a los servicios, AD-06 dice dónde van los archivos y *Diferido* queda solo con los archivos pesados de los eventos. Auth cubre también el registro (RF-16) y la sesión guardada.
- 0.3.0 · 2026-12-01 · Se unifica en una sola versión sin IA, según la retroalimentación de la entrega 2: sale la API de Gemini del resumen, el diagrama, los servicios, AD-01, AD-02, AD-04, AD-07, AD-08, AD-09 y *Diferido*; AD-05 pasa a ser la regla del recomendador, que arma las sugerencias con el historial de la base de datos. El diagrama nombra las piezas reales (`lib/services` y las tablas). Los recordatorios por correo pasan a enviarse bajo demanda con EmailJS: se agrega al resumen, al stack, al diagrama, a los servicios, a AD-01, AD-02 y AD-04, nueva AD-10, y el envío automático queda en *Diferido* con su razón.
- 0.2.0 · 2026-11-06 · AD-04 reconoce que en el MVP la clave de Gemini va en el build, nueva AD-09 (aislamiento por organización), enlace a `docs/modelo.md` y "ágil" fuera del resumen, según el reporte de la crítica.
- 0.1.0 · 2026-11-06 · Primera versión.
