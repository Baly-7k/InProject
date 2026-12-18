import 'package:app/design/theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:app/provider/provider_accreditation_screen.dart';
import 'package:app/provider/provider_catalog.dart';
import 'package:app/provider/provider_home_tab.dart';
import 'package:app/provider/provider_jobs_tab.dart';
import 'package:app/provider/provider_notifications.dart';
import 'package:app/provider/provider_public_profile_screen.dart';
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

    await tester.tap(find.byTooltip('Siguiente'));
    await tester.pumpAndSettle();
    expect(find.text('Postula a proyectos publicados'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Trabajos'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Trabajos'));
    await tester.pumpAndSettle();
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

  testWidgets('ProviderJobsTab simulates viewing detail, applying, and withdrawing',
      (WidgetTester tester) async {
    final store = ProviderJobsDemoStore();

    await tester.pumpWidget(
      MaterialApp(
        theme: InProjectTheme.light,
        home: Scaffold(
          body: ProviderJobsTab(
            store: store,
            userData: const <String, dynamic>{
              'providerCategory': 'Carpintería, metalmecánica y estructuras',
              'providerRates': <Map<String, dynamic>>[
                <String, dynamic>{
                  'concept': 'Jornada 8h',
                  'unit': 'Jornada (8h)',
                  'price': 120.0,
                },
              ],
            },
          ),
        ),
      ),
    );

    expect(find.text('Trabajos disponibles'), findsOneWidget);
    expect(find.text('Techo metálico y rejas de cochera'), findsOneWidget);
    expect(find.text('Acorde a tu rubro'), findsOneWidget);
    expect(find.text('Disponibles (4)'), findsOneWidget);
    expect(find.text('Postuladas (0)'), findsOneWidget);

    // Filtrar por rubro del proveedor
    await tester.tap(find.text('Acorde a mi rubro'));
    await tester.pumpAndSettle();
    expect(find.text('Techo metálico y rejas de cochera'), findsOneWidget);
    expect(find.text('Tablero eléctrico y 6 tomacorrientes dobles'), findsNothing);

    await tester.tap(find.text('Todas las categorías'));
    await tester.pumpAndSettle();

    // Abrir detalle del primer trabajo y postular desde ahí
    await tester.ensureVisible(find.text('Ver detalle').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver detalle').first);
    await tester.pumpAndSettle();
    expect(find.text('Detalle del trabajo'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Postular a este trabajo'), 250);
    await tester.tap(find.text('Postular a este trabajo'));
    await tester.pumpAndSettle();

    expect(find.text('Postular al trabajo'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Propuesta o mensaje para el cliente',
      ),
      'Incluye soldadura certificada, materiales anticorrosivos y garantía.',
    );
    await tester.tap(find.text('Enviar postulación'));
    await tester.pumpAndSettle();

    expect(find.text('Tu postulación fue enviada'), findsOneWidget);

    // Regresar al listado y revisar pestaña Postuladas
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Postuladas (1)'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Postuladas (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Postuladas (1)'), findsOneWidget);

    await tester.tap(find.text('Postuladas (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Postulación enviada • En revisión'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Retirar postulación'));
    await tester.tap(find.text('Retirar postulación'));
    await tester.pumpAndSettle();
    expect(find.text('Postuladas (0)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'ProviderUserData and PortfolioItem support nested proveedor and imageUrl',
      (WidgetTester tester) async {
    final parsed = ProviderUserData.fromUserData(const <String, dynamic>{
      'proveedor': <String, dynamic>{
        'category': 'Instalaciones eléctricas y electrónicas',
        'professions': <String>['Electricista'],
        'coverageAllPeru': false,
        'departments': <String>['Arequipa'],
        'districts': 'Cayma',
        'accredited': true,
        'available': false,
        'rates': <Map<String, dynamic>>[
          <String, dynamic>{'concept': 'Punto', 'unit': 'punto', 'price': 40.0},
        ],
        'portfolio': <Map<String, dynamic>>[
          <String, dynamic>{
            'title': 'Tablero trifásico',
            'description': 'Obra en Cayma',
            'imageUrl': 'https://example.com/obra.jpg',
          },
          <String, dynamic>{
            'title': 'Obra legacy',
            'description': '',
            'imageBase64': 'legacy_b64',
          },
        ],
      },
    });

    expect(parsed.category, 'Instalaciones eléctricas y electrónicas');
    expect(parsed.professions, <String>['Electricista']);
    expect(parsed.accredited, isTrue);
    expect(parsed.available, isFalse);
    expect(parsed.rates.single.concept, 'Punto');
    expect(parsed.portfolio.length, 2);
    expect(parsed.portfolio.first.imageUrl, 'https://example.com/obra.jpg');
    expect(parsed.portfolio.first.toMap().containsKey('imageBase64'), isFalse);
    expect(parsed.portfolio.last.imageUrl, 'legacy_b64');

    await tester.pumpWidget(
      MaterialApp(
        theme: InProjectTheme.light,
        home: const ProviderAccreditationScreen(
          userData: <String, dynamic>{
            'proveedor': <String, dynamic>{
              'category': 'Albañilería y obra gruesa',
              'professions': <String>['Albañil'],
              'departments': <String>['Lima'],
            },
            'documentos': <String, dynamic>{
              'dni_anverso': 'https://example.com/dni1.jpg',
            },
          },
        ),
      ),
    );
    expect(find.text('Acreditación de Proveedor'), findsOneWidget);
    expect(find.text('Seleccionadas (1/5): Albañil'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'ProviderPublicProfileScreen and Resolver pendiente render cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: InProjectTheme.light,
        home: const ProviderPublicProfileScreen(
          userData: <String, dynamic>{
            'nombre': 'Andy',
            'apellidoPaterno': 'Manchego',
            'walletBalanceCents': 5000,
            'documentos': <String, dynamic>{
              'dni_anverso': 'https://example.com/dni1.jpg',
              'dni_reverso': 'https://example.com/dni2.jpg',
            },
            'proveedor': <String, dynamic>{
              'category': 'Instalaciones eléctricas y electrónicas',
              'professions': <String>['Electricista'],
              'departments': <String>['Lima'],
              'available': true,
              'rates': <Map<String, dynamic>>[
                <String, dynamic>{
                  'concept': 'Jornada 8h',
                  'unit': 'Jornada (8h)',
                  'price': 140.0,
                },
              ],
            },
          },
        ),
      ),
    );

    expect(find.text('Cómo me ven los clientes'), findsOneWidget);
    expect(find.text('Identidad Verificada'), findsOneWidget);
    expect(find.text('Garantía de liquidez'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Jornada 8h (Jornada (8h))'),
      250,
    );
    expect(find.text('Jornada 8h (Jornada (8h))'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: InProjectTheme.light,
        home: Scaffold(
          body: ProviderJobsTab(
            store: ProviderJobsDemoStore(),
            userData: const <String, dynamic>{},
          ),
        ),
      ),
    );

    expect(find.text('Resolver pendiente'), findsOneWidget);
    expect(find.text('Visita técnica'), findsWidgets);
    expect(find.text('Quedan 22 h'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Firestore models, category matching, and provider snapshot mapping',
      () {
    final expiresAt = DateTime.now().add(const Duration(hours: 20));
    final job = ProviderJobOpportunity.fromFirestore(
      'proj_prueba_1',
      <String, dynamic>{
        'title': 'PRUEBA CLIENTE',
        'category': 'Soldadura y estructuras',
        'department': 'Arequipa',
        'province': 'Arequipa',
        'district': 'Paucarpata',
        'publicLocation': 'Paucarpata, Arequipa',
        'serviceMode': 'visita_tecnica',
        'providerTypeTarget': 'empresas',
        'budgetCents': 185000,
        'expiresAt': Timestamp.fromDate(expiresAt),
        'specialties': <String>['Montajista de estructuras'],
      },
    );

    expect(job.id, 'proj_prueba_1');
    expect(job.title, 'PRUEBA CLIENTE');
    expect(job.category, 'Soldadura y estructuras');
    expect(job.publicLocation, 'Paucarpata, Arequipa');
    expect(job.serviceMode, 'visita_tecnica');
    expect(job.serviceModeLabel, 'Visita técnica');
    expect(job.providerTypeTarget, 'Empresas');
    expect(job.budgetCents, 185000);
    expect(job.isLiveFirestore, isTrue);
    expect(
      job.requirements.join(' '),
      contains('Montajista de estructuras'),
    );
    expect(job.formattedBudget, contains('1850'));
    expect(job.remainingTime, contains('h'));

    final app = ProviderJobApplication.fromFirestore(
      'proj_prueba_1',
      <String, dynamic>{
        'quotedAmountCents': 180000,
        'estimatedDuration': '4 días',
        'message': 'Incluye visita técnica y materiales base.',
        'status': 'submitted',
      },
    );

    expect(app.projectId, 'proj_prueba_1');
    expect(app.quotedAmountCents, 180000);
    expect(app.estimatedDuration, '4 días');
    expect(app.message, 'Incluye visita técnica y materiales base.');
    expect(app.status, 'submitted');

    expect(
      providerCategoriesMatch(
        'Soldadura y estructuras',
        'Carpintería, metalmecánica y estructuras',
      ),
      isTrue,
    );
    expect(
      providerCategoriesMatch(
        'Soldadura y estructuras',
        'Instalaciones sanitarias y gasfitería',
      ),
      isFalse,
    );

    final snapshot = buildProviderSnapshot(<String, dynamic>{
      'nombre': 'Andy',
      'apellidoPaterno': 'Manchego',
      'proveedor': <String, dynamic>{
        'category': 'Carpintería, metalmecánica y estructuras',
        'professions': <String>['Soldador', 'Herrero'],
        'department': 'Arequipa',
        'province': 'Arequipa',
        'district': 'Paucarpata',
      },
    });

    expect(snapshot['displayName'], contains('Andy'));
    expect(snapshot['specialties'], isA<List<dynamic>>());
    expect(snapshot['department'], 'Arequipa');
    expect(snapshot['province'], 'Arequipa');
    expect(snapshot['district'], 'Paucarpata');
  });

  testWidgets(
      'ProviderNotificationCenter detects client decision and renders chat banner + bell badge',
      (WidgetTester tester) async {
    final center = ProviderNotificationCenter(enablePlatformPlugin: false);
    addTearDown(center.dispose);

    // Submitted aún no dispara notificación
    expect(
      center.processApplicationSnapshot(
        projectId: 'proj_prueba_1',
        projectTitle: 'PRUEBA CLIENTE',
        status: 'submitted',
        quotedAmountCents: 100000,
      ),
      isFalse,
    );
    expect(center.unreadCount, 0);

    // Al cambiar a accepted sí dispara una sola vez
    expect(
      center.processApplicationSnapshot(
        projectId: 'proj_prueba_1',
        projectTitle: 'PRUEBA CLIENTE',
        status: 'accepted',
        quotedAmountCents: 100000,
      ),
      isTrue,
    );
    // Repetir el mismo snapshot no duplica alerta
    expect(
      center.processApplicationSnapshot(
        projectId: 'proj_prueba_1',
        projectTitle: 'PRUEBA CLIENTE',
        status: 'accepted',
        quotedAmountCents: 100000,
      ),
      isFalse,
    );
    expect(center.unreadCount, 1);
    expect(center.activeBanner, isNotNull);

    var tappedNotification = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: InProjectTheme.light,
        home: Scaffold(
          appBar: AppBar(
            actions: <Widget>[
              ProviderNotificationsBellButton(
                center: center,
                onPressed: () {},
              ),
            ],
          ),
          body: Stack(
            children: <Widget>[
              const SizedBox.expand(),
              if (center.activeBanner != null)
                ProviderChatNotificationBanner(
                  notification: center.activeBanner!,
                  onTap: () {
                    center.markAsRead(center.activeBanner!.id);
                    tappedNotification = true;
                  },
                  onDismiss: center.dismissBanner,
                ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('1'), findsOneWidget);
    expect(
      find.text('¡Postulación aceptada! · PRUEBA CLIENTE'),
      findsOneWidget,
    );

    await tester.tap(find.text('¡Postulación aceptada! · PRUEBA CLIENTE'));
    await tester.pump();
    expect(tappedNotification, isTrue);
    expect(center.unreadCount, 0);
    expect(center.activeBanner, isNull);
  });
}
