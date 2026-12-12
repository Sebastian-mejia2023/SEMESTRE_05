---
id: TS-05
titulo: Fechas sugeridas
version: 0.2.0
fecha: 2026-12-02
estado: implementada
funcional: F-05 0.2.2
---

# TS-05 · Fechas sugeridas

## Resumen

El paso 3 del asistente deja de usar `suggestDates` y el `history` en memoria. Un servicio nuevo, `SuggestedDatesService`, toma las fechas del evento similar más reciente de Supabase (mismo criterio de F-04) o, si no hay, las del evento típico de la categoría. Las guarda en `suggested_dates` como `pending`, ligadas a la recomendación del evento, antes de mostrarlas (AD-07). Cada aceptar, editar o rechazar se guarda igual que los bloques de F-04: una decisión a la vez, y si falla vuelve a como estaba.

## Preparación en Supabase

- Volver a correr el `supabase/seed.sql` actualizado en T-22. Agrega al evento típico de cada categoría una recomendación con sus `suggested_dates`: apertura a 30 días y recordatorios a 14, 7 y 1 día, todas `accepted`. Son los mismos valores que hoy están escritos en `typicalRecommendation`. Así la curva típica sale de la base y no del código (AD-08). El seed sigue sin duplicar filas.
- Ninguna migración nueva: `suggested_dates` ya existe en la migración inicial.

## Piezas

- `lib/models/event.dart` · **cambia** · modelo. `SuggestedDate.id` (fila de `suggested_dates`, nulo en datos simulados), leído en `fromMap` y conservado en `copyWith`. `EventsService.eventColumns` pide `suggested_dates(id, …)`. (T-22)
- `lib/services/suggested_dates_service.dart` · **nueva** · servicio. (T-22, T-23)
  - `suggest(Event event, AuthUser user) → Future<DateSuggestions>`:
    1. Rechaza con `noAccess` a quien no es administrador y con `notFound` el evento que no es de su organización o que no tiene recomendación (`recommendations.event_id = event.id`, AD-09).
    2. Busca la fuente: el evento `configured`, `is_typical = false`, de la organización, de la misma categoría y modalidad, distinto del actual, con fecha más reciente (desempate por `created_at`), que tenga una apertura no rechazada en `suggested_dates`. Si no hay, el evento típico de la categoría (`usesTypicalCurve = true`). Si tampoco hay, `noSuggestions = true` y la lista va vacía.
    3. Toma de la fuente los días finales (`final_days_before`, o `suggested_days_before` si no tiene) de la apertura y de cada recordatorio no rechazado.
    4. Si `fecha del evento − días de apertura` cae antes de hoy, la apertura sugerida pasa a los días que faltan hasta el evento (abrir hoy) y `openingAdjustedToToday = true`. Los recordatorios que quedarían antes de esa apertura no se sugieren.
    5. Si la recomendación ya tiene `suggested_dates`, las devuelve sin insertar otras: volver al paso 3 o reintentar no duplica. La fuente se busca igual para saber si se muestra el aviso de curva típica.
    6. Si no tiene, inserta la apertura y los recordatorios con `decision = 'pending'` y devuelve las filas con su id.
    - Cuando F-04 regenera la recomendación (cambió el tipo o la modalidad), sus `suggested_dates` se borran en cascada y este método las arma de nuevo. Si solo cambió la fecha del evento, las filas siguen sirviendo: guardan días antes del evento, no fechas.
  - `saveDecision(SuggestedDate date, AuthUser user) → Future<void>`: la fecha ya trae la decisión aplicada. Comprueba que la fila sea de un evento de la organización del usuario (`suggested_dates → recommendations → events`, AD-09) y guarda `decision` y `final_days_before` (nulo si está rechazada). Lanza `notFound` si no actualizó ninguna fila.
  - Los errores salen como `SuggestedDatesServiceException` con `noAccess`, `notFound`, `network` y `unknown`, como en `RecommendationsService`.
  - `DateSuggestions` (fechas, `usesTypicalCurve`, `openingAdjustedToToday`, `noSuggestions`) vive en este archivo y reemplaza la clase de `mock_recommendations.dart`.
