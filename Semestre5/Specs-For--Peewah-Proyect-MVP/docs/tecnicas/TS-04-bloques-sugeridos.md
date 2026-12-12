---
id: TS-04
titulo: Bloques sugeridos
version: 0.2.0
fecha: 2026-12-02
estado: implementada
funcional: F-04 0.3.1
---

# TS-04 · Bloques sugeridos

## Resumen

El paso 2 del asistente deja de usar `suggestBlocks` y `typicalRecommendation`. `RecommendationsService.generate` busca en Supabase los eventos similares de la organización (misma categoría y misma modalidad), toma los tres bloques del más reciente y los guarda como `pending` antes de mostrarlos (AD-07). Si no hay eventos similares, usa la configuración típica de la categoría y la pantalla lo avisa. Cada aceptar, editar o rechazar se guarda en Supabase.

## Preparación en Supabase

- Un evento típico por categoría: `is_typical = true`, `organization_id` nulo, con sus filas en `form_fields`, `activities` y `tasks`. Los carga el `supabase/seed.sql`.
- Para probar el camino normal, al menos un evento `configured` de la organización de prueba con su recomendación y bloques decididos.
- Todo esto lo carga el `supabase/seed.sql`. El historial de ejemplo se agrega a la primera organización que exista, así que el seed se corre después de registrarse en la app.
- Ninguna migración nueva.

## Piezas

- `lib/services/recommendations_service.dart` · **nueva** · servicio. (T-18, T-19)
  - `generate(Event event, AuthUser user, {bool regenerate = false}) → Future<RecommendationSuggestions>`: si el evento no es de la organización del usuario lanza `notFound` (AD-09).
    1. Con `regenerate`, borra la recomendación del evento (sus bloques y orígenes se borran en cascada) y sigue. Sin él, si el evento ya tiene `recommendations`, la devuelve (`event_id` es único), así reintentar o volver no duplica.
    2. Busca eventos `configured` de la organización, de la misma categoría y modalidad, distintos del actual, del más reciente al más antiguo.
    3. Arma siempre los tres bloques. El contenido de cada uno sale del evento similar más reciente que lo usó (`final_content` si el bloque se aceptó o editó, si no `suggested_content`; un bloque rechazado no cuenta). Como origen se anotan todos los similares que lo usaron.
    4. Si ningún similar usó un bloque, sale del evento típico de la categoría. Si tampoco hay típico, el bloque queda en blanco.
    5. `usesTypicalConfiguration` es verdadero cuando todos los bloques con origen vienen del evento típico, y `noSuggestions` cuando ningún bloque tiene origen.
    6. Inserta `recommendations`, los tres `recommendation_blocks` en `pending` y los `block_origins`, y devuelve el resultado.
  - `saveDecision(RecommendationBlock block, AuthUser user) → Future<void>`: el bloque ya trae la decisión aplicada; guarda `decision`, `final_content`, `decided_by` (el miembro) y `decided_at`, y lanza `notFound` si no actualizó ninguna fila. Los bloques que se leen de vuelta se ordenan por tipo.
  - Los errores salen como `RecommendationsServiceException` con `network`, `notFound` y `unknown`.
- `lib/models/event.dart` · **cambia** · `RecommendationBlock.id` y `EventRecommendation.id` (las filas de Supabase). `Event.baseEventId` y `EventDraft` se agregaron en T-15. `RecommendationSuggestions` (la recomendación, si es configuración típica y si no hay sugerencias) vive en `recommendations_service.dart`. (T-18)
- `lib/screens/recommendation_screen.dart` · **cambia** · Screen. Dueña de los bloques, de la carga y del error; carga con `generate`, guarda cada decisión con `saveDecision`. Salen `searchDelay` y `suggestBlocks`. `history` ya no sirve para las sugerencias: solo se pasa al paso 3, que todavía calcula sus fechas con él. (T-20)
- `lib/pages/recommendation_page.dart` · **cambia** · Page. Recibe `errorMessage`, `saveError`, `noSuggestions` y `onRetry` y los dibuja. (T-20)

