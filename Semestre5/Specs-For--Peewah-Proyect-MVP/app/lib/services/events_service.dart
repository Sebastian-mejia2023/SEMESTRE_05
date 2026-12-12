import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import 'package:app/models/auth_user.dart';
import 'package:app/models/event.dart';

/// Por qué falló una operación con eventos.
enum EventsError { noAccess, notFound, network, unknown }

/// Error de eventos que las Screens traducen a un texto para el usuario.
class EventsServiceException implements Exception {
  final EventsError error;

  const EventsServiceException(this.error);

  @override
  String toString() => 'EventsServiceException($error)';
}

/// Evento listo para el resumen de F-06, con lo que le falta.
class ConfirmationDetails {
  /// El evento con el día, la hora, el responsable y el plazo que se
  /// encontraron en el evento de origen de cada bloque.
  final Event event;

  /// Posiciones en `event.schedule` de las actividades que no tienen pareja
  /// en el evento de origen: hay que pedir su día y su hora.
  final Set<int> missingActivities;

  /// Posiciones en `event.tasks` de las tareas que no tienen pareja: hay que
  /// pedir cuántos días antes vencen.
  final Set<int> missingTasks;

  const ConfirmationDetails({
    required this.event,
    required this.missingActivities,
    required this.missingTasks,
  });

  /// Sin evento de origen, todo lo que no tenga hora se pide, y todas las
  /// tareas también.
  factory ConfirmationDetails.allMissing(Event event) {
    return ConfirmationDetails(
      event: event,
      missingActivities: {
        for (final (index, activity) in event.schedule.indexed)
          if (!activity.hasTime) index,
      },
      missingTasks: {for (var i = 0; i < event.tasks.length; i++) i},
    );
  }
}

/// Única pieza que lee, edita y elimina eventos en Supabase (F-02, F-07).
class EventsService {
  final SupabaseClient _client;

  EventsService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  static const eventColumns =
      'id, organization_id, name, modality, estimated_size, event_date, status, '
      'base_event_id, '
      'categories(name), '
      'registrations(count), '
      'form_fields(name, is_required, sort_order), '
      'activities(name, relative_day, activity_time), '
      'tasks(name, days_before_due, responsible_id, members(name)), '
      'recommendations(id, '
      'recommendation_blocks(id, type, suggested_content, decision, final_content, '
      'block_origins(events(name))), '
      'suggested_dates(id, type, suggested_days_before, decision, final_days_before))';

  Future<List<Event>> fetchEvents(AuthUser user) async {
    try {
      final rows = await _client
          .from('events')
          .select(eventColumns)
          .eq('organization_id', user.organizationId)
          .eq('status', 'configured')
          .eq('is_typical', false)
          .order('event_date', ascending: false);
      return (await _withBaseNames(rows)).map(Event.fromMap).toList();
    } catch (e) {
      throw _translate(e);
    }
  }

  Future<Event> fetchEvent(String eventId, AuthUser user) async {
    Map<String, dynamic>? row;
    try {
      row = await _client
          .from('events')
          .select(eventColumns)
          .eq('id', eventId)
          .maybeSingle();
      if (row != null) row = (await _withBaseNames([row])).first;
    } catch (e) {
      throw _translate(e);
    }
    if (row == null) throw const EventsServiceException(EventsError.notFound);
    final event = Event.fromMap(row);
    if (event.organizationId != user.organizationId) {
      throw const EventsServiceException(EventsError.noAccess);
    }
    return event;
  }

  /// Guarda el evento del paso 1 con estado `configuring` (F-03) y lo
  /// devuelve con su id real.
  Future<Event> createEvent(AuthUser user, EventDraft draft) async {
    if (!user.isAdmin) {
      throw const EventsServiceException(EventsError.noAccess);
    }
    try {
      final categoryId = await _categoryId(draft.category);
      final row = await _client
          .from('events')
          .insert({
            'organization_id': user.organizationId,
            'category_id': categoryId,
            'base_event_id': draft.baseEventId,
            'name': draft.name,
            'modality': EventCodes.modalityValue(draft.modality),
            'estimated_size': draft.estimatedAttendees,
            'event_date': _dateValue(draft.date),
            'status': 'configuring',
            'is_typical': false,
            'created_by': user.id,
          })
          .select(eventColumns)
          .single();
      return Event.fromMap((await _withBaseNames([row])).first);
    } on EventsServiceException {
      rethrow;
    } catch (e) {
      throw _translate(e);
    }
  }

  /// Agrega a cada fila el nombre de su evento base. Se consulta aparte
  /// porque una relación de la tabla consigo misma, dentro del `select`,
  /// llega como lista y no como el evento padre.
  Future<List<Map<String, dynamic>>> _withBaseNames(
    List<Map<String, dynamic>> rows,
  ) async {
    final ids = {
      for (final row in rows)
        if (row['base_event_id'] is String) row['base_event_id'] as String,
    };
    if (ids.isEmpty) return rows;
    final bases = await _client
        .from('events')
        .select('id, name')
        .inFilter('id', ids.toList());
    final names = {
      for (final base in bases) base['id'] as String: base['name'] as String,
    };
    return [
      for (final row in rows)
        {
          ...row,
          'base_event': names[row['base_event_id']] == null
              ? null
              : {'name': names[row['base_event_id']]},
        },
    ];
  }

