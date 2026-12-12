import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import 'package:app/models/auth_user.dart';
import 'package:app/models/event.dart';

/// Por qué falló una operación con las fechas sugeridas.
enum SuggestedDatesError { noAccess, notFound, network, unknown }

/// Error de fechas sugeridas que las Screens traducen a un texto.
class SuggestedDatesServiceException implements Exception {
  final SuggestedDatesError error;

  const SuggestedDatesServiceException(this.error);

  @override
  String toString() => 'SuggestedDatesServiceException($error)';
}

/// Fechas sugeridas del paso 3 y cómo se armaron (F-05).
class DateSuggestions {
  /// La apertura primero y después los recordatorios, del más lejano al
  /// más cercano al evento.
  final List<SuggestedDate> dates;

  /// Verdadero cuando las fechas salieron del evento típico de la categoría.
  final bool usesTypicalCurve;

  /// Verdadero cuando la apertura sugerida caía antes de hoy y se movió a hoy.
  final bool openingAdjustedToToday;

  /// Verdadero cuando no hubo ni eventos similares ni evento típico: llega
  /// solo una apertura en 0 días para escribirla a mano.
  final bool noSuggestions;

  const DateSuggestions({
    required this.dates,
    required this.usesTypicalCurve,
    this.openingAdjustedToToday = false,
    this.noSuggestions = false,
  });
}

/// Única pieza que arma y guarda las fechas sugeridas en Supabase (F-05).
///
/// Usa el mismo criterio de F-04: las fechas salen del evento similar más
/// reciente (misma organización, categoría y modalidad) y, si no hay, del
/// evento típico de la categoría. Se guardan como pendientes antes de
/// mostrarse (AD-07).
class SuggestedDatesService {
  final SupabaseClient _client;

  SuggestedDatesService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  static const _dateColumns =
      'id, type, suggested_days_before, decision, final_days_before';

  /// Devuelve las fechas sugeridas del evento. Si ya estaban guardadas (la
  /// persona volvió al paso 3), devuelve esas mismas sin crear otras.
  /// `now` solo se usa en pruebas para fijar el día de hoy.
  Future<DateSuggestions> suggest(
    Event event,
    AuthUser user, {
    DateTime? now,
  }) async {
    if (!user.isAdmin) {
      throw const SuggestedDatesServiceException(SuggestedDatesError.noAccess);
    }
    try {
      // El evento se busca filtrando por la organización del usuario (AD-09).
      final own = await _client
          .from('events')
          .select('category_id')
          .eq('id', event.id)
          .eq('organization_id', user.organizationId)
          .maybeSingle();
      if (own == null) {
        throw const SuggestedDatesServiceException(
          SuggestedDatesError.notFound,
        );
      }

      // Las fechas cuelgan de la recomendación que creó F-04.
      final recommendation = await _client
          .from('recommendations')
          .select('id, suggested_dates($_dateColumns)')
          .eq('event_id', event.id)
          .maybeSingle();
      if (recommendation == null) {
        throw const SuggestedDatesServiceException(
          SuggestedDatesError.notFound,
        );
      }

      // La fuente se busca siempre, también cuando las fechas ya existen,
      // para saber si hay que mostrar el aviso de curva típica.
      final source = await _source(
        event,
        own['category_id'],
        user.organizationId,
      );
      final today = now ?? DateTime.now();

      final saved = EventCodes.rows(
        recommendation['suggested_dates'],
      ).map(SuggestedDate.fromMap).toList();
      if (saved.isNotEmpty) {
        final dates = await _readjustOpening(saved, event, today);
        final opening = dates
            .where((d) => d.type == SuggestedDateType.apertura)
            .firstOrNull;
        return DateSuggestions(
          dates: _sorted(dates),
          usesTypicalCurve: source?.isTypical ?? false,
          // La única razón para que la apertura guardada sea menor que la de
          // la fuente es que se movió a hoy.
          openingAdjustedToToday:
              source != null &&
              opening != null &&
              opening.daysBeforeSuggested < source.openingDays,
          noSuggestions: source == null,
        );
      }

      final plan = planDates(
        eventDate: event.date,
        sourceOpeningDays: source?.openingDays,
        sourceReminderDays: source?.reminderDays ?? const [],
        now: today,
      );
      final inserted = await _client
          .from('suggested_dates')
          .insert([
            {
              'recommendation_id': recommendation['id'],
              'type': 'opening',
              'suggested_days_before': plan.openingDays,
              'decision': 'pending',
            },
            for (final days in plan.reminderDays)
              {
                'recommendation_id': recommendation['id'],
                'type': 'reminder',
                'suggested_days_before': days,
                'decision': 'pending',
              },
          ])
          .select(_dateColumns);

      return DateSuggestions(
        dates: _sorted(inserted.map(SuggestedDate.fromMap).toList()),
        usesTypicalCurve: source?.isTypical ?? false,
        openingAdjustedToToday: plan.adjusted,
        noSuggestions: source == null,
      );
    } catch (e) {
      throw _translate(e);
    }
  }