## Estado

- `_RecommendationScreenState`: `_loading`, `_loadError`, `_saveError`, `_recommendationId`, `_usesTypicalConfiguration`, `_noSuggestions`, `_blocks`, `_showMissingDecisions` y `_pendingSaves`. Se guarda una decisión a la vez: mientras `_pendingSaves > 0` los botones de los bloques no hacen nada y "Siguiente" muestra "Espera a que se guarde la decisión". Si falla el guardado, el bloque vuelve a como estaba. Recibe `regenerate` de `NewEventScreen`: solo la primera búsqueda con éxito regenera. `_loadSuggestions()` los cambia con `setState` y `if (!mounted) return;` después de cada `await`.
- Cuando el contenido de un bloque es editado, `EditBlockScreen` devuelve la lista de textos por `Navigator.pop` y la Screen la guarda.

## Datos

- Búsqueda de similares: `events` con `organization_id`, `category_id`, `modality`, `status = 'configured'`, `is_typical = false`, ordenados por `event_date` descendente y, si dos tienen la misma fecha, por `created_at` descendente. Es una sola consulta, que con el tamaño del MVP basta.
- Contenido: `suggested_content` y `final_content` son un arreglo JSON de textos (`EventCodes.itemsValue` / `EventCodes.items`).
- `recommendation_blocks`: `type` (`form`, `schedule`, `tasks`), `decision` (`pending`, `accepted`, `edited`, `rejected`), único por `(recommendation_id, type)`.
- Las fechas sugeridas (`suggested_dates`) las crea F-05, no esta spec.

## Paquetes y plataformas

- Ninguno.

## Errores

- Buscando: "Buscando eventos similares…".
- Sin sugerencias: "No hay sugerencias para este tipo de evento. Llena los bloques a mano." y los tres bloques en blanco, que se pueden aceptar, editar o rechazar.
- Error: "No se pudieron generar las sugerencias" y el botón "Reintentar".
- Aviso de configuración típica: "Tu organización no tiene eventos similares; esta es la configuración típica de la categoría <tipo>".
- Si falla guardar una decisión, el bloque conserva la decisión anterior y se muestra el error.

## Tareas

- **T-18** `RecommendationSuggestions` y `RecommendationsService.generate` con búsqueda de similares, configuración típica y guardado `pending`. · CA-1, CA-2, CA-3, CA-5, CA-8 · depende de: T-15
  - Prueba: `flutter analyze` sin errores; T-20 lo prueba en la app.
- **T-19** `RecommendationsService.saveDecision`. · CA-4, CA-6 · depende de: T-18
  - Prueba: `flutter analyze` sin errores; T-20 lo prueba en la app.
- **T-20** `RecommendationScreen` y `RecommendationPage` cargan desde el servicio, con carga, vacío, error, reintento y aviso típico; cada decisión se guarda; salen `searchDelay` y `suggestBlocks`. · CA-1 a CA-11 · depende de: T-16, T-19
  - Prueba: crea un evento con historial y ves los bloques del evento similar más reciente; con una categoría sin historial ves el aviso típico; acepta, edita y rechaza y revisa `recommendation_blocks` en Supabase; sin internet ves el error y "Reintentar" vuelve a cargar; volver y entrar de nuevo no duplica la recomendación.
- **T-21** Pruebas de F-04 con un servicio falso. · CA-1 a CA-5 y CA-8 a CA-11 (CA-6 depende de F-06 y F-07; CA-7 se mide a mano) · depende de: T-20
  - Prueba: `flutter test` pasa.

## Historial

- 0.2.0 · 2026-12-02 · Tras la crítica (dos rondas): `generate` y `saveDecision` validan administrador y organización contra la base, `_save` borra la recomendación si falla a medias, una decisión a la vez en pantalla, errores distintos para `noAccess` y `notFound`; validación de organización, orden de los bloques, verificación de filas, rollback por bloque y nota sobre cuándo correr el seed.
- 0.1.0 · 2026-12-02 · Primera versión.
