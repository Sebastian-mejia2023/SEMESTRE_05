import 'dart:async';

import 'package:app/data/mock_events.dart';
import 'package:app/models/auth_user.dart';
import 'package:app/models/event.dart';
import 'package:app/services/recommendations_service.dart';

/// Servicio de recomendaciones en memoria para probar el paso 2 sin Supabase.
class FakeRecommendationsService implements RecommendationsService {
  /// Si es verdadero, las sugerencias salen de la configuración típica.
  final bool typical;

  /// Si es verdadero, `generate` devuelve cero bloques.
  final bool empty;

  /// Si es verdadero, `generate` falla como sin conexión.
  bool failLoad;

  /// Si es verdadero, `saveDecision` falla como sin conexión.
  bool failSave;

  /// Si se entrega, `saveDecision` espera a que se complete: sirve para
  /// probar lo que pasa mientras una decisión se está guardando.
  Completer<void>? saveGate;

  int generateCalls = 0;

  /// Valor de `regenerate` de cada llamada a `generate`, en orden.
  final List<bool> regenerateFlags = [];
  final List<RecommendationBlock> saved = [];

  FakeRecommendationsService({
    this.typical = true,
    this.empty = false,
    this.failLoad = false,
    this.failSave = false,
  });

  @override
  Future<RecommendationSuggestions> generate(
    Event event,
    AuthUser user, {
    bool regenerate = false,
  }) async {
    generateCalls++;
    regenerateFlags.add(regenerate);
    if (!user.isAdmin) {
      throw const RecommendationsServiceException(
        RecommendationsError.noAccess,
      );
    }
    if (failLoad) {
      throw const RecommendationsServiceException(RecommendationsError.network);
    }
    final source = typicalRecommendation(event.category).blocks;
    if (empty) {
      // Sin similares ni típica: los tres bloques llegan en blanco.
      return RecommendationSuggestions(
        recommendation: EventRecommendation(
          id: 'rec-1',
          blocks: [
            for (final block in source)
              RecommendationBlock(
                id: 'block-${block.type.name}',
                type: block.type,
                decision: RecommendationDecision.pendiente,
                suggestedItems: const [],
              ),
          ],
          dates: const [],
          simulated: false,
        ),
        usesTypicalConfiguration: false,
        noSuggestions: true,
      );
    }
    return RecommendationSuggestions(
      recommendation: EventRecommendation(
        id: 'rec-1',
        blocks: [
          for (final block in source)
            RecommendationBlock(
              id: 'block-${block.type.name}',
              type: block.type,
              decision: RecommendationDecision.pendiente,
              suggestedItems: block.suggestedItems,
              originEvents: typical
                  ? block.originEvents
                  : const ['Congreso 2024', 'Congreso 2025'],
            ),
        ],
        dates: const [],
        simulated: false,
      ),
      usesTypicalConfiguration: typical,
    );
  }

  @override
  Future<void> saveDecision(RecommendationBlock block, AuthUser user) async {
    if (saveGate != null) await saveGate!.future;
    if (failSave) {
      throw const RecommendationsServiceException(RecommendationsError.network);
    }
    saved.add(block);
  }
}