  /// Guarda la decisión de una fecha. La fecha ya trae la decisión aplicada.
  Future<void> saveDecision(SuggestedDate date, AuthUser user) async {
    final id = date.id;
    if (id == null) {
      throw const SuggestedDatesServiceException(SuggestedDatesError.notFound);
    }
    if (!user.isAdmin) {
      throw const SuggestedDatesServiceException(SuggestedDatesError.noAccess);
    }
    try {
      // Antes de escribir se comprueba que la fecha sea de un evento de la
      // organización del usuario (AD-09).
      final owned = await _client
          .from('suggested_dates')
          .select('id, recommendations!inner(events!inner(organization_id))')
          .eq('id', id)
          .eq('recommendations.events.organization_id', user.organizationId)
          .maybeSingle();
      if (owned == null) {
        throw const SuggestedDatesServiceException(
          SuggestedDatesError.notFound,
        );
      }
      final keepsDays =
          date.decision == RecommendationDecision.aceptado ||
          date.decision == RecommendationDecision.editado;
      final updated = await _client
          .from('suggested_dates')
          .update({
            'decision': EventCodes.decisionValue(date.decision),
            'final_days_before': keepsDays ? date.daysBeforeFinal : null,
          })
          .eq('id', id)
          .select('id');
      if (updated.isEmpty) {
        throw const SuggestedDatesServiceException(
          SuggestedDatesError.notFound,
        );
      }
    } catch (e) {
      throw _translate(e);
    }
  }

  /// Si la persona volvió al paso 1 y acercó la fecha del evento, una
  /// apertura que sigue pendiente puede caer ahora antes de hoy: se mueve a
  /// hoy y se guarda (F-05 A4). Una apertura ya decidida no se toca.
  Future<List<SuggestedDate>> _readjustOpening(
    List<SuggestedDate> saved,
    Event event,
    DateTime now,
  ) async {
    final opening = saved
        .where((d) => d.type == SuggestedDateType.apertura)
        .firstOrNull;
    if (opening == null ||
        opening.id == null ||
        opening.decision != RecommendationDecision.pendiente) {
      return saved;
    }
    final daysToEvent = _daysToEvent(event.date, now);
    final limit = daysToEvent < 0 ? 0 : daysToEvent;
    if (opening.daysBeforeSuggested <= limit) return saved;

    await _client
        .from('suggested_dates')
        .update({'suggested_days_before': limit})
        .eq('id', opening.id!);
    final adjusted = opening.copyWith(daysBeforeSuggested: limit);
    return [
      for (final date in saved) identical(date, opening) ? adjusted : date,
    ];
  }

  /// Calcula los días de la apertura y de los recordatorios a partir de los
  /// de la fuente. Si la apertura cae antes de hoy, se mueve a hoy, y los
  /// recordatorios que quedarían antes de la apertura no se sugieren. Sin
  /// fuente (`sourceOpeningDays` nulo), una apertura en 0 días que la
  /// persona debe editar. No habla con Supabase, así que se puede probar.
  static DatePlan planDates({
    required DateTime eventDate,
    required int? sourceOpeningDays,
    required List<int> sourceReminderDays,
    required DateTime now,
  }) {
    if (sourceOpeningDays == null) {
      return const DatePlan(openingDays: 0, reminderDays: [], adjusted: false);
    }
    final daysToEvent = _daysToEvent(eventDate, now);
    var openingDays = sourceOpeningDays;
    var adjusted = false;
    if (openingDays > daysToEvent) {
      openingDays = daysToEvent < 0 ? 0 : daysToEvent;
      adjusted = true;
    }
    return DatePlan(
      openingDays: openingDays,
      reminderDays: [
        for (final days in sourceReminderDays)
          if (days > 0 && days < openingDays) days,
      ],
      adjusted: adjusted,
    );
  }

