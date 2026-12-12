import 'dart:convert';

enum EventCategory { congreso, feria, seminario, taller }

extension EventCategoryX on EventCategory {
  String get label => switch (this) {
    EventCategory.congreso => 'Congreso',
    EventCategory.feria => 'Feria',
    EventCategory.seminario => 'Seminario',
    EventCategory.taller => 'Taller',
  };
}

enum EventModality { presencial, virtual, hibrida }

extension EventModalityX on EventModality {
  String get label => switch (this) {
    EventModality.presencial => 'Presencial',
    EventModality.virtual => 'Virtual',
    EventModality.hibrida => 'Híbrida',
  };
}

enum EventStatus { configurado, enConfiguracion }

extension EventStatusX on EventStatus {
  String get label => switch (this) {
    EventStatus.configurado => 'Configurado',
    EventStatus.enConfiguracion => 'En configuración',
  };
}

enum RecommendationDecision { pendiente, aceptado, editado, rechazado }

extension RecommendationDecisionX on RecommendationDecision {
  String get label => switch (this) {
    RecommendationDecision.pendiente => 'Pendiente',
    RecommendationDecision.aceptado => 'Aceptado',
    RecommendationDecision.editado => 'Editado',
    RecommendationDecision.rechazado => 'Rechazado',
  };
}

enum RecommendationBlockType { formulario, cronograma, tareas }

extension RecommendationBlockTypeX on RecommendationBlockType {
  String get label => switch (this) {
    RecommendationBlockType.formulario => 'Formulario de inscripción',
    RecommendationBlockType.cronograma => 'Cronograma de actividades',
    RecommendationBlockType.tareas => 'Tareas operativas',
  };
}

enum SuggestedDateType { apertura, recordatorio }

extension SuggestedDateTypeX on SuggestedDateType {
  String get label => switch (this) {
    SuggestedDateType.apertura => 'Apertura de inscripciones',
    SuggestedDateType.recordatorio => 'Recordatorio',
  };
}

/// Traducciones entre los valores de la base de datos y los enums de la app.
class EventCodes {
  static EventCategory category(String? name) {
    final normalized = (name ?? '')
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u');
    return EventCategory.values.firstWhere(
      (c) => normalized.contains(c.name),
      orElse: () => EventCategory.congreso,
    );
  }

  static EventModality modality(String? value) => switch (value) {
    'virtual' => EventModality.virtual,
    'hybrid' => EventModality.hibrida,
    _ => EventModality.presencial,
  };

  static String modalityValue(EventModality modality) => switch (modality) {
    EventModality.presencial => 'in_person',
    EventModality.virtual => 'virtual',
    EventModality.hibrida => 'hybrid',
  };

  static EventStatus status(String? value) => value == 'configured'
      ? EventStatus.configurado
      : EventStatus.enConfiguracion;

  static RecommendationDecision decision(String? value) => switch (value) {
    'accepted' => RecommendationDecision.aceptado,
    'edited' => RecommendationDecision.editado,
    'rejected' => RecommendationDecision.rechazado,
    _ => RecommendationDecision.pendiente,
  };

  static RecommendationBlockType blockType(String? value) => switch (value) {
    'schedule' => RecommendationBlockType.cronograma,
    'tasks' => RecommendationBlockType.tareas,
    _ => RecommendationBlockType.formulario,
  };

  static String blockTypeValue(RecommendationBlockType type) => switch (type) {
    RecommendationBlockType.formulario => 'form',
    RecommendationBlockType.cronograma => 'schedule',
    RecommendationBlockType.tareas => 'tasks',
  };

  static String decisionValue(RecommendationDecision decision) =>
      switch (decision) {
        RecommendationDecision.aceptado => 'accepted',
        RecommendationDecision.editado => 'edited',
        RecommendationDecision.rechazado => 'rejected',
        RecommendationDecision.pendiente => 'pending',
      };

  static SuggestedDateType dateType(String? value) => value == 'reminder'
      ? SuggestedDateType.recordatorio
      : SuggestedDateType.apertura;

  static String dateTypeValue(SuggestedDateType type) =>
      type == SuggestedDateType.recordatorio ? 'reminder' : 'opening';

