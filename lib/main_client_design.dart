import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:material_ui/material_ui.dart'
    as design_material
    show GlobalMaterialLocalizations;

import 'client/demo_applications.dart';
import 'client/project_draft_store.dart';
import 'client/project_request_form.dart';
import 'panel/dashboard_views.dart';

const _ink = Color(0xFF10253E);
const _paper = Color(0xFFF5F7FA);
const _amber = Color(0xFFFFAB40);

void main() => runApp(const ClientDesignApp());

class ClientDesignApp extends StatelessWidget {
  const ClientDesignApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: _ink).copyWith(
      primary: _ink,
      secondary: _amber,
      surface: _paper,
      onSurface: _ink,
    );
    const heading = TextStyle(fontWeight: FontWeight.w700, height: 1.2);
    return MaterialApp(
      title: 'InProject Diseño',
      debugShowCheckedModeBanner: false,
      locale: const Locale('es', 'PE'),
      supportedLocales: const [Locale('es', 'PE'), Locale('en', 'US')],
      localizationsDelegates: const [
        design_material.GlobalMaterialLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: ThemeData(
        fontFamily: 'Manrope',
        colorScheme: scheme,
        scaffoldBackgroundColor: _paper,
        appBarTheme: const AppBarTheme(
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _ink,
          ),
          backgroundColor: Colors.white,
          foregroundColor: _ink,
        ),
        textTheme: TextTheme(
          headlineMedium: heading.copyWith(fontSize: 24),
          headlineSmall: heading.copyWith(fontSize: 20),
          bodyMedium: const TextStyle(fontSize: 14, height: 1.4),
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: Color(0xFFFFE6C3),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFDDE4ED)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFC4D0DE)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      home: const _DesignHome(),
    );
  }
}

class _DesignHome extends StatefulWidget {
  const _DesignHome();

  @override
  State<_DesignHome> createState() => _DesignHomeState();
}

class _DesignHomeState extends State<_DesignHome> {
  final _carousel = PageController(viewportFraction: 1);
  ProjectDraftStore? _store;
  bool _storageError = false;
  int _tab = 0;
  int _page = 0;
  Timer? _rotation;

  void _nextSlide() {
    if (!_carousel.hasClients || _carousel.position.isScrollingNotifier.value) {
      return;
    }
    _carousel.nextPage(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOut,
    );
  }

  void _scheduleRotation() {
    _rotation?.cancel();
    _rotation = Timer(const Duration(seconds: 5), () {
      if (_tab == 0 &&
          ModalRoute.of(context)?.isCurrent == true &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          !MediaQuery.disableAnimationsOf(context)) {
        _nextSlide();
      }
      _scheduleRotation();
    });
  }

  @override
  void initState() {
    super.initState();
    _openStore();
    _scheduleRotation();
  }

  Future<void> _openStore() async {
    try {
      final store = await ProjectDraftStore.open('client_design');
      if (mounted) {
        setState(() => _store = store);
      } else {
        store.dispose();
      }
    } catch (_) {
      if (mounted) setState(() => _storageError = true);
    }
  }

  @override
  void dispose() {
    _rotation?.cancel();
    _carousel.dispose();
    _store?.dispose();
    super.dispose();
  }

