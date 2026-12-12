import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/fake_events_service.dart';
import '../../helpers/fake_recommendations_service.dart';
import '../../helpers/fake_suggested_dates_service.dart';
import '../../helpers/test_users.dart';
import 'package:app/data/mock_events.dart';
import 'package:app/models/event.dart';
import 'package:app/screens/recommendation_screen.dart';

Event _draft(EventCategory category, EventModality modality) {
  return buildMockEventFromForm(
    name: 'Evento de prueba',
    category: category,
    modality: modality,
    attendees: '150',
    date: DateTime(2027, 3, 1),
  ).copyWith(status: EventStatus.enConfiguracion);
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  final target = find.byKey(Key(key));
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

String _decisionOf(WidgetTester tester, String type) {
  final badge = find.byKey(ValueKey('decision_$type'));
  return tester
      .widget<Text>(find.descendant(of: badge, matching: find.byType(Text)))
      .data!;
}

void main() {
  group('RecommendationBlock', () {
    const block = RecommendationBlock(
      type: RecommendationBlockType.formulario,
      decision: RecommendationDecision.pendiente,
      suggestedItems: ['Nombre', 'Correo'],
    );

    test('editar conserva lo sugerido aparte', () {
      final edited = block.edit(['Nombre', 'Correo', 'Teléfono']);
      expect(edited.decision, RecommendationDecision.editado);
      expect(edited.suggestedItems, ['Nombre', 'Correo']);
      expect(edited.currentItems, ['Nombre', 'Correo', 'Teléfono']);
    });

    test('CA-3: rechazar deja el bloque vacío', () {
      final rejected = block.reject();
      expect(rejected.decision, RecommendationDecision.rechazado);
      expect(rejected.currentItems, isEmpty);
    });

    test('A4: vale la última decisión', () {
      final changed = block.reject().accept();
      expect(changed.decision, RecommendationDecision.aceptado);
      expect(changed.currentItems, ['Nombre', 'Correo']);
    });
  });

  Widget screen(
    FakeRecommendationsService service, {
    bool regenerate = false,
  }) => MaterialApp(
    home: RecommendationScreen(
      user: mockAdminUser,
      draft: _draft(EventCategory.taller, EventModality.presencial),
      history: mockEvents,
      service: service,
      regenerate: regenerate,
    ),
  );

  testWidgets('CA-1: con eventos similares cada bloque dice de cuáles salió', (
    tester,
  ) async {
    await tester.pumpWidget(screen(FakeRecommendationsService(typical: false)));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('typical_configuration_notice')), findsNothing);
    expect(find.text('Basado en: Congreso 2024, Congreso 2025'), findsNWidgets(3));
  });

  testWidgets('Regla: cada decisión se guarda en el servicio', (tester) async {
    final service = FakeRecommendationsService();
    await tester.pumpWidget(screen(service));
    await tester.pumpAndSettle();

    await _tapKey(tester, 'accept_formulario');
    await _tapKey(tester, 'reject_cronograma');

    expect(service.saved, hasLength(2));
    expect(service.saved.first.decision, RecommendationDecision.aceptado);
    expect(service.saved.last.decision, RecommendationDecision.rechazado);
    expect(service.saved.last.id, 'block-cronograma');
  });

  testWidgets('CA-11: si no se puede guardar la decisión, el bloque no cambia', (
    tester,
  ) async {
    await tester.pumpWidget(screen(FakeRecommendationsService(failSave: true)));
    await tester.pumpAndSettle();

    await _tapKey(tester, 'accept_formulario');

    expect(find.byKey(const Key('save_decision_error')), findsOneWidget);
    await _tapKey(tester, 'recommendation_next_button');
    expect(find.text('Decide qué haces con los tres bloques'), findsOneWidget);
  });

  testWidgets('A4: cambiar la decisión de un bloque guarda la última', (
    tester,
  ) async {
    final service = FakeRecommendationsService();
    await tester.pumpWidget(screen(service));
    await tester.pumpAndSettle();

    await _tapKey(tester, 'accept_formulario');
    await _tapKey(tester, 'reject_formulario');

    expect(service.saved, hasLength(2));
    expect(service.saved.last.id, 'block-formulario');
    expect(service.saved.last.decision, RecommendationDecision.rechazado);
  });

  testWidgets('Mientras se guarda una decisión no se decide otra ni se avanza', (
    tester,
  ) async {
    final service = FakeRecommendationsService()..saveGate = Completer<void>();
    await tester.pumpWidget(screen(service));
    await tester.pumpAndSettle();

    await _tapKey(tester, 'accept_formulario');
    await _tapKey(tester, 'reject_cronograma');
    await _tapKey(tester, 'recommendation_next_button');

    expect(find.text('Espera a que se guarde la decisión'), findsOneWidget);

    service.saveGate!.complete();
    await tester.pumpAndSettle();
    // El segundo toque se ignoró: solo se guardó la primera decisión.
    expect(service.saved, hasLength(1));
    expect(service.saved.single.id, 'block-formulario');
  });

  testWidgets('CA-8: sin conexión muestra el error y deja reintentar', (
    tester,
  ) async {
    final service = FakeRecommendationsService(failLoad: true);
    await tester.pumpWidget(screen(service));
    await tester.pumpAndSettle();

    expect(find.text('No se pudieron generar las sugerencias'), findsOneWidget);

    service.failLoad = false;
    await _tapKey(tester, 'recommendation_retry_button');

    expect(find.text('No se pudieron generar las sugerencias'), findsNothing);
    expect(find.byKey(const Key('accept_formulario')), findsOneWidget);
    expect(service.generateCalls, 2);
  });

  testWidgets('CA-9: estado vacío, avisa y deja los tres bloques en blanco', (
    tester,
  ) async {
    final service = FakeRecommendationsService(empty: true);
    await tester.pumpWidget(screen(service));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('no_suggestions_message')), findsOneWidget);
    expect(find.byKey(const Key('accept_formulario')), findsOneWidget);
    expect(find.byKey(const Key('accept_cronograma')), findsOneWidget);
    expect(find.byKey(const Key('accept_tareas')), findsOneWidget);

    // Los bloques en blanco también se pueden editar.
    await _tapKey(tester, 'edit_formulario');
    await _tapKey(tester, 'add_item_button');
    await tester.enterText(find.byType(TextFormField).last, 'Nombre (obligatorio)');
    await _tapKey(tester, 'save_block_button');
    expect(_decisionOf(tester, 'formulario'), 'Editado');
    expect(service.saved.single.finalItems, ['Nombre (obligatorio)']);
  });

  testWidgets('CA-10: si cambió el tipo o la modalidad, pide regenerar las sugerencias', (
    tester,
  ) async {
    final service = FakeRecommendationsService();
    await tester.pumpWidget(screen(service, regenerate: true));
    await tester.pumpAndSettle();

    expect(service.regenerateFlags, [true]);
  });

  testWidgets('Un reintento tras fallar sigue pidiendo regenerar (aún no se armó nada)', (
    tester,
  ) async {
    final service = FakeRecommendationsService(failLoad: true);
    await tester.pumpWidget(screen(service, regenerate: true));
    await tester.pumpAndSettle();

    service.failLoad = false;
    await _tapKey(tester, 'recommendation_retry_button');

    expect(service.regenerateFlags, [true, true]);
  });

  testWidgets('Estado cargando: muestra "Buscando eventos similares…"', (
    tester,
  ) async {
    await tester.pumpWidget(screen(FakeRecommendationsService()));
    expect(find.text('Buscando eventos similares…'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('Paso 2: decidir los tres bloques y ver las decisiones', (
    tester,
  ) async {
    // El evento confirmado sube por onEventCreated, como en la app.
    Event? delivered;
    await tester.pumpWidget(
      MaterialApp(
        home: RecommendationScreen(
          user: mockAdminUser,
          draft: _draft(EventCategory.taller, EventModality.presencial),
          history: mockEvents,
          service: FakeRecommendationsService(),
          datesService: FakeSuggestedDatesService(),
          eventsService: FakeEventsService([]),
          onEventCreated: (event) => delivered = event,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // CA-2: aviso de configuración típica.
    expect(
      find.byKey(const Key('typical_configuration_notice')),
      findsOneWidget,
    );

    // CA-5: no avanza sin decidir los tres bloques.
    await _tapKey(tester, 'recommendation_next_button');
    expect(find.text('Decide qué haces con los tres bloques'), findsOneWidget);
    expect(find.text('Revisa los bloques sugeridos'), findsOneWidget);

    // CA-3: rechazar el cronograma.
    await _tapKey(tester, 'reject_cronograma');
    expect(_decisionOf(tester, 'cronograma'), 'Rechazado');

    // CA-4: agregar un campo al formulario y guardar.
    await _tapKey(tester, 'edit_formulario');
    await _tapKey(tester, 'add_item_button');
    final lastInput = find.byType(TextFormField).last;
    await tester.enterText(lastInput, 'Teléfono (opcional)');
    await _tapKey(tester, 'save_block_button');
    expect(_decisionOf(tester, 'formulario'), 'Editado');
    expect(find.text('Teléfono (opcional)'), findsOneWidget);

    await _tapKey(tester, 'accept_tareas');
    expect(_decisionOf(tester, 'tareas'), 'Aceptado');

    // Las decisiones siguen hasta la confirmación.
    await _tapKey(tester, 'recommendation_next_button');
    expect(find.text('Paso 3 de 3 · Fechas sugeridas'), findsOneWidget);

    await _tapKey(tester, 'accept_apertura');
    for (var i = 0; i < 3; i++) {
      await _tapKey(tester, 'accept_recordatorio_$i');
    }
    await _tapKey(tester, 'temporality_next_button');

    expect(find.text('Confirmar evento'), findsWidgets);
    await _tapKey(tester, 'confirm_event_button');

    // El evento entregado trae las tres decisiones (CA-6 se completa al
    // consultar el evento, en F-07).
    expect(delivered, isNotNull);
    final decisions = {
      for (final block in delivered!.recommendation.blocks)
        block.type: block.decision,
    };
    expect(
      decisions[RecommendationBlockType.cronograma],
      RecommendationDecision.rechazado,
    );
    expect(
      decisions[RecommendationBlockType.formulario],
      RecommendationDecision.editado,
    );
    expect(
      decisions[RecommendationBlockType.tareas],
      RecommendationDecision.aceptado,
    );

    // La configuración operativa refleja la edición: el campo nuevo aparece
    // en el formulario, como opcional, y el cronograma rechazado queda vacío.
    final telefono = delivered!.registrationFields.where(
      (field) => field.name == 'Teléfono',
    );
    expect(telefono, hasLength(1));
    expect(telefono.first.required, isFalse);
    expect(delivered!.schedule, isEmpty);
  });
}
