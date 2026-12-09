import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/client/demo_applications.dart';
import 'package:app/client/project_draft_screens.dart';
import 'package:app/client/project_draft_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'Solo hay una selección y no se pueden elegir propuestas descartadas',
    () {
      final store = DemoApplicationStore();
      store.select('roberto');
      expect(() => store.discard('roberto'), throwsStateError);
      store.select('marcos');
      expect(store.selectedId, 'marcos');
      store.discard('roberto');
      expect(() => store.select('roberto'), throwsArgumentError);
      store.restore('roberto');
      expect(store.candidates, hasLength(3));
      store.dispose();
    },
  );

  test('La demostración vacía se puede reiniciar y no comparte selección', () {
    final store = DemoApplicationStore();
    for (final candidate in demoCandidates) {
      store.discard(candidate.id);
    }
    expect(store.candidates, isEmpty);
    store.reset();
    expect(store.candidates, hasLength(3));
    store.select('juan');
    final other = DemoApplicationStore();
    expect(other.selectedId, isNull);
    store.dispose();
    other.dispose();
  });

  testWidgets(
    'Postulantes → ficha → confirmación → selección visible en lista',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: DemoApplicationsPage()));
      await tester.pumpAndSettle();
      expect(find.text('Postulantes (3)'), findsOneWidget);
      await tester.tap(find.text('Ver perfil').first);
      await tester.pumpAndSettle();
      expect(find.text('Ficha del profesional'), findsOneWidget);
      expect(find.text('Roberto Vargas'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Seleccionar propuesta'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Seleccionar propuesta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Seleccionar propuesta'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Confirmar selección (demo)'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Confirmar selección (demo)'),
            )
            .onPressed,
        isNull,
      );
      await tester.scrollUntilVisible(
        find.byType(CheckboxListTile),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Confirmar selección (demo)'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Confirmar selección (demo)'));
      await tester.pumpAndSettle();
      expect(
        find.text('Selección guardada en la demostración'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Volver a postulantes'),
        140,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Volver a postulantes'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Seleccionado en esta demostración'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Seleccionado en esta demostración'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Descartar requiere confirmación y Deshacer recupera la propuesta',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: DemoApplicationsPage()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Descartar').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Postulantes (3)'), findsOneWidget);
      await tester.tap(find.text('Descartar').first);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Descartar'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Postulantes (2)'), findsOneWidget);
      await tester.tap(find.text('Deshacer'));
      await tester.pumpAndSettle();
      expect(find.text('Postulantes (3)'), findsOneWidget);
    },
  );

  testWidgets('El panel real no muestra el acceso a propuestas ficticias', (
    tester,
  ) async {
    final store = await ProjectDraftStore.open('usuario-real');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProjectDraftList(store: store)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Probar postulaciones (demo)'), findsNothing);
    expect(store.drafts, isEmpty);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
