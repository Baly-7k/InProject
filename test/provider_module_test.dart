import 'package:app/design/theme.dart';
import 'package:app/provider/provider_home_tab.dart';
import 'package:app/provider/provider_rates_screen.dart';
import 'package:app/provider/provider_wallet_help_tabs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('ProviderHomeTab renders status, cards, and role switch',
      (WidgetTester tester) async {
    var navigatedIndex = -1;
    var switchedRole = '';

    await tester.pumpWidget(
      MaterialApp(
        theme: InProjectTheme.light,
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
              'providerRates': <Map<String, dynamic>>[
                <String, dynamic>{
                  'concept': 'Jornada 8h',
                  'unit': 'Jornada (8h)',
                  'price': 120.0,
                },
              ],
            },
            userRoles: const <String>['cliente', 'proveedor'],
            onNavigateTab: (i) => navigatedIndex = i,
            onSwitchRole: (r) => switchedRole = r,
          ),
        ),
      ),
    );

    expect(find.text('Hola, Roberto Vargas'), findsOneWidget);
    expect(find.text('Estado: EN LÍNEA (Disponible)'), findsOneWidget);
    expect(find.text('Completa tu acreditación de oficio'), findsOneWidget);
    expect(find.text('Tarifas y portafolio de obras'), findsOneWidget);
    expect(find.text('1 tarifa(s) • 0 foto(s) registradas'), findsOneWidget);

    await tester.tap(find.text('Ir a Modo Cliente'));
    await tester.pump();
    expect(switchedRole, 'cliente');

    await tester.scrollUntilVisible(find.text('Trabajos'), 200);
    await tester.tap(find.text('Trabajos'));
    await tester.pump();
    expect(navigatedIndex, 1);
  });

  testWidgets('ProviderPortfolioRatesScreen displays saved rates and empty portfolio',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: InProjectTheme.light,
        home: const ProviderPortfolioRatesScreen(
          userData: <String, dynamic>{
            'providerRates': <Map<String, dynamic>>[
              <String, dynamic>{
                'concept': 'Punto de soldadura',
                'unit': 'punto',
                'price': 35.0,
              },
            ],
          },
        ),
      ),
    );

    expect(find.text('Tarifas y Portafolio'), findsOneWidget);
    expect(find.text('Punto de soldadura'), findsOneWidget);
    expect(find.text('S/ 35.00'), findsOneWidget);
    expect(find.text('Portafolio de obras (0)'), findsOneWidget);

    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Servicio o concepto'),
      'Jornada de trabajo',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Precio referencial (S/)'),
      '100',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Jornada de trabajo'), findsOneWidget);
    expect(find.text('S/ 100.00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pending tabs and help tab render expected V1 content',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: InProjectTheme.light,
        home: const Scaffold(body: ProviderJobsPendingTab()),
      ),
    );
    expect(find.text('Trabajos disponibles'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: InProjectTheme.light,
        home: const Scaffold(body: ProviderWalletPendingTab()),
      ),
    );
    expect(find.text('Billetera del Proveedor'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: InProjectTheme.light,
        home: const Scaffold(body: ProviderHelpTab()),
      ),
    );
    expect(find.text('¿Cómo podemos ayudarte?'), findsOneWidget);
    await tester.tap(find.text('¿Cómo configuro mi oficio y cobertura?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('hasta 5 profesiones'), findsOneWidget);
  });
}