- `supabase/seed.sql` · **cambia** · recomendación y fechas del evento típico de cada categoría. (T-22)
- `lib/screens/temporality_screen.dart` · **cambia** · Screen. Recibe `SuggestedDatesService? service` (si no llega, usa el real) y `EventsService? eventsService`, que solo pasa al paso de confirmación. Salen `history`, `delay` y `simulatedNow`. Carga con `suggest` y guarda cada decisión con `saveDecision`. (T-24)
- `lib/pages/temporality_page.dart` · **cambia** · Page. Recibe `errorMessage`, `saveError`, `noSuggestions` y `onRetry` y los dibuja. El aviso pasa a "Fechas basadas en la curva típica de la categoría <tipo>". (T-24)
- `lib/screens/recommendation_screen.dart` · **cambia (solo cableado)** · deja de pasar `history` a `TemporalityScreen`. No cambia nada de F-04. Hay que avisarle a Juan. (T-24)
- `lib/screens/events_screen.dart`, `lib/screens/event_detail_screen.dart`, `lib/screens/new_event_screen.dart` y `lib/screens/recommendation_screen.dart` · **cambian (solo cableado)** · reciben un `SuggestedDatesService?` opcional y lo pasan hasta el paso 3, igual que `recommendationsService`. `RecommendationScreen` también recibe el `EventsService?` de `NewEventScreen` para la confirmación (TS-06). Así las pruebas del flujo completo usan servicios falsos. (T-24)
- `lib/data/mock_recommendations.dart` · **se borra**: ya solo tenía `suggestDates`. (T-24)
- `docs/specs/F-05-fechas-sugeridas.md` · **cambia** · A1 y CA-5 dicen "de la categoría <tipo>". Versión 0.2.1. (T-24)
- `test/helpers/fake_suggested_dates_service.dart` · **nueva** · servicio falso en memoria, como `fake_recommendations_service.dart`. (T-25)
- `test/features/events/temporality_and_confirmation_test.dart` · **cambia** · las pruebas de F-05 usan el servicio falso y el texto nuevo. (T-25)
- `test/features/events/recommendation_test.dart` y `test/features/events/crud_events_flow_test.dart` · **cambian** · pasan el servicio de fechas falso, porque llegan hasta el paso 3. (T-25)

## Estado

- `_TemporalityScreenState`: `_loading`, `_loadError`, `_saveError`, `_noSuggestions`, `_usesTypicalCurve`, `_openingAdjustedToToday`, `_openingDate`, `_reminders`, `_openingError`, `_reminderError` y `_pendingSaves`.
- `_loadDates()` pone `_loading` con `setState`, espera `suggest` y, con `if (!mounted) return;`, reparte las fechas en apertura y recordatorios o muestra el error.
- `_updateDate(SuggestedDate before, SuggestedDate changed)` hace lo mismo que `_updateBlock` de F-04: aplica el cambio en pantalla, sube `_pendingSaves`, espera `saveDecision` y, si falla, devuelve solo esa fecha a como estaba y pone `_saveError`. Mientras `_pendingSaves > 0` los botones no hacen nada y "Siguiente" muestra "Espera a que se guarde la decisión".
- Rechazar la apertura abre el diálogo de días a mano. Si la persona escribe un número, se guarda una sola vez como `edited` con esos días. Si cancela, se guarda como `rejected` y "Siguiente" muestra "Escribe cuándo abrir las inscripciones" (CA-7).
- Validaciones antes de guardar una edición: la apertura debe ser al menos 1 día antes del evento y no antes de hoy ("La apertura debe ser antes del evento" / "La apertura no puede ser antes de hoy"). Un recordatorio debe estar entre la apertura y el evento ("El recordatorio debe ser antes del evento" si son 0 días o menos, CA-3; "El recordatorio debe ser después de la apertura" si son más días que la apertura). Un valor que no pasa no se guarda.
- Sin sugerencias (`noSuggestions`): la página muestra "No hay fechas sugeridas" y la apertura se escribe a mano con el mismo diálogo. Para tener una fila donde guardarla, `suggest` inserta en ese caso una apertura `pending` con 0 días sugeridos que la persona debe editar.
- "Siguiente" arma el evento con las fechas en `recommendation.dates` y abre `ConfirmEventScreen` como hoy.

## Datos