  static List<String> items(String? content) {
    if (content == null || content.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(content);
      if (decoded is List) return decoded.map((e) => '$e').toList();
    } on FormatException {
      return content
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
    }
    return [content];
  }

  static String itemsValue(List<String> items) => jsonEncode(items);

  static List<Map<String, dynamic>> rows(Object? value) {
    if (value is List) return value.cast<Map<String, dynamic>>().toList();
    if (value is Map<String, dynamic>) return [value];
    return <Map<String, dynamic>>[];
  }
}

class RegistrationField {
  final String name;
  final bool required;

  const RegistrationField({required this.name, required this.required});

  factory RegistrationField.fromMap(Map<String, dynamic> map) {
    return RegistrationField(
      name: map['name'] as String,
      required: map['is_required'] as bool? ?? false,
    );
  }
}

class ScheduleActivity {
  final String name;
  final int dayRelative;
  final String time;

  const ScheduleActivity({
    required this.name,
    required this.dayRelative,
    required this.time,
  });

  factory ScheduleActivity.fromMap(Map<String, dynamic> map) {
    final time = map['activity_time'] as String? ?? '';
    return ScheduleActivity(
      name: map['name'] as String,
      dayRelative: map['relative_day'] as int? ?? 0,
      time: time.length >= 5 ? time.substring(0, 5) : time,
    );
  }

  /// Verdadero si la hora es válida (`HH:mm`). Una actividad que salió de un
  /// bloque editado llega con `'--:--'` hasta que se le escribe la hora.
  bool get hasTime => RegExp(r'^\d{2}:\d{2}$').hasMatch(time);
}

class EventTask {
  final String name;
  final String responsible;

  /// Id del miembro responsable en `members`. Nulo si no tiene.
  final String? responsibleId;
  final int daysBeforeDue;

  const EventTask({
    required this.name,
    required this.responsible,
    required this.daysBeforeDue,
    this.responsibleId,
  });

  factory EventTask.fromMap(Map<String, dynamic> map) {
    final member = map['members'] as Map<String, dynamic>?;
    return EventTask(
      name: map['name'] as String,
      responsible: member?['name'] as String? ?? 'Sin responsable',
      responsibleId: map['responsible_id'] as String?,
      daysBeforeDue: map['days_before_due'] as int? ?? 0,
    );
  }
}

class RecommendationBlock {
  /// Id de la fila en `recommendation_blocks`. Es nulo en los datos simulados.
  final String? id;
  final RecommendationBlockType type;
  final RecommendationDecision decision;
  final List<String> suggestedItems;
  final List<String> finalItems;
  final List<String> originEvents;

  const RecommendationBlock({
    this.id,
    required this.type,
    required this.decision,
    required this.suggestedItems,
    this.finalItems = const [],
    this.originEvents = const [],
  });

  factory RecommendationBlock.fromMap(Map<String, dynamic> map) {
    final origins = EventCodes.rows(map['block_origins'])
        .map((o) => (o['events'] as Map<String, dynamic>?)?['name'] as String?)
        .whereType<String>()
        .toList();
    return RecommendationBlock(
      id: map['id'] as String?,
      type: EventCodes.blockType(map['type'] as String?),
      decision: EventCodes.decision(map['decision'] as String?),
      suggestedItems: EventCodes.items(map['suggested_content'] as String?),
      finalItems: EventCodes.items(map['final_content'] as String?),
      originEvents: origins,
    );
  }

  /// El bloque queda aceptado con el contenido que sugirió el sistema.
  RecommendationBlock accept() => copyWith(
    decision: RecommendationDecision.aceptado,
    finalItems: suggestedItems,
  );

  /// El bloque queda editado; se conserva aparte lo que sugirió el sistema.
  RecommendationBlock edit(List<String> items) =>
      copyWith(decision: RecommendationDecision.editado, finalItems: items);

  /// El bloque queda vacío y marcado como rechazado.
  RecommendationBlock reject() => copyWith(
    decision: RecommendationDecision.rechazado,
    finalItems: const [],
  );

