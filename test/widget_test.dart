import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/main_client_preview.dart';
import 'package:app/client/project_draft_store.dart';

Future<void> choose<T>(
  WidgetTester tester,
  String option, {
  int index = 0,
}) async {
  await tester.tap(find.byType(DropdownButtonFormField<T>).at(index));
  await tester.pumpAndSettle();
  final item = find.text(option).last;
  await tester.ensureVisible(item);
  await tester.tap(item);
  await tester.pumpAndSettle();
}

Future<void> continueRequest(WidgetTester tester) async {
  final button = find.text('Continuar');
  await tester.scrollUntilVisible(
    button.hitTestable(),
    120,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(button.hitTestable());
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Cliente crea un borrador, consulta el detalle y lo edita', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ClientPreview());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Proyectos'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Todavía no tienes borradores'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Todavía no tienes borradores'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Crear proyecto'),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Crear proyecto'));
    await tester.pumpAndSettle();
    await choose<String>(tester, 'Soldadura y estructuras');
    await tester.tap(find.widgetWithText(FilterChip, 'Soldador'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Herrero'));
    await tester.pumpAndSettle();
    await continueRequest(tester);
    await choose<String>(tester, 'Arequipa');
    await choose<String>(tester, 'Arequipa', index: 1);
    await choose<String>(tester, 'Paucarpata', index: 2);
    await tester.scrollUntilVisible(find.text('Departamental'), 160);
    await tester.ensureVisible(find.text('Departamental'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Departamental'));
    await tester.pumpAndSettle();
    await continueRequest(tester);
    await tester.enterText(
      find.byKey(const Key('project_title')),
      'Rejas para cochera',
    );
    await tester.enterText(
      find.byKey(const Key('project_description')),
      'Necesito instalar rejas metálicas en la cochera.',
    );
    await continueRequest(tester);
    await choose<ProjectRequestType>(tester, 'Cotización en línea');
    await choose<ProjectProviderType>(tester, 'Independiente');
    await tester.scrollUntilVisible(
      find.text('Guardar borrador'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Guardar borrador'));
    await tester.pumpAndSettle();
    expect(find.text('Rejas para cochera'), findsOneWidget);
    await tester.tap(find.text('Rejas para cochera'));
    await tester.pumpAndSettle();
    expect(find.text('Detalle del proyecto'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Por definir'), 100);
    expect(find.text('Por definir'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Revisar solicitud'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Revisar solicitud'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Revisar solicitud'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Confirmar revisión'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Confirmar revisión'),
          )
          .onPressed,
      isNull,
    );
    await tester.scrollUntilVisible(
      find.text('Volver al proyecto'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Volver al proyecto'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Borrador local'), -150);
    expect(find.text('Borrador local'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Revisar solicitud'), 150);
    await tester.ensureVisible(find.text('Revisar solicitud'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Revisar solicitud'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byType(CheckboxListTile),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Confirmar revisión'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Confirmar revisión'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar revisión'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Listo para enviar a revisión'),
      -150,
    );
    expect(find.text('Listo para enviar a revisión'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Editar borrador'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Editar borrador'));
    await tester.pumpAndSettle();
    await continueRequest(tester);
    await continueRequest(tester);
    await tester.enterText(
      find.byKey(const Key('project_title')),
      'Rejas para la entrada',
    );
    await continueRequest(tester);
    await tester.scrollUntilVisible(
      find.text('Guardar borrador'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(
      tester.element(find.widgetWithText(FilledButton, 'Guardar borrador')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar borrador'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Rejas para la entrada'), -150);
    expect(find.text('Rejas para la entrada'), findsOneWidget);
    expect(find.text('Borrador local'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Rejas para la entrada'), findsOneWidget);
    expect(find.text('Rejas para cochera'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
