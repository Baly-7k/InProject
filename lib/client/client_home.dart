import 'dart:async';

import 'package:flutter/material.dart';

import '../panel/dashboard_views.dart';
import 'client_theme.dart';
import 'client_projects.dart';
import 'project_draft_store.dart';
import 'project_draft_screens.dart';
import 'project_request_form.dart';

class ClientHome extends StatefulWidget {
  const ClientHome({
    super.key,
    required this.store,
    required this.projects,
    required this.userName,
    required this.onNavigate,
  });
  final ProjectDraftStore store;
  final ClientProjects? projects;
  final String userName;
  final ValueChanged<int> onNavigate;
  @override
  State<ClientHome> createState() => _ClientHomeState();
}

class _ClientHomeState extends State<ClientHome> {
  final _carousel = PageController();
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
      if (ModalRoute.of(context)?.isCurrent == true &&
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

    _scheduleRotation();
  }

  @override
  void dispose() {
    _rotation?.cancel();
    _carousel.dispose();

    super.dispose();
  }

  Future<void> _create(ProjectDraftStore store, {String? category}) async {
    ProjectDraft? saved;
    await Navigator.of(context).push<void>(
      clientRoute<void>(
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

    final projects = widget.projects;
    widget.onNavigate(1);
    Navigator.of(context).push(
      clientRoute<void>(
        builder: (_) =>
            ProjectDraftDetail(store: store, id: draft.id, projects: projects),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _home(widget.store);
  Widget _home(ProjectDraftStore store) => ListView(
    key: const PageStorageKey('design-home'),
    padding: const EdgeInsets.only(bottom: 24),
    children: [
      Container(
        color: clientPaper,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
        child: Text(
          'Hola, ${widget.userName}',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(color: clientInk),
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
                        backgroundColor: clientAmber,
                        foregroundColor: clientInk,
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
                      foregroundColor: clientInk,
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
                            color: i == _page ? clientAmber : Colors.white70,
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
        child: Card(
          child: ListTile(
            onTap: () => widget.onNavigate(1),
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFEAF0F8),
              child: Icon(Icons.folder_outlined, color: clientInk),
            ),
            title: const Text('Mis proyectos'),
            subtitle: ListenableBuilder(
              listenable: store,
              builder: (_, _) {
                final count = store.drafts.length;
                return Text(
                  count == 0
                      ? 'Revisa tus solicitudes y postulaciones'
                      : count == 1
                      ? '1 borrador para continuar'
                      : '$count borradores para continuar',
                );
              },
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rubros técnicos',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            const Text(
              'Elige un rubro para empezar tu solicitud.',
              style: TextStyle(color: Color(0xFF526578)),
            ),
          ],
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
                for (final (index, category) in technicalCategories.indexed)
                  SizedBox(
                    width: single ? box.maxWidth : (box.maxWidth - 10) / 2,
                    child: Material(
                      color: clientInk,
                      borderRadius: BorderRadius.circular(18),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _create(store, category: category.title),
                        child: Stack(
                          fit: StackFit.passthrough,
                          alignment: Alignment.bottomLeft,
                          children: [
                            Positioned.fill(
                              child: _CategoryPhoto(index: index),
                            ),
                            const Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    stops: [0.24, 0.64, 1],
                                    colors: [
                                      Colors.transparent,
                                      Color(0x9E10253E),
                                      Color(0xFF10253E),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: single ? 144 : 122,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.end,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      13,
                                      65,
                                      13,
                                      13,
                                    ),
                                    child: Text(
                                      category.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        fontSize: 15,
                                        height: 1.25,
                                      ),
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
              ],
            );
          },
        ),
      ),
    ],
  );
}

class _CategoryPhoto extends StatelessWidget {
  const _CategoryPhoto({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.cover,
    clipBehavior: Clip.hardEdge,
    child: SizedBox.square(
      dimension: 512,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment((index % 3 - 1).toDouble(), index < 3 ? -1 : 1),
          minWidth: 1536,
          maxWidth: 1536,
          minHeight: 1024,
          maxHeight: 1024,
          child: Image.asset(
            'assets/design/rubros.png',
            excludeFromSemantics: true,
          ),
        ),
      ),
    ),
  );
}