- `suggested_dates`: `recommendation_id`, `type` (`opening`, `reminder`), `suggested_days_before` (≥ 0), `decision` (`pending`, `accepted`, `edited`, `rejected`), `final_days_before` (≥ 0, nulo si está rechazada o pendiente).
- Búsqueda de la fuente: `events` con `recommendations(suggested_dates(type, suggested_days_before, decision, final_days_before))`, filtrados como en `RecommendationsService._similarEvents`. Una sola consulta, que con el tamaño del MVP basta.
- No se calcula la curva desde `registrations`: el seed crea las inscripciones con `registered_at = now()`, así que su curva no dice nada. Se reutilizan las fechas que ya decidió el evento similar más reciente, igual que F-04 reutiliza sus bloques. Ver *Preguntas abiertas*.

## Paquetes y plataformas

- Ninguno.

## Errores

- Cargando: "Calculando fechas…".
- Error al cargar: "No se pudieron calcular las fechas" y el botón "Reintentar" (CA-8).
- Vacío: "No hay fechas sugeridas" y la apertura se escribe a mano.
- Error al guardar una decisión: "No se pudo guardar la decisión. Inténtalo de nuevo" y esa fecha vuelve a como estaba.
- Mientras se guarda: los botones no hacen nada y "Siguiente" dice "Espera a que se guarde la decisión".

## Tareas

- **T-22** `SuggestedDate.id`, seed de fechas típicas y `SuggestedDatesService.suggest`, con búsqueda de la fuente, curva típica, ajuste a hoy y guardado `pending`. · CA-1, CA-2, CA-5, CA-6, CA-8 · depende de: T-18
  - Prueba: `flutter analyze` sin errores. T-24 lo prueba en la app.
- **T-23** `SuggestedDatesService.saveDecision`. · CA-3, CA-4, CA-7 · depende de: T-22
  - Prueba: `flutter analyze` sin errores. T-24 lo prueba en la app.
- **T-24** `TemporalityScreen` y `TemporalityPage` cargan desde el servicio, con carga, vacío, error, reintento y aviso "de la categoría"; cada decisión se guarda y valida; sale `mock_recommendations.dart` y el `history` del paso 3; texto de F-05. · CA-1 a CA-8 · depende de: T-23
  - Prueba: crea un congreso presencial (hay historial) y en el paso 3 ves la apertura y los recordatorios del congreso 2025. Revisa `suggested_dates` en Supabase: quedan filas `pending`. Acepta, edita y rechaza y mira que cambien. Con un taller presencial (sin historial) ves "Fechas basadas en la curva típica de la categoría Taller". Con un evento dentro de 5 días ves el aviso de abrir hoy. Sin internet ves el error y "Reintentar". Volver al paso 2 y entrar otra vez no duplica filas.
- **T-25** Pruebas de F-05 con un servicio falso. · CA-1 a CA-8 · depende de: T-24
  - Prueba: `flutter test` pasa.

## Preguntas abiertas

- F-05 habla de la "curva de inscripciones", pero el seed no tiene fechas de inscripción realistas. Por ahora se reutilizan las fechas decididas del evento similar más reciente. Calcular la apertura desde la curva real necesita fechas de inscripción de verdad en el seed.
- Del estándar de código quedan pendientes, porque tocan F-03 y F-04 o todo el asistente (se habla con Juan antes de cambiarlos): `onEventCreated` es `ValueChanged<Event>` en todas las pantallas del asistente, el asistente abre sus pasos con `MaterialPageRoute` y no con rutas nombradas, y ningún modelo del proyecto tiene `toMap`.
- ¿Cuántos recordatorios como máximo? (viene de F-05). Por ahora, los que tenga la fuente.

## Historial

- 0.2.0 · 2026-12-02 · Tras la crítica: no se avanza con fechas pendientes ("Decide qué haces con la apertura y cada recordatorio"); un evento para hoy abre hoy mismo; si la persona acerca la fecha del evento, la apertura pendiente se reajusta a hoy al volver al paso 3; "Salir sin guardar" también en el paso 3 (llama a `EventsService.discardEvent`, TS-06); aviso "Escribe un número de días"; el cálculo de días sale a `SuggestedDatesService.planDates` (con sus pruebas); la fuente se filtra por la organización del usuario; imports `package:` y `void Function()` en `temporality_page.dart`.
- 0.1.0 · 2026-12-02 · Primera versión.