  /// Contenido con el que el bloque entra a la configuración del evento.
  List<String> get currentItems => switch (decision) {
    RecommendationDecision.editado => finalItems,
    RecommendationDecision.rechazado => const [],
    _ => suggestedItems,
  };

  RecommendationBlock copyWith({
    RecommendationDecision? decision,
    List<String>? suggestedItems,
    List<String>? finalItems,
    List<String>? originEvents,
  }) {
    return RecommendationBlock(
      id: id,
      type: type,
      decision: decision ?? this.decision,
      suggestedItems: suggestedItems ?? this.suggestedItems,
      finalItems: finalItems ?? this.finalItems,
      originEvents: originEvents ?? this.originEvents,
    );
  }
}

class SuggestedDate {
  /// Id de la fila en `suggested_dates`. Es nulo en los datos simulados.
  final String? id;
  final SuggestedDateType type;
  final int daysBeforeSuggested;
  final int? daysBeforeFinal;
  final RecommendationDecision decision;

  const SuggestedDate({
    this.id,
    required this.type,
    required this.daysBeforeSuggested,
    required this.daysBeforeFinal,
    required this.decision,
  });

  factory SuggestedDate.fromMap(Map<String, dynamic> map) {
    return SuggestedDate(
      id: map['id'] as String?,
      type: EventCodes.dateType(map['type'] as String?),
      daysBeforeSuggested: map['suggested_days_before'] as int? ?? 0,
      daysBeforeFinal: map['final_days_before'] as int?,
      decision: EventCodes.decision(map['decision'] as String?),
    );
  }

  SuggestedDate accept() => copyWith(
    decision: RecommendationDecision.aceptado,
    daysBeforeFinal: daysBeforeSuggested,
  );

  SuggestedDate edit(int days) => copyWith(
    decision: RecommendationDecision.editado,
    daysBeforeFinal: days,
  );

  /// La fecha queda rechazada y sin días finales.
  SuggestedDate reject() =>
      copyWith(decision: RecommendationDecision.rechazado, clearFinal: true);

  int? get currentDaysBefore => switch (decision) {
    RecommendationDecision.editado => daysBeforeFinal,
    RecommendationDecision.rechazado => null,
    _ => daysBeforeSuggested,
  };

  /// `clearFinal` deja `daysBeforeFinal` en nulo, porque pasar `null` no lo
  /// cambia.
  SuggestedDate copyWith({
    SuggestedDateType? type,
    int? daysBeforeSuggested,
    int? daysBeforeFinal,
    bool clearFinal = false,
    RecommendationDecision? decision,
  }) {
    return SuggestedDate(
      id: id,
      type: type ?? this.type,
      daysBeforeSuggested: daysBeforeSuggested ?? this.daysBeforeSuggested,
      daysBeforeFinal: clearFinal
          ? null
          : daysBeforeFinal ?? this.daysBeforeFinal,
      decision: decision ?? this.decision,
    );
  }
}

class EventRecommendation {
  /// Id de la fila en `recommendations`. Es nulo en los datos simulados.
  final String? id;
  final List<RecommendationBlock> blocks;
  final List<SuggestedDate> dates;
  final bool simulated;

  const EventRecommendation({
    this.id,
    required this.blocks,
    required this.dates,
    this.simulated = true,
  });

  factory EventRecommendation.fromMap(Object? value) {
    final rows = EventCodes.rows(value);
    if (rows.isEmpty) {
      return const EventRecommendation(blocks: [], dates: [], simulated: false);
    }
    final recommendation = rows.first;
    return EventRecommendation(
      id: recommendation['id'] as String?,
      blocks: EventCodes.rows(recommendation['recommendation_blocks'])
          .map(RecommendationBlock.fromMap)
          .toList(),
      dates: EventCodes.rows(recommendation['suggested_dates'])
          .map(SuggestedDate.fromMap)
          .toList(),
      simulated: false,
    );
  }

  EventRecommendation copyWith({
    String? id,
    List<RecommendationBlock>? blocks,
    List<SuggestedDate>? dates,
  }) {
    return EventRecommendation(
      id: id ?? this.id,
      blocks: blocks ?? this.blocks,
      dates: dates ?? this.dates,
      simulated: simulated,
    );
  }
}

