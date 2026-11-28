import 'package:app/provider/provider_home_tab.dart';
import 'package:app/provider/provider_wallet_help_tabs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('ProviderHomeTab renders status, accreditation card, and switch',
      (WidgetTester tester) async {
    var navigatedIndex = -1;
    var switchedRole = '';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProviderHomeTab(
            userData: const <String, dynamic>{
              'nombre': 'Roberto',
              'apellidoPaterno': 'Vargas',
              'providerCategory': 'Carpintería, metalmecánica y estructuras',
              'providerProfessions': <String>['Soldador'],
              'providerAvailable': true,
              'providerAccredited': false,
              'providerCoverageAllPeru': true,
            },
            userRoles: const <String>['cliente', 'proveedor'],
            onNavigateTab: (i) => navigatedIndex = i,
            onSwitchRole: (r) => switchedRole = r,
          ),
        ),
      ),
    );

    expect(find.text('Roberto Vargas'), findsOneWidget);
    expect(find.text('Estado: EN LÍNEA (Disponible)'), findsOneWidget);
    expect(find.text('Completa tu acreditación de oficio'), findsOneWidget);

    await tester.tap(find.text('Ir a Modo Cliente'));
    await tester.pump();
    expect(switchedRole, 'cliente');

    await tester.scrollUntilVisible(find.text('Trabajos'), 200);
    await tester.tap(find.text('Trabajos'));
    await tester.pump();
    expect(navigatedIndex, 1);
  });

  testWidgets('Pending tabs and help tab render expected V1 content',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ProviderJobsPendingTab()),
      ),
    );
    expect(find.text('Trabajos disponibles'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ProviderWalletPendingTab()),
      ),
    );
    expect(find.text('Billetera del Proveedor'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ProviderHelpTab()),
      ),
    );
    expect(find.text('Ayuda para el Proveedor'), findsOneWidget);
    await tester.tap(find.text('¿Cómo configuro mi oficio y cobertura?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('hasta 5 profesiones'), findsOneWidget);
  });
}
