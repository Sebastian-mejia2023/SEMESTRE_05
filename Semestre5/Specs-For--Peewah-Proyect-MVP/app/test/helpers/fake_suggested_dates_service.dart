import 'dart:async';

import 'package:app/models/auth_user.dart';
import 'package:app/models/event.dart';
import 'package:app/services/suggested_dates_service.dart';

/// Servicio de fechas sugeridas en memoria para probar el paso 3 sin
/// Supabase. Por defecto sugiere apertura a 30 días y recordatorios a 14, 7
/// y 1 día, como la curva típica del seed.
class FakeSuggestedDatesService implements SuggestedDatesService {
  /// Si es verdadero, avisa que las fechas salieron de la curva típica.
  final bool typical;

  /// Si es verdadero, no hay fechas: llega una apertura en 0 días.
  final bool empty;

  /// Si es verdadero, la apertura sugerida se movió a hoy.
  final bool adjusted;

  /// Días de la apertura y de los recordatorios que se sugieren.
  final int openingDays;
  final List<int> reminderDays;

  /// Si es verdadero, `suggest` falla como sin conexión.
  bool failLoad;

  /// Si es verdadero, `saveDecision` falla como sin conexión.
  bool failSave;

  /// Si se entrega, `saveDecision` espera a que se complete.
  Completer<void>? saveGate;

  int suggestCalls = 0;
  final List<SuggestedDate> saved = [];

  FakeSuggestedDatesService({
    this.typical = false,
    this.empty = false,
    this.adjusted = false,
    this.openingDays = 30,
    this.reminderDays = const [14, 7, 1],
    this.failLoad = false,
    this.failSave = false,
  });

  @override
  Future<DateSuggestions> suggest(
    Event event,
    AuthUser user, {
    DateTime? now,
  }) async {
    suggestCalls++;
    if (!user.isAdmin) {
      throw const SuggestedDatesServiceException(SuggestedDatesError.noAccess);
    }
    if (failLoad) {
      throw const SuggestedDatesServiceException(SuggestedDatesError.network);
    }
    SuggestedDate pending(String id, SuggestedDateType type, int days) =>
        SuggestedDate(
          id: id,
          type: type,
          daysBeforeSuggested: days,
          daysBeforeFinal: null,
          decision: RecommendationDecision.pendiente,
        );
    if (empty) {
      return DateSuggestions(
        dates: [pending('date-opening', SuggestedDateType.apertura, 0)],
        usesTypicalCurve: false,
        noSuggestions: true,
      );
    }
    return DateSuggestions(
      dates: [
        pending('date-opening', SuggestedDateType.apertura, openingDays),
        for (final (index, days) in reminderDays.indexed)
          pending('date-reminder-$index', SuggestedDateType.recordatorio, days),
      ],
      usesTypicalCurve: typical,
      openingAdjustedToToday: adjusted,
    );
  }

  @override
  Future<void> saveDecision(SuggestedDate date, AuthUser user) async {
    if (saveGate != null) await saveGate!.future;
    if (failSave) {
      throw const SuggestedDatesServiceException(SuggestedDatesError.network);
    }
    saved.add(date);
  }
}