class Event {
  final String id;
  final String organizationId;
  final String name;
  final EventCategory category;
  final EventModality modality;
  final int estimatedAttendees;
  final int registrations;
  final DateTime date;
  final EventStatus status;
  final String? baseEventId;
  final String? baseEventName;
  final List<RegistrationField> registrationFields;
  final List<ScheduleActivity> schedule;
  final List<EventTask> tasks;
  final EventRecommendation recommendation;

  const Event({
    required this.id,
    required this.organizationId,
    required this.name,
    required this.category,
    required this.modality,
    required this.estimatedAttendees,
    this.registrations = 0,
    required this.date,
    required this.status,
    required this.registrationFields,
    required this.schedule,
    required this.tasks,
    required this.recommendation,
    this.baseEventId,
    this.baseEventName,
  });

  factory Event.fromMap(Map<String, dynamic> map) {
    // `rows` acepta un objeto o una lista, así no depende de cómo Supabase
    // devuelva la relación.
    final category = EventCodes.rows(map['categories']).firstOrNull;
    final baseEvent = EventCodes.rows(map['base_event']).firstOrNull;
    final registrations = EventCodes.rows(map['registrations']);
    final fields = EventCodes.rows(map['form_fields'])
      ..sort(
        (a, b) => (a['sort_order'] as int? ?? 0).compareTo(
          b['sort_order'] as int? ?? 0,
        ),
      );
    final activities = EventCodes.rows(map['activities'])
      ..sort(
        (a, b) => (a['relative_day'] as int? ?? 0).compareTo(
          b['relative_day'] as int? ?? 0,
        ),
      );
    return Event(
      id: map['id'] as String,
      organizationId: map['organization_id'] as String? ?? '',
      name: map['name'] as String,
      category: EventCodes.category(category?['name'] as String?),
      modality: EventCodes.modality(map['modality'] as String?),
      estimatedAttendees: map['estimated_size'] as int? ?? 0,
      registrations: registrations.isEmpty
          ? 0
          : registrations.first['count'] as int? ?? 0,
      date: DateTime.parse(map['event_date'] as String),
      status: EventCodes.status(map['status'] as String?),
      baseEventId: map['base_event_id'] as String?,
      baseEventName: baseEvent?['name'] as String?,
      registrationFields: fields.map(RegistrationField.fromMap).toList(),
      schedule: activities.map(ScheduleActivity.fromMap).toList(),
      tasks: EventCodes.rows(map['tasks']).map(EventTask.fromMap).toList(),
      recommendation: EventRecommendation.fromMap(map['recommendations']),
    );
  }

  Event copyWith({
    String? id,
    String? organizationId,
    String? name,
    EventCategory? category,
    EventModality? modality,
    int? estimatedAttendees,
    int? registrations,
    DateTime? date,
    EventStatus? status,
    String? baseEventId,
    String? baseEventName,
    bool clearBase = false,
    List<RegistrationField>? registrationFields,
    List<ScheduleActivity>? schedule,
    List<EventTask>? tasks,
    EventRecommendation? recommendation,
  }) {
    return Event(
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      name: name ?? this.name,
      category: category ?? this.category,
      modality: modality ?? this.modality,
      estimatedAttendees: estimatedAttendees ?? this.estimatedAttendees,
      registrations: registrations ?? this.registrations,
      date: date ?? this.date,
      status: status ?? this.status,
      baseEventId: clearBase ? null : baseEventId ?? this.baseEventId,
      baseEventName: clearBase ? null : baseEventName ?? this.baseEventName,
      registrationFields: registrationFields ?? this.registrationFields,
      schedule: schedule ?? this.schedule,
      tasks: tasks ?? this.tasks,
      recommendation: recommendation ?? this.recommendation,
    );
  }
}

/// Datos del paso 1 del asistente (F-03), antes de guardar el evento.
class EventDraft {
  final String name;
  final EventCategory category;
  final EventModality modality;
  final int estimatedAttendees;
  final DateTime date;
  final String? baseEventId;

  const EventDraft({
    required this.name,
    required this.category,
    required this.modality,
    required this.estimatedAttendees,
    required this.date,
    this.baseEventId,
  });
}
