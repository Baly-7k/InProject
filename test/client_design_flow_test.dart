import 'package:app/client/project_draft_store.dart';
import 'package:app/main_client_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show choose, continueRequest;

void main() {
  testWidgets(
    'Diseño enlaza el proyecto local con sus postulantes de ejemplo',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(375, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const ClientDesignApp());
      await tester.pumpAndSettle();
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

      expect(find.text('Revisar solicitud'), findsOneWidget);
      await tester.tap(find.text('Ver postulantes de ejemplo'));
      await tester.pumpAndSettle();
      expect(find.text('Rejas para cochera'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Ver perfil').first.hitTestable(),
        100,
      );
      await tester.tap(find.text('Ver perfil').first.hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Ficha del profesional'), findsOneWidget);
      expect(find.text('Roberto Vargas'), findsOneWidget);
    },
  );
}