  Future<String> _categoryId(EventCategory category) async {
    final categories = await _client.from('categories').select('id, name');
    final match = categories.firstWhere(
      (c) => EventCodes.category(c['name'] as String?) == category,
      orElse: () => throw const EventsServiceException(EventsError.notFound),
    );
    return match['id'] as String;
  }

  Future<Event> updateEvent(AuthUser user, Event event) async {
    if (!user.isAdmin || event.organizationId != user.organizationId) {
      throw const EventsServiceException(EventsError.noAccess);
    }
    try {
      final categories = await _client.from('categories').select('id, name');
      final category = categories.firstWhere(
        (c) => EventCodes.category(c['name'] as String?) == event.category,
        orElse: () => throw const EventsServiceException(EventsError.notFound),
      );
      final updated = await _client
          .from('events')
          .update({
            'name': event.name,
            'category_id': category['id'],
            'base_event_id': event.baseEventId,
            'modality': EventCodes.modalityValue(event.modality),
            'estimated_size': event.estimatedAttendees,
            'event_date': _dateValue(event.date),
          })
          .eq('id', event.id)
          .eq('organization_id', user.organizationId)
          .select('id');
      if (updated.isEmpty) {
        throw const EventsServiceException(EventsError.notFound);
      }
      return event;
    } on EventsServiceException {
      rethrow;
    } catch (e) {
      throw _translate(e);
    }
  }

  /// Borra un evento que se quedó en configuración porque la persona salió
  /// del asistente sin confirmar (F-06 A2). Solo borra eventos de su
  /// organización que siguen en `configuring`; la recomendación, sus bloques
  /// y sus fechas se borran en cascada.
  Future<void> discardEvent(AuthUser user, String eventId) async {
    if (!user.isAdmin) {
      throw const EventsServiceException(EventsError.noAccess);
    }
    try {
      await _client
          .from('events')
          .delete()
          .eq('id', eventId)
          .eq('organization_id', user.organizationId)
          .eq('status', 'configuring');
    } catch (e) {
      throw _translate(e);
    }
  }

  /// Completa el día y la hora de cada actividad, y el plazo y el
  /// responsable de cada tarea, con las filas reales del evento del que
  /// salió cada bloque (opción A de TS-06). Los bloques guardan solo el
  /// texto, así que se busca por nombre. Lo que no tenga pareja queda en
  /// `missingActivities` y `missingTasks` para pedirlo en el resumen.
  Future<ConfirmationDetails> completeDetails(AuthUser user, Event event) async {
    if (!user.isAdmin || event.organizationId != user.organizationId) {
      throw const EventsServiceException(EventsError.noAccess);
    }
    final recommendationId = event.recommendation.id;
    if (recommendationId == null) return ConfirmationDetails.allMissing(event);
    try {
      // El evento se busca filtrando por la organización del usuario (AD-09).
      final own = await _client
          .from('events')
          .select('id')
          .eq('id', event.id)
          .eq('organization_id', user.organizationId)
          .maybeSingle();
      if (own == null) {
        throw const EventsServiceException(EventsError.notFound);
      }

      final blocks = await _client
          .from('recommendation_blocks')
          .select(
            'type, block_origins(events(organization_id, event_date, created_at, '
            'activities(name, relative_day, activity_time), '
            'tasks(name, days_before_due, responsible_id, members(name))))',
          )
          .eq('recommendation_id', recommendationId);

      final scheduleOrigin = _contentOrigin(blocks, 'schedule');
      final tasksOrigin = _contentOrigin(blocks, 'tasks');

      final activitiesByName = {
        for (final row in EventCodes.rows(scheduleOrigin?['activities']))
          _key(row['name'] as String): ScheduleActivity.fromMap(row),
      };
      // El responsable solo se copia si es de la organización del usuario;
      // el evento típico no tiene organización ni responsables.
      final sameOrganization =
          tasksOrigin?['organization_id'] == user.organizationId;
      final tasksByName = {
        for (final row in EventCodes.rows(tasksOrigin?['tasks']))
          _key(row['name'] as String): EventTask.fromMap(row),
      };

      final missingActivities = <int>{};
      final schedule = <ScheduleActivity>[];
      for (final (index, activity) in event.schedule.indexed) {
        final match = activitiesByName[_key(activity.name)];
        if (match != null && match.hasTime) {
          schedule.add(
            ScheduleActivity(
              name: activity.name,
              dayRelative: match.dayRelative,
              time: match.time,
            ),
          );
        } else {
          schedule.add(activity);
          if (!activity.hasTime) missingActivities.add(index);
        }
      }

      final missingTasks = <int>{};
      final tasks = <EventTask>[];
      for (final (index, task) in event.tasks.indexed) {
        final match = tasksByName[_key(task.name)];
        if (match != null) {
          tasks.add(
            EventTask(
              name: task.name,
              responsible: sameOrganization
                  ? match.responsible
                  : 'Sin responsable',
              responsibleId: sameOrganization ? match.responsibleId : null,
              daysBeforeDue: match.daysBeforeDue,
            ),
          );
        } else {
          tasks.add(task);
          missingTasks.add(index);
        }
      }

      return ConfirmationDetails(
        event: event.copyWith(schedule: schedule, tasks: tasks),
        missingActivities: missingActivities,
        missingTasks: missingTasks,
      );
    } on EventsServiceException {
      rethrow;
    } catch (e) {
      throw _translate(e);
    }
  }