  /// Días entre hoy y el evento, contando solo la fecha.
  static int _daysToEvent(DateTime eventDate, DateTime now) {
    final today = DateTime.utc(now.year, now.month, now.day);
    final eventDay = DateTime.utc(
      eventDate.year,
      eventDate.month,
      eventDate.day,
    );
    return eventDay.difference(today).inDays;
  }

  /// Evento del que salen las fechas: el similar más reciente de la
  /// organización del usuario con una apertura no rechazada o, si no hay,
  /// el típico de la categoría.
  Future<_DateSource?> _source(
    Event event,
    Object? categoryId,
    String organizationId,
  ) async {
    const columns =
        'id, recommendations(suggested_dates('
        'type, suggested_days_before, decision, final_days_before))';
    final category = categoryId as Object;

    final similar = await _client
        .from('events')
        .select(columns)
        .eq('organization_id', organizationId)
        .eq('category_id', category)
        .eq('modality', EventCodes.modalityValue(event.modality))
        .eq('status', 'configured')
        .eq('is_typical', false)
        .neq('id', event.id)
        .order('event_date', ascending: false)
        .order('created_at', ascending: false);
    for (final row in similar) {
      final source = _DateSource.fromRow(row, isTypical: false);
      if (source != null) return source;
    }

    final typical = await _client
        .from('events')
        .select(columns)
        .eq('category_id', category)
        .eq('is_typical', true)
        .maybeSingle();
    return typical == null ? null : _DateSource.fromRow(typical, isTypical: true);
  }

  List<SuggestedDate> _sorted(List<SuggestedDate> dates) {
    return [...dates]..sort((a, b) {
      if (a.type != b.type) {
        return a.type == SuggestedDateType.apertura ? -1 : 1;
      }
      return b.daysBeforeSuggested.compareTo(a.daysBeforeSuggested);
    });
  }

  SuggestedDatesServiceException _translate(Object error) {
    if (error is SuggestedDatesServiceException) return error;
    if (error is PostgrestException) {
      return const SuggestedDatesServiceException(SuggestedDatesError.unknown);
    }
    return const SuggestedDatesServiceException(SuggestedDatesError.network);
  }
}

/// Fechas que dejó decididas un evento anterior (o el típico).
class _DateSource {
  final bool isTypical;
  final int openingDays;
  final List<int> reminderDays;

  const _DateSource({
    required this.isTypical,
    required this.openingDays,
    required this.reminderDays,
  });

  /// Lee las fechas no rechazadas de una fila de `events`. Devuelve nulo si
  /// el evento no tiene una apertura que se pueda usar.
  static _DateSource? fromRow(
    Map<String, dynamic> row, {
    required bool isTypical,
  }) {
    final recommendations = EventCodes.rows(row['recommendations']);
    if (recommendations.isEmpty) return null;
    final dates = EventCodes.rows(recommendations.first['suggested_dates'])
        .map(SuggestedDate.fromMap)
        .where((d) => d.decision != RecommendationDecision.rechazado)
        .toList();

    // Se usan los días que quedaron tras decidir; si la fecha quedó
    // pendiente, los sugeridos.
    int daysOf(SuggestedDate d) => d.daysBeforeFinal ?? d.daysBeforeSuggested;

    final opening = dates
        .where((d) => d.type == SuggestedDateType.apertura)
        .firstOrNull;
    if (opening == null) return null;
    final reminders = [
      for (final d in dates)
        if (d.type == SuggestedDateType.recordatorio) daysOf(d),
    ]..sort((a, b) => b.compareTo(a));
    return _DateSource(
      isTypical: isTypical,
      openingDays: daysOf(opening),
      reminderDays: reminders,
    );
  }
}

/// Días de la apertura y de los recordatorios que se van a sugerir.
class DatePlan {
  final int openingDays;
  final List<int> reminderDays;
  final bool adjusted;

  const DatePlan({
    required this.openingDays,
    required this.reminderDays,
    required this.adjusted,
  });
}
