import 'package:app/design/catalog.dart';
import 'package:app/main_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final title in DesignCatalog.groups.values.expand((titles) => titles)) {
    testWidgets('Catálogo móvil abre y cierra: $title', (tester) async {
      tester.view.physicalSize = const Size(375, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const InProjectDesignApp());
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(title),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(find.text(title)),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final back = find.byType(BackButton).first;
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.text('Diseño de INPROYECT'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
