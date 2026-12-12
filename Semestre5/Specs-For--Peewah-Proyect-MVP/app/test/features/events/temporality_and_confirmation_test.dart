import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/models/event.dart';
import '../../helpers/fake_events_service.dart';
import '../../helpers/fake_recommendations_service.dart';
import '../../helpers/fake_suggested_dates_service.dart';
import '../../helpers/test_users.dart';
import 'package:app/data/mock_events.dart';
import 'package:app/screens/recommendation_screen.dart';
import 'package:app/screens/temporality_screen.dart';
import 'package:app/services/suggested_dates_service.dart';
import 'package:app/screens/confirm_event_screen.dart';

Widget _wrapWithApp(Widget child) {
  return MaterialApp(
    home: child,
  );
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  final target = find.byKey(Key(key));
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// Acepta la apertura y los tres recordatorios del servicio falso.
Future<void> _decideAllDates(WidgetTester tester) async {
  await _tapKey(tester, 'accept_apertura');
  for (var i = 0; i < 3; i++) {
    await _tapKey(tester, 'accept_recordatorio_$i');
  }
}

String _decisionOf(WidgetTester tester, String key) {
  final badge = find.byKey(ValueKey('decision_$key'));
  return tester
      .widget<Text>(find.descendant(of: badge, matching: find.byType(Text)))
      .data!;
}

void main() {
  final testDraft = Event(
    id: 'evt-test-temporalidad',
    organizationId: mockOrganizationId,
    name: 'Congreso Innovación 2026',
    category: EventCategory.congreso,
    modality: EventModality.hibrida,
    estimatedAttendees: 250,
    date: DateTime(2026, 10, 15),
    status: EventStatus.enConfiguracion,
    registrationFields: defaultRegistrationFields,
    schedule: defaultSchedule,
    tasks: defaultTasks,
    recommendation: const EventRecommendation(
      blocks: [],
      dates: [],
    ),
  );

  group('SuggestedDatesService.planDates', () {
    final now = DateTime(2026, 12, 2, 10);

    test('con la apertura a tiempo, deja los días de la fuente', () {
      final plan = SuggestedDatesService.planDates(
        eventDate: DateTime(2027, 3, 2),
        sourceOpeningDays: 30,
        sourceReminderDays: const [14, 7, 1],
        now: now,
      );
      expect(plan.openingDays, 30);
      expect(plan.reminderDays, [14, 7, 1]);
      expect(plan.adjusted, isFalse);
    });

    test('CA-6: si la apertura cae antes de hoy, se mueve a hoy', () {
      final plan = SuggestedDatesService.planDates(
        eventDate: DateTime(2026, 12, 7),
        sourceOpeningDays: 30,
        sourceReminderDays: const [14, 7, 1],
        now: now,
      );
      expect(plan.openingDays, 5);
      // Los recordatorios que quedarían antes de la apertura no se sugieren.
      expect(plan.reminderDays, [1]);
      expect(plan.adjusted, isTrue);
    });

    test('un evento para hoy abre hoy y no tiene recordatorios', () {
      final plan = SuggestedDatesService.planDates(
        eventDate: DateTime(2026, 12, 2),
        sourceOpeningDays: 30,
        sourceReminderDays: const [14, 7, 1],
        now: now,
      );
      expect(plan.openingDays, 0);
      expect(plan.reminderDays, isEmpty);
    });

    test('sin fuente, una apertura en 0 días para escribir a mano', () {
      final plan = SuggestedDatesService.planDates(
        eventDate: DateTime(2027, 3, 2),
        sourceOpeningDays: null,
        sourceReminderDays: const [],
        now: now,
      );
      expect(plan.openingDays, 0);
      expect(plan.adjusted, isFalse);
    });
  });

  group('F-05 · Fechas sugeridas (TemporalityScreen + TemporalityPage)', () {
    // Evento lejano, para que la apertura a 30 días no caiga antes de hoy.
    final farDraft = testDraft.copyWith(
      date: DateTime.now().add(const Duration(days: 90)),
    );

    Widget step3(
      FakeSuggestedDatesService service, {
      Event? draft,
      FakeEventsService? events,
    }) {
      return _wrapWithApp(
        TemporalityScreen(
          user: mockAdminUser,
          draft: draft ?? farDraft,
          service: service,
          eventsService: events ?? FakeEventsService([]),
        ),
      );
    }

    testWidgets('Regla: no se avanza con fechas sin decidir', (tester) async {
      await tester.pumpWidget(step3(FakeSuggestedDatesService()));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'accept_apertura');
      await _tapKey(tester, 'temporality_next_button');

      expect(
        find.text('Decide qué haces con la apertura y cada recordatorio'),
        findsOneWidget,
      );
      expect(find.text('Paso 3 de 3 · Fechas sugeridas'), findsOneWidget);

      for (var i = 0; i < 3; i++) {
        await _tapKey(tester, 'accept_recordatorio_$i');
      }
      await _tapKey(tester, 'temporality_next_button');
      expect(find.text('Resumen de configuración'), findsOneWidget);
    });

    testWidgets('Evento para hoy: la apertura es hoy mismo y se puede avanzar', (
      tester,
    ) async {
      final service = FakeSuggestedDatesService(
        adjusted: true,
        openingDays: 0,
        reminderDays: const [],
      );
      await tester.pumpWidget(step3(service, draft: testDraft.copyWith(date: DateTime.now())));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'accept_apertura');
      expect(service.saved.single.decision, RecommendationDecision.aceptado);
      expect(service.saved.single.daysBeforeFinal, 0);

      await _tapKey(tester, 'temporality_next_button');
      expect(find.text('Resumen de configuración'), findsOneWidget);
    });

    testWidgets('F-06 CA-4: "Salir sin guardar" desde el paso 3 descarta el evento', (
      tester,
    ) async {
      final events = FakeEventsService([]);
      await tester.pumpWidget(step3(FakeSuggestedDatesService(), events: events));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'temporality_exit_button');
      expect(find.text('¿Salir sin guardar?'), findsOneWidget);
      await _tapKey(tester, 'confirm_exit_without_saving');

      expect(events.discarded, [farDraft.id]);
    });

    testWidgets('Un texto que no es número avisa y no se guarda', (
      tester,
    ) async {
      final service = FakeSuggestedDatesService();
      await tester.pumpWidget(step3(service));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'edit_recordatorio_0');
      await tester.enterText(find.byKey(const Key('edit_days_input')), 'abc');
      await _tapKey(tester, 'save_days_dialog_button');

      expect(find.text('Escribe un número de días'), findsOneWidget);
      expect(service.saved, isEmpty);
    });

    testWidgets('CA-1: muestra la apertura con su fecha y los días antes', (
      tester,
    ) async {
      await tester.pumpWidget(
        step3(
          FakeSuggestedDatesService(),
          draft: testDraft.copyWith(date: DateTime(2027, 3, 15)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Paso 3 de 3 · Fechas sugeridas'), findsOneWidget);
      expect(
        find.text('Abrir inscripciones: 13 de febrero de 2027 (30 días antes)'),
        findsOneWidget,
      );
    });

    testWidgets('CA-2: cada recordatorio dice sus días antes y su fecha', (
      tester,
    ) async {
      await tester.pumpWidget(
        step3(
          FakeSuggestedDatesService(),
          draft: testDraft.copyWith(date: DateTime(2027, 3, 15)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Recordatorio 1'), findsOneWidget);
      expect(find.text('14 días antes: 1 de marzo de 2027'), findsOneWidget);
      expect(find.text('7 días antes: 8 de marzo de 2027'), findsOneWidget);
      expect(find.text('1 día antes: 14 de marzo de 2027'), findsOneWidget);
    });

    testWidgets('Regla: aceptar la apertura guarda la decisión', (
      tester,
    ) async {
      final service = FakeSuggestedDatesService();
      await tester.pumpWidget(step3(service));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'accept_apertura');

      expect(service.saved, hasLength(1));
      expect(service.saved.single.decision, RecommendationDecision.aceptado);
      expect(service.saved.single.daysBeforeFinal, 30);
    });

    testWidgets('CA-3: un recordatorio después del evento no se guarda', (
      tester,
    ) async {
      final service = FakeSuggestedDatesService();
      await tester.pumpWidget(step3(service));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'edit_recordatorio_0');
      await tester.enterText(find.byKey(const Key('edit_days_input')), '0');
      await _tapKey(tester, 'save_days_dialog_button');

      expect(
        find.text('El recordatorio debe ser antes del evento'),
        findsOneWidget,
      );
      expect(service.saved, isEmpty);
    });

    testWidgets('Regla: un recordatorio antes de la apertura no se guarda', (
      tester,
    ) async {
      final service = FakeSuggestedDatesService();
      await tester.pumpWidget(step3(service));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'edit_recordatorio_0');
      await tester.enterText(find.byKey(const Key('edit_days_input')), '40');
      await _tapKey(tester, 'save_days_dialog_button');

      expect(
        find.text('El recordatorio debe ser después de la apertura'),
        findsOneWidget,
      );
      expect(service.saved, isEmpty);
    });

    testWidgets('CA-4: rechazar un recordatorio lo quita de la programación', (
      tester,
    ) async {
      final service = FakeSuggestedDatesService();
      await tester.pumpWidget(step3(service));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'reject_recordatorio_0');

      expect(
        find.text('Recordatorio rechazado. No se enviará a los inscritos.'),
        findsOneWidget,
      );
      expect(service.saved.single.decision, RecommendationDecision.rechazado);
    });

    testWidgets('CA-5: sin eventos similares avisa la curva típica', (
      tester,
    ) async {
      await tester.pumpWidget(
        step3(
          FakeSuggestedDatesService(typical: true),
          draft: farDraft.copyWith(category: EventCategory.feria),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('typical_curve_banner')), findsOneWidget);
      expect(
        find.text('Fechas basadas en la curva típica de la categoría Feria'),
        findsOneWidget,
      );
    });

    testWidgets('CA-6: la apertura movida a hoy muestra el aviso', (
      tester,
    ) async {
      await tester.pumpWidget(
        step3(
          FakeSuggestedDatesService(
            adjusted: true,
            openingDays: 5,
            reminderDays: const [1],
          ),
          draft: testDraft.copyWith(
            date: DateTime.now().add(const Duration(days: 5)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('opening_adjusted_banner')), findsOneWidget);
      expect(find.textContaining('se sugiere abrir hoy'), findsOneWidget);
    });

    testWidgets('CA-7: rechazar la apertura y avanzar sin otra muestra error', (
      tester,
    ) async {
      final service = FakeSuggestedDatesService();
      await tester.pumpWidget(step3(service));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'reject_apertura');
      // En el diálogo de días a mano se cancela para no escribir nada.
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'temporality_next_button');

      expect(find.byKey(const Key('opening_error_text')), findsOneWidget);
      expect(find.text('Escribe cuándo abrir las inscripciones'), findsOneWidget);
      expect(find.text('Paso 3 de 3 · Fechas sugeridas'), findsOneWidget);
      expect(service.saved.single.decision, RecommendationDecision.rechazado);
    });

    testWidgets('Rechazar la apertura y escribir otra la deja editada', (
      tester,
    ) async {
      final service = FakeSuggestedDatesService();
      await tester.pumpWidget(step3(service));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'reject_apertura');
      await tester.enterText(find.byKey(const Key('edit_days_input')), '20');
      await _tapKey(tester, 'save_days_dialog_button');

      expect(service.saved.single.decision, RecommendationDecision.editado);
      expect(service.saved.single.daysBeforeFinal, 20);
    });

    testWidgets('CA-8: sin conexión muestra el error y deja reintentar', (
      tester,
    ) async {
      final service = FakeSuggestedDatesService(failLoad: true);
      await tester.pumpWidget(step3(service));
      await tester.pumpAndSettle();

      expect(find.text('No se pudieron calcular las fechas'), findsOneWidget);

      service.failLoad = false;
      await _tapKey(tester, 'dates_retry_button');

      expect(find.text('No se pudieron calcular las fechas'), findsNothing);
      expect(find.text('Recordatorio 1'), findsOneWidget);
      expect(service.suggestCalls, 2);
    });

    testWidgets('Vacío: sin fechas sugeridas avisa y pide escribirlas', (
      tester,
    ) async {
      await tester.pumpWidget(step3(FakeSuggestedDatesService(empty: true)));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('no_dates_banner')), findsOneWidget);

      await _tapKey(tester, 'temporality_next_button');
      expect(find.text('Escribe cuándo abrir las inscripciones'), findsOneWidget);
    });

    testWidgets('Si no se puede guardar, la fecha vuelve a como estaba', (
      tester,
    ) async {
      await tester.pumpWidget(
        step3(FakeSuggestedDatesService(failSave: true)),
      );
      await tester.pumpAndSettle();

      await _tapKey(tester, 'accept_apertura');

      expect(
        find.text('No se pudo guardar la decisión. Inténtalo de nuevo'),
        findsOneWidget,
      );
      expect(_decisionOf(tester, 'apertura'), 'Pendiente');
    });

    testWidgets('Mientras se guarda una fecha no se avanza', (tester) async {
      final service = FakeSuggestedDatesService()..saveGate = Completer<void>();
      await tester.pumpWidget(step3(service));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'accept_apertura');
      await _tapKey(tester, 'temporality_next_button');

      expect(find.text('Espera a que se guarde la decisión'), findsOneWidget);
      expect(find.text('Paso 3 de 3 · Fechas sugeridas'), findsOneWidget);

      service.saveGate!.complete();
      await tester.pumpAndSettle();
    });
  });

  group('F-06 · Confirmar evento y salir sin guardar (ConfirmEventScreen)', () {
    Widget confirm(FakeEventsService service, {Event? draft, ValueChanged<Event>? onCreated}) {
      return _wrapWithApp(
        ConfirmEventScreen(
          user: mockAdminUser,
          draft: draft ?? testDraft,
          service: service,
          onEventCreated: onCreated,
        ),
      );
    }

    testWidgets('CA-1 y CA-2: confirmar guarda el evento configurado y lo entrega', (
      tester,
    ) async {
      final service = FakeEventsService([]);
      Event? delivered;
      await tester.pumpWidget(
        confirm(service, onCreated: (event) => delivered = event),
      );
      await tester.pumpAndSettle();

      await _tapKey(tester, 'confirm_event_button');

      expect(find.text('Evento configurado'), findsOneWidget);
      expect(delivered, isNotNull);
      expect(delivered!.id, testDraft.id);
      expect(delivered!.status, EventStatus.configurado);
      // CA-2: queda guardado, así aparece en la lista de la organización.
      expect(service.confirmed, hasLength(1));
      expect(service.events.map((e) => e.id), contains(testDraft.id));
    });

    testWidgets('CA-3: volver al paso 2 y cambiar una decisión cambia el resumen', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithApp(
          RecommendationScreen(
            user: mockAdminUser,
            draft: testDraft.copyWith(
              date: DateTime.now().add(const Duration(days: 90)),
            ),
            history: const [],
            service: FakeRecommendationsService(),
            datesService: FakeSuggestedDatesService(),
            eventsService: FakeEventsService([]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final type in ['formulario', 'cronograma', 'tareas']) {
        await _tapKey(tester, 'accept_$type');
      }
      await _tapKey(tester, 'recommendation_next_button');
      await _decideAllDates(tester);
      await _tapKey(tester, 'temporality_next_button');

      expect(find.text('Resumen de configuración'), findsOneWidget);
      expect(_decisionOf(tester, 'cronograma'), 'Aceptado');

      // Atrás desde el resumen vuelve al paso 3 sin preguntar, y otra vez
      // atrás vuelve al paso 2.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('¿Salir sin guardar?'), findsNothing);
      expect(find.text('Paso 3 de 3 · Fechas sugeridas'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await _tapKey(tester, 'reject_cronograma');
      await _tapKey(tester, 'recommendation_next_button');
      await _decideAllDates(tester);
      await _tapKey(tester, 'temporality_next_button');

      expect(find.text('Resumen de configuración'), findsOneWidget);
      expect(_decisionOf(tester, 'cronograma'), 'Rechazado');
    });

    testWidgets('CA-4: "Salir sin guardar" pregunta y descarta el evento', (
      tester,
    ) async {
      final service = FakeEventsService([]);
      await tester.pumpWidget(confirm(service));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'cancel_confirmation_button');

      expect(find.text('¿Salir sin guardar?'), findsOneWidget);
      expect(find.text('Se perderá lo que no confirmaste'), findsOneWidget);
      expect(find.byKey(const Key('continue_editing_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm_exit_without_saving')));
      await tester.pumpAndSettle();

      expect(service.discarded, [testDraft.id]);
      expect(service.confirmed, isEmpty);
    });

    testWidgets('"Continuar editando" no descarta nada', (tester) async {
      final service = FakeEventsService([]);
      await tester.pumpWidget(confirm(service));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'cancel_confirmation_button');
      await tester.tap(find.byKey(const Key('continue_editing_button')));
      await tester.pumpAndSettle();

      expect(service.discarded, isEmpty);
      expect(find.text('Resumen de configuración'), findsOneWidget);
    });

    testWidgets('CA-6: sin conexión muestra el error y el resumen sigue igual', (
      tester,
    ) async {
      final service = FakeEventsService([])..failConfirm = true;
      Event? delivered;
      await tester.pumpWidget(
        confirm(service, onCreated: (event) => delivered = event),
      );
      await tester.pumpAndSettle();

      await _tapKey(tester, 'confirm_event_button');

      expect(find.text('No se pudo guardar el evento'), findsOneWidget);
      expect(find.text('Resumen de configuración'), findsOneWidget);
      expect(delivered, isNull);

      // Reintentar con conexión guarda el evento.
      service.failConfirm = false;
      await _tapKey(tester, 'confirm_event_button');
      expect(delivered, isNotNull);
    });

    testWidgets('Opción A: lo que no tiene pareja se pide antes de confirmar', (
      tester,
    ) async {
      final service = FakeEventsService([])..leaveDetailsMissing = true;
      final draft = testDraft.copyWith(
        schedule: const [
          ScheduleActivity(name: 'Actividad nueva', dayRelative: 0, time: '--:--'),
        ],
        tasks: const [
          EventTask(
            name: 'Tarea nueva',
            responsible: 'Sin responsable',
            daysBeforeDue: 0,
          ),
        ],
      );
      await tester.pumpWidget(confirm(service, draft: draft));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('missing_details_section')), findsOneWidget);
      expect(find.text('Escribe la hora de esta actividad'), findsOneWidget);
      expect(find.text('Escribe cuántos días antes vence'), findsOneWidget);

      // Con datos pendientes, "Confirmar evento" no guarda.
      await _tapKey(tester, 'confirm_event_button');
      expect(service.confirmed, isEmpty);

      await tester.enterText(find.byKey(const Key('task_days_input_0')), '5');
      await tester.pumpAndSettle();
      await _tapKey(tester, 'activity_time_button_0');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('Escribe la hora de esta actividad'), findsNothing);
      expect(find.text('Escribe cuántos días antes vence'), findsNothing);

      await _tapKey(tester, 'confirm_event_button');
      expect(service.confirmed, hasLength(1));
      expect(service.confirmed.single.schedule.single.time, '09:00');
      expect(service.confirmed.single.tasks.single.daysBeforeDue, 5);
    });
  });
}