  Future<void> _create(ProjectDraftStore store, {String? category}) async {
    ProjectDraft? saved;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ProjectDraftForm(
          store: store,
          initialCategory: category,
          onSaved: (draft) => saved = draft,
          pinActions: true,
        ),
      ),
    );
    final draft = saved;
    if (draft == null || !mounted) return;
    setState(() => _tab = 1);
    _openDraft(draft);
  }

  void _openDraft(ProjectDraft draft) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => _DesignReview(draft: draft)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _ink,
        foregroundColor: Colors.white,
        title: const Text.rich(
          TextSpan(
            text: 'In',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: Colors.white,
              fontSize: 22,
            ),
            children: [
              TextSpan(
                text: 'Project',
                style: TextStyle(color: _amber),
              ),
            ],
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 20),
            child: Text(
              'Demo',
              style: TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (tab) => setState(() => _tab = tab),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            label: 'Proyectos',
          ),
        ],
      ),
      body: switch (store) {
        null when _storageError => const Center(
          child: Text('No se pudieron abrir los borradores locales.'),
        ),
        null => const Center(child: CircularProgressIndicator()),
        _ when _tab == 0 => _home(store),
        _ => _projects(store),
      },
    );
  }

  Widget _home(ProjectDraftStore store) => ListView(
    key: const PageStorageKey('design-home'),
    padding: const EdgeInsets.only(bottom: 24),
    children: [
      Container(
        color: _ink,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        child: Text(
          'Hola, Sergio',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(color: Colors.white),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: 212,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Listener(
                    onPointerDown: (_) => _rotation?.cancel(),
                    onPointerUp: (_) => _scheduleRotation(),
                    onPointerCancel: (_) => _scheduleRotation(),
                    child: PageView.builder(
                      controller: _carousel,
                      onPageChanged: (index) =>
                          setState(() => _page = index % 3),
                      itemBuilder: (context, index) {
                        const slides = [
                          (photo: 'obra', title: '¿Qué necesitas\nhacer?'),
                          (photo: 'sala', title: 'Renueva tu\nespacio'),
                          (
                            photo: 'planos',
                            title: 'Planifica tu\npróxima obra',
                          ),
                        ];
                        final slide = slides[index % slides.length];
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              'assets/design/${slide.photo}.jpg',
                              fit: BoxFit.cover,
                            ),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xF508203B),
                                    Color(0xAF08203B),
                                    Color(0x2908203B),
                                  ],
                                  stops: [0, .54, 1],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                18,
                                22,
                                102,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    slide.title,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 25,
                                      height: 1.14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  bottom: 40,
                  right: 64,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _amber,
                        foregroundColor: _ink,
                      ),
                      onPressed: () => _create(store),
                      icon: const Icon(Icons.add),
                      label: const Text('Crear proyecto'),
                    ),
                  ),
                ),
                Positioned(
                  right: 10,
                  bottom: 40,
                  child: IconButton.filled(
                    tooltip: 'Siguiente anuncio',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: _ink,
                    ),
                    onPressed: _nextSlide,
                    icon: const Icon(Icons.arrow_forward_rounded),
                  ),
                ),
                Positioned(
                  left: 20,
                  bottom: 16,
                  child: Row(
                    children: [
                      for (var i = 0; i < 3; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.only(right: 5),
                          width: i == _page ? 24 : 7,
                          height: 6,
                          decoration: BoxDecoration(
                            color: i == _page ? _amber : Colors.white70,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: _exampleProject(),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
        child: Text(
          'Rubros técnicos',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: LayoutBuilder(
          builder: (context, box) {
            final single =
                box.maxWidth < 310 ||
                MediaQuery.textScalerOf(context).scale(1) > 1.2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final category in technicalCategories)
                  SizedBox(
                    width: single ? box.maxWidth : (box.maxWidth - 10) / 2,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                        minimumSize: const Size(0, 72),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFDDE4ED)),
                      ),
                      onPressed: () => _create(store, category: category.title),
                      child: Row(
                        children: [
                          Icon(
                            category.icon,
                            color: const Color(0xFFAB5200),
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              category.title,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ],
  );

  Widget _exampleProject() => Card(
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      contentPadding: const EdgeInsets.all(12),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.asset(
          'assets/design/obra.jpg',
          width: 52,
          height: 56,
          fit: BoxFit.cover,
        ),
      ),
      title: const Text(
        'Techo metálico y rejas de cochera',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: const Text(
        'Ver 3 postulantes de ejemplo',
        style: TextStyle(color: Color(0xFF145996), fontWeight: FontWeight.w600),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => openDemoApplications(context),
    ),
  );

  Widget _projects(ProjectDraftStore store) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final drafts = store.drafts;
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Mis proyectos',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _create(store),
            icon: const Icon(Icons.add),
            label: const Text('Crear proyecto'),
          ),
          const SizedBox(height: 24),
          Text(
            'Con postulantes',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          _exampleProject(),
          const SizedBox(height: 24),
          Text(
            'Borradores (${drafts.length})',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          if (drafts.isEmpty)
            const Text(
              'Aquí aparecerán los proyectos que guardes en este celular.',
            ),
          for (final draft in drafts)
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFFE8C6),
                  foregroundColor: _ink,
                  child: Icon(Icons.edit_note),
                ),
                title: Text(
                  draft.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('${draft.category}\n${draft.location}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openDraft(draft),
              ),
            ),
        ],
      );
    },
  );
}

class _DesignReview extends StatelessWidget {
  const _DesignReview({required this.draft});

  final ProjectDraft draft;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Revisar solicitud')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(draft.title, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(draft.location, style: const TextStyle(color: Color(0xFF526578))),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  draft.category,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(draft.description),
                const Divider(height: 28),
                if (draft.requestDetails case final details?) ...[
                  _ReviewRow('Especialidad', details.specialties.join(', ')),
                  _ReviewRow('Provincia', details.province ?? 'Por definir'),
                  _ReviewRow('Cobertura', details.coverage.label),
                  _ReviewRow('Modalidad', details.requestType.label),
                  _ReviewRow('Proveedor', details.providerType.label),
                ],
                _ReviewRow(
                  'Presupuesto',
                  draft.budget == null
                      ? 'Por definir'
                      : 'S/ ${draft.budget!.toStringAsFixed(2)}',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              settings: const RouteSettings(name: demoApplicationsRoute),
              builder: (_) => DemoApplicationsPage(
                projectTitle: draft.title,
                projectLocation: draft.location,
              ),
            ),
          ),
          icon: const Icon(Icons.groups_outlined),
          label: const Text('Ver postulantes de ejemplo'),
        ),
      ],
    ),
  );
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(label, style: const TextStyle(color: Color(0xFF526578))),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
