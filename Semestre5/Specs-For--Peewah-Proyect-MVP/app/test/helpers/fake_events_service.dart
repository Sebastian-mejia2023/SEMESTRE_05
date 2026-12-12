import 'package:app/models/auth_user.dart';
import 'package:app/models/event.dart';
import 'package:app/services/events_service.dart';

/// Servicio de eventos en memoria para probar las pantallas sin Supabase.
class FakeEventsService implements EventsService {
  final List<Event> events;

  /// Eventos que el asistente creó con `createEvent`, en orden.
  final List<EventDraft> created = [];

  /// Eventos que el asistente actualizó al volver del paso 2.
  final List<Event> updated = [];

  /// Si es verdadero, `createEvent` y `updateEvent` fallan como sin conexión.
  bool failSave = false;

  /// Si es verdadero, `confirmEvent` falla como sin conexión.
  bool failConfirm = false;

  /// Si es verdadero, `completeDetails` deja sin datos las actividades sin
  /// hora y todas las tareas, como si no tuvieran pareja en el origen. Si es
  /// falso, las completa como si las hubiera encontrado.
  bool leaveDetailsMissing = false;

  /// Eventos que se confirmaron y ids de los que se descartaron (F-06).
  final List<Event> confirmed = [];
  final List<String> discarded = [];

  FakeEventsService(this.events);

  @override
  Future<Event> createEvent(AuthUser user, EventDraft draft) async {
    if (!user.isAdmin) throw const EventsServiceException(EventsError.noAccess);
    if (failSave) throw const EventsServiceException(EventsError.network);
    created.add(draft);
    return Event(
      id: 'new-${created.length}',
      organizationId: user.organizationId,
      name: draft.name,
      category: draft.category,
      modality: draft.modality,
      estimatedAttendees: draft.estimatedAttendees,
      date: draft.date,
      status: EventStatus.enConfiguracion,
      baseEventId: draft.baseEventId,
      registrationFields: const [],
      schedule: const [],
      tasks: const [],
      recommendation: const EventRecommendation(
        blocks: [],
        dates: [],
        simulated: false,
      ),
    );
  }

  @override
  Future<List<Event>> fetchEvents(AuthUser user) async {
    return events.where((e) => e.organizationId == user.organizationId).toList();
  }

  @override
  Future<Event> fetchEvent(String eventId, AuthUser user) async {
    final matches = events.where((e) => e.id == eventId);
    if (matches.isEmpty) {
      throw const EventsServiceException(EventsError.notFound);
    }
    final event = matches.first;
    if (event.organizationId != user.organizationId) {
      throw const EventsServiceException(EventsError.noAccess);
    }
    return event;
  }

  @override
  Future<Event> updateEvent(AuthUser user, Event event) async {
    if (failSave) throw const EventsServiceException(EventsError.network);
    updated.add(event);
    final index = events.indexWhere((e) => e.id == event.id);
    if (index != -1) events[index] = event;
    return event;
  }

  @override
  Future<void> discardEvent(AuthUser user, String eventId) async {
    if (!user.isAdmin) throw const EventsServiceException(EventsError.noAccess);
    discarded.add(eventId);
    events.removeWhere(
      (e) => e.id == eventId && e.status == EventStatus.enConfiguracion,
    );
  }

  @override
  Future<ConfirmationDetails> completeDetails(AuthUser user, Event event) async {
    if (leaveDetailsMissing) return ConfirmationDetails.allMissing(event);
    return ConfirmationDetails(
      event: event.copyWith(
        schedule: [
          for (final activity in event.schedule)
            activity.hasTime
                ? activity
                : ScheduleActivity(
                    name: activity.name,
                    dayRelative: activity.dayRelative,
                    time: '09:00',
                  ),
        ],
      ),
      missingActivities: const {},
      missingTasks: const {},
    );
  }

  @override
  Future<Event> confirmEvent(AuthUser user, Event event) async {
    if (!user.isAdmin) throw const EventsServiceException(EventsError.noAccess);
    if (failConfirm) throw const EventsServiceException(EventsError.network);
    final saved = event.copyWith(status: EventStatus.configurado);
    confirmed.add(saved);
    events
      ..removeWhere((e) => e.id == saved.id)
      ..add(saved);
    return saved;
  }

  @override
  Future<void> deleteEvent(String eventId) async {
    events.removeWhere((e) => e.id == eventId);
  }
}
