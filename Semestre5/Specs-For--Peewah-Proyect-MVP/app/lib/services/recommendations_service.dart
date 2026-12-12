import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import 'package:app/models/auth_user.dart';
import 'package:app/models/event.dart';

/// Por qué falló una operación con recomendaciones.
enum RecommendationsError { noAccess, notFound, network, unknown }

/// Error de recomendaciones que las Screens traducen a un texto.
class RecommendationsServiceException implements Exception {
  final RecommendationsError error;

  const RecommendationsServiceException(this.error);

  @override
  String toString() => 'RecommendationsServiceException($error)';
}

/// Bloques sugeridos de un evento y si salieron de la configuración típica.
class RecommendationSuggestions {
  final EventRecommendation recommendation;
  final bool usesTypicalConfiguration;

  /// Verdadero cuando no hubo ni eventos similares ni configuración típica:
  /// los tres bloques llegan en blanco para llenarlos a mano.
  final bool noSuggestions;

  const RecommendationSuggestions({
    required this.recommendation,
    required this.usesTypicalConfiguration,
    this.noSuggestions = false,
  });
}

/// Única pieza que arma y guarda las recomendaciones en Supabase (F-04).
///
/// No usa IA: un evento es similar si es de la misma organización, categoría
/// y modalidad. Los bloques salen del contenido final del evento similar más
/// reciente; sin similares, de la configuración típica de la categoría.
class RecommendationsService {
  final SupabaseClient _client;

  RecommendationsService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  static const _blockColumns =
      'id, type, suggested_content, decision, final_content, '
      'block_origins(events(name, is_typical))';

  /// Devuelve las sugerencias del evento. Si ya tenían recomendación (la
  /// persona volvió al paso 2), devuelve esa misma sin crear otra. Con
  /// `regenerate` borra la anterior y arma una nueva: se usa cuando la
  /// persona cambió el tipo o la modalidad en el paso 1.
  Future<RecommendationSuggestions> generate(
    Event event,
    AuthUser user, {
    bool regenerate = false,
  }) async {
    if (!user.isAdmin) {
      throw const RecommendationsServiceException(
        RecommendationsError.noAccess,
      );
    }
    try {
      // El evento se busca filtrando por la organización del usuario (AD-09):
      // si no aparece, no existe o es de otra organización, y no se toca nada.
      final own = await _client
          .from('events')
          .select('category_id')
          .eq('id', event.id)
          .eq('organization_id', user.organizationId)
          .maybeSingle();
      if (own == null) {
        throw const RecommendationsServiceException(
          RecommendationsError.notFound,
        );
      }
      final categoryId = own['category_id'];

      if (regenerate) {
        await _client.from('recommendations').delete().eq('event_id', event.id);
      } else {
        final existing = await _client
            .from('recommendations')
            .select('id, recommendation_blocks($_blockColumns)')
            .eq('event_id', event.id)
            .maybeSingle();
        if (existing != null) return _fromExisting(existing);
      }

      final similar = await _similarEvents(event, categoryId);
      final typical = await _typicalEvent(categoryId);

      return await _save(event, _buildBlocks(similar, typical));
    } catch (e) {
      throw _translate(e);
    }
  }