  /// Guarda la configuración decidida y deja el evento configurado (F-06).
  /// Primero borra las filas que el evento ya tenga, así un reintento tras
  /// una falla a medias no duplica nada. El estado se cambia de último: si
  /// algo falla antes, el evento sigue en `configuring` y no sale en la
  /// lista.
  Future<Event> confirmEvent(AuthUser user, Event event) async {
    if (!user.isAdmin || event.organizationId != user.organizationId) {
      throw const EventsServiceException(EventsError.noAccess);
    }
    try {
      final own = await _client
          .from('events')
          .select('status')
          .eq('id', event.id)
          .eq('organization_id', user.organizationId)
          .maybeSingle();
      if (own == null) {
        throw const EventsServiceException(EventsError.notFound);
      }
      // Si ya quedó configurado (por ejemplo, la red falló justo después de
      // guardarlo), un reintento no vuelve a escribir: devuelve el evento.
      if (own['status'] == 'configured') return await _savedEvent(event, user);

      for (final table in const ['form_fields', 'activities', 'tasks']) {
        await _client.from(table).delete().eq('event_id', event.id);
      }

      if (event.registrationFields.isNotEmpty) {
        await _client.from('form_fields').insert([
          for (final (index, field) in event.registrationFields.indexed)
            {
              'event_id': event.id,
              'name': field.name,
              'is_required': field.required,
              'sort_order': index,
            },
        ]);
      }
      if (event.schedule.isNotEmpty) {
        await _client.from('activities').insert([
          for (final activity in event.schedule)
            {
              'event_id': event.id,
              'name': activity.name,
              'relative_day': activity.dayRelative,
              'activity_time': activity.time,
            },
        ]);
      }
      if (event.tasks.isNotEmpty) {
        await _client.from('tasks').insert([
          for (final task in event.tasks)
            {
              'event_id': event.id,
              'name': task.name,
              'responsible_id': task.responsibleId,
              'days_before_due': task.daysBeforeDue,
            },
        ]);
      }

      final updated = await _client
          .from('events')
          .update({'status': 'configured'})
          .eq('id', event.id)
          .eq('organization_id', user.organizationId)
          .eq('status', 'configuring')
          .select('id');
      if (updated.isEmpty) {
        throw const EventsServiceException(EventsError.notFound);
      }
    } on EventsServiceException {
      rethrow;
    } catch (e) {
      throw _translate(e);
    }
    return _savedEvent(event, user);
  }

  /// Lee el evento recién confirmado. Si la lectura falla, el evento ya
  /// quedó guardado, así que se devuelve el que se mandó, como configurado.
  Future<Event> _savedEvent(Event event, AuthUser user) async {
    try {
      return await fetchEvent(event.id, user);
    } catch (_) {
      return event.copyWith(status: EventStatus.configurado);
    }
  }

  /// Evento del que salió el contenido de un bloque: entre sus orígenes, el
  /// de fecha más reciente (el típico no tiene fecha y queda de último). Si
  /// el origen tiene dos actividades o tareas con el mismo nombre, se usa la
  /// última.
  Map<String, dynamic>? _contentOrigin(
    List<Map<String, dynamic>> blocks,
    String type,
  ) {
    final block = blocks.where((b) => b['type'] == type).firstOrNull;
    if (block == null) return null;
    final origins = [
      for (final origin in EventCodes.rows(block['block_origins']))
        ...EventCodes.rows(origin['events']),
    ]..sort((a, b) {
        // Del más reciente al más antiguo; si empatan en fecha, el creado
        // después, como en RecommendationsService._similarEvents.
        final byDate = '${b['event_date'] ?? ''}'.compareTo(
          '${a['event_date'] ?? ''}',
        );
        if (byDate != 0) return byDate;
        return '${b['created_at'] ?? ''}'.compareTo('${a['created_at'] ?? ''}');
      });
    return origins.firstOrNull;
  }

  /// Nombre normalizado para buscar una actividad o tarea por nombre.
  String _key(String name) => name.trim().toLowerCase();

  Future<void> deleteEvent(String eventId) async {
    try {
      await _client.from('events').delete().eq('id', eventId);
    } catch (e) {
      throw _translate(e);
    }
  }

  String _dateValue(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  EventsServiceException _translate(Object error) {
    if (error is EventsServiceException) return error;
    if (error is PostgrestException) {
      return const EventsServiceException(EventsError.unknown);
    }
    return const EventsServiceException(EventsError.network);
  }
}
