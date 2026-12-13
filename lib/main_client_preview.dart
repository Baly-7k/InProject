import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n
    show GlobalMaterialLocalizations;
import 'package:material_ui/material_ui.dart';

import 'client/client_area.dart';
import 'panel/dashboard_views.dart';

void main() => runApp(const ClientPreview());

class ClientPreview extends StatelessWidget {
  const ClientPreview({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'InProject · Cliente',
    debugShowCheckedModeBanner: false,
    localizationsDelegates: const [
      flutter_l10n.GlobalMaterialLocalizations.delegate,
    ],
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: panelNavy),
      useMaterial3: true,
    ),
    home: const _ClientPreviewHome(),
  );
}

class _ClientPreviewHome extends StatefulWidget {
  const _ClientPreviewHome();
  @override
  State<_ClientPreviewHome> createState() => _ClientPreviewHomeState();
}

class _ClientPreviewHomeState extends State<_ClientPreviewHome> {
  int _index = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('InProject · Cliente'),
      backgroundColor: panelNavy,
      foregroundColor: Colors.white,
    ),
    body: Column(
      children: [
        const ColoredBox(
          color: Color(0xFFFFF1CB),
          child: Padding(
            padding: EdgeInsets.all(10),
            child: SizedBox(
              width: double.infinity,
              child: Text(
                'Vista previa · Borradores locales · Sin Firebase',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
        Expanded(
          child: ClientArea(
            index: _index,
            userName: 'Sergio',
            accountId: '__preview_cliente__',
            showDemo: true,
            onNavigate: (index) => setState(() => _index = index),
          ),
        ),
      ],
    ),
    bottomNavigationBar: BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      currentIndex: _index,
      selectedItemColor: panelNavy,
      unselectedItemColor: Colors.blueGrey,
      onTap: (index) => setState(() => _index = index),
      items: panelDestinations,
    ),
  );
}