  /// Guarda la decisión de un bloque: la decisión, el contenido final, quién
  /// decidió y cuándo. El bloque ya trae la decisión aplicada.
  Future<void> saveDecision(RecommendationBlock block, AuthUser user) async {
    final id = block.id;
    if (id == null) {
      throw const RecommendationsServiceException(
        RecommendationsError.notFound,
      );
    }
    if (!user.isAdmin) {
      throw const RecommendationsServiceException(
        RecommendationsError.noAccess,
      );
    }
    try {
      // Antes de escribir se comprueba que el bloque sea de un evento de la
      // organización del usuario (AD-09).
      final owned = await _client
          .from('recommendation_blocks')
          .select('id, recommendations!inner(events!inner(organization_id))')
          .eq('id', id)
          .eq('recommendations.events.organization_id', user.organizationId)
          .maybeSingle();
      if (owned == null) {
        throw const RecommendationsServiceException(
          RecommendationsError.notFound,
        );
      }
      final updated = await _client
          .from('recommendation_blocks')
          .update({
            'decision': EventCodes.decisionValue(block.decision),
            'final_content': block.decision == RecommendationDecision.pendiente
                ? null
                : EventCodes.itemsValue(block.finalItems),
            'decided_by': user.id,
            'decided_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', id)
          .select('id');
      if (updated.isEmpty) {
        throw const RecommendationsServiceException(
          RecommendationsError.notFound,
        );
      }
    } catch (e) {
      throw _translate(e);
    }
  }

  RecommendationSuggestions _fromExisting(Map<String, dynamic> row) {
    final loaded = EventRecommendation.fromMap(row);
    // Postgres no garantiza el orden de las filas tras un update: se
    // ordenan por tipo para que los bloques salgan siempre igual.
    final recommendation = loaded.copyWith(
      blocks: [...loaded.blocks]
        ..sort((a, b) => a.type.index.compareTo(b.type.index)),
    );
    final origins = [
      for (final block in EventCodes.rows(row['recommendation_blocks']))
        ...EventCodes.rows(block['block_origins']),
    ];
    final usesTypical =
        origins.isNotEmpty &&
        origins.every(
          (o) => (o['events'] as Map<String, dynamic>?)?['is_typical'] == true,
        );
    return RecommendationSuggestions(
      recommendation: recommendation,
      usesTypicalConfiguration: usesTypical,
      noSuggestions: origins.isEmpty,
    );
  }

  /// Eventos similares configurados, del más reciente al más antiguo.
  Future<List<_SourceEvent>> _similarEvents(
    Event event,
    Object? categoryId,
  ) async {
    final rows = await _client
        .from('events')
        .select(
          'id, name, recommendations(recommendation_blocks('
          'type, suggested_content, decision, final_content))',
        )
        .eq('organization_id', event.organizationId)
        .eq('category_id', categoryId as Object)
        .eq('modality', EventCodes.modalityValue(event.modality))
        .eq('status', 'configured')
        .eq('is_typical', false)
        .neq('id', event.id)
        .order('event_date', ascending: false)
        .order('created_at', ascending: false);

    final sources = [
      for (final row in rows)
        _SourceEvent(
          id: row['id'] as String,
          name: row['name'] as String,
          isTypical: false,
          blocks: EventCodes.rows(row['recommendations']).isEmpty
              ? const []
              : EventCodes.rows(
                  EventCodes.rows(row['recommendations']).first['recommendation_blocks'],
                ).map(RecommendationBlock.fromMap).toList(),
        ),
    ];
    return sources;
  }

  /// Evento típico de la categoría, convertido a los tres bloques de texto.
  Future<_SourceEvent?> _typicalEvent(Object? categoryId) async {
    final row = await _client
        .from('events')
        .select(
          'id, name, '
          'form_fields(name, is_required, sort_order), '
          'activities(name, relative_day, activity_time), '
          'tasks(name, days_before_due)',
        )
        .eq('category_id', categoryId as Object)
        .eq('is_typical', true)
        .maybeSingle();
    if (row == null) return null;

    final fields = EventCodes.rows(row['form_fields'])
      ..sort(
        (a, b) => (a['sort_order'] as int? ?? 0).compareTo(
          b['sort_order'] as int? ?? 0,
        ),
      );
    // Primero por día y, si empatan, por hora.
    final activities = EventCodes.rows(row['activities'])
      ..sort((a, b) {
        final byDay = (a['relative_day'] as int? ?? 0).compareTo(
          b['relative_day'] as int? ?? 0,
        );
        if (byDay != 0) return byDay;
        return '${a['activity_time']}'.compareTo('${b['activity_time']}');
      });
    final tasks = EventCodes.rows(row['tasks'])
      ..sort(
        (a, b) => (b['days_before_due'] as int? ?? 0).compareTo(
          a['days_before_due'] as int? ?? 0,
        ),
      );

    RecommendationBlock block(
      RecommendationBlockType type,
      List<String> items,
    ) => RecommendationBlock(
      type: type,
      decision: RecommendationDecision.aceptado,
      suggestedItems: items,
    );

    return _SourceEvent(
      id: row['id'] as String,
      name: row['name'] as String,
      isTypical: true,
      blocks: [
        block(RecommendationBlockType.formulario, [
          for (final f in fields)
            '${f['name']} '
                '(${(f['is_required'] as bool? ?? false) ? 'obligatorio' : 'opcional'})',
        ]),
        block(RecommendationBlockType.cronograma, [
          for (final a in activities) a['name'] as String,
        ]),
        block(RecommendationBlockType.tareas, [
          for (final t in tasks) t['name'] as String,
        ]),
      ],
    );
  }

  /// Arma siempre los tres bloques. Por cada tipo, el contenido sale del
  /// evento similar más reciente que lo usó, y como origen se anotan todos
  /// los similares que lo usaron. Si ninguno lo usó, sale del evento típico;
  /// si tampoco hay típico, el bloque queda en blanco.
  List<_BlockDraft> _buildBlocks(
    List<_SourceEvent> similar,
    _SourceEvent? typical,
  ) {
    List<String> itemsOf(_SourceEvent source, RecommendationBlockType type) {
      final block = source.blocks.where((b) => b.type == type).firstOrNull;
      return block?.currentItems ?? const [];
    }

    return [
      for (final type in RecommendationBlockType.values)
        () {
          final origins = [
            for (final source in similar)
              if (itemsOf(source, type).isNotEmpty) source,
          ];
          if (origins.isNotEmpty) {
            return _BlockDraft(type, itemsOf(origins.first, type), origins);
          }
          if (typical != null && itemsOf(typical, type).isNotEmpty) {
            return _BlockDraft(type, itemsOf(typical, type), [typical]);
          }
          return _BlockDraft(type, const [], const []);
        }(),
    ];
  }

  Future<RecommendationSuggestions> _save(
    Event event,
    List<_BlockDraft> drafts,
  ) async {
    // La recomendación y sus bloques quedan guardados como pendientes antes
    // de mostrarse (AD-07).
    final recommendation = await _client
        .from('recommendations')
        .insert({'event_id': event.id})
        .select('id')
        .single();
    final recommendationId = recommendation['id'] as String;

    try {
      return await _saveBlocks(recommendationId, drafts);
    } catch (_) {
      // Si fallan los bloques o los orígenes, se borra la recomendación
      // (sus bloques se van en cascada) para no dejarla a medias: así el
      // reintento la arma completa de nuevo.
      await _client.from('recommendations').delete().eq('id', recommendationId);
      rethrow;
    }
  }

  Future<RecommendationSuggestions> _saveBlocks(
    String recommendationId,
    List<_BlockDraft> drafts,
  ) async {
    final blocks = await _client
        .from('recommendation_blocks')
        .insert([
          for (final d in drafts)
            {
              'recommendation_id': recommendationId,
              'type': EventCodes.blockTypeValue(d.type),
              'suggested_content': EventCodes.itemsValue(d.items),
              'decision': 'pending',
            },
        ])
        .select('id, type');

    final idByType = {
      for (final b in blocks) EventCodes.blockType(b['type'] as String?): b['id'] as String,
    };

    final origins = [
      for (final d in drafts)
        for (final source in d.origins)
          {'block_id': idByType[d.type], 'event_id': source.id},
    ];
    if (origins.isNotEmpty) {
      await _client.from('block_origins').insert(origins);
    }

    final withOrigins = drafts.where((d) => d.origins.isNotEmpty);
    final usesTypical =
        withOrigins.isNotEmpty &&
        withOrigins.every((d) => d.origins.every((o) => o.isTypical));

    return RecommendationSuggestions(
      recommendation: EventRecommendation(
        id: recommendationId,
        blocks: [
          for (final d in drafts)
            RecommendationBlock(
              id: idByType[d.type],
              type: d.type,
              decision: RecommendationDecision.pendiente,
              suggestedItems: d.items,
              originEvents: [for (final o in d.origins) o.name],
            ),
        ],
        dates: const [],
        simulated: false,
      ),
      usesTypicalConfiguration: usesTypical,
      noSuggestions: withOrigins.isEmpty,
    );
  }

  RecommendationsServiceException _translate(Object error) {
    if (error is RecommendationsServiceException) return error;
    if (error is PostgrestException) {
      return const RecommendationsServiceException(
        RecommendationsError.unknown,
      );
    }
    return const RecommendationsServiceException(RecommendationsError.network);
  }
}

class _SourceEvent {
  final String id;
  final String name;
  final bool isTypical;
  final List<RecommendationBlock> blocks;

  const _SourceEvent({
    required this.id,
    required this.name,
    required this.isTypical,
    required this.blocks,
  });
}

class _BlockDraft {
  final RecommendationBlockType type;
  final List<String> items;
  final List<_SourceEvent> origins;

  const _BlockDraft(this.type, this.items, this.origins);
}
