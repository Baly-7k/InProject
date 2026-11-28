import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/main_client_preview.dart';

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
    expect(find.text('Todavía no tienes borradores'), findsOneWidget);
    await tester.tap(find.text('Crear proyecto'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('project_title')),
      'Rejas para cochera',
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Soldadura y estructuras').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('project_description')),
      'Necesito instalar rejas metálicas en la cochera.',
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('project_location')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.byKey(const Key('project_location')),
      'Paucarpata, Arequipa',
    );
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
    expect(find.text('Por definir'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Editar borrador'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Editar borrador'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('project_title')),
      'Rejas para la entrada',
    );
    await tester.scrollUntilVisible(
      find.text('Guardar borrador'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Guardar borrador'));
    await tester.pumpAndSettle();
    expect(find.text('Rejas para la entrada'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Rejas para la entrada'), findsOneWidget);
    expect(find.text('Rejas para cochera'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
