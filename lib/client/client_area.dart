import 'client_home.dart';
import 'client_theme.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../panel/dashboard_views.dart';
import 'client_projects.dart';
import 'project_draft_store.dart';
import 'project_draft_screens.dart';

class ClientArea extends StatefulWidget {
  const ClientArea({
    super.key,
    required this.index,
    required this.userName,
    required this.accountId,
    required this.onNavigate,
    this.showDemo = false,
  });
  final int index;
  final String userName;
  final String accountId;
  final ValueChanged<int> onNavigate;
  final bool showDemo;
  @override
  State<ClientArea> createState() => _ClientAreaState();
}

class _ClientAreaState extends State<ClientArea> {
  ProjectDraftStore? _store;
  ClientProjects? _projects;
  bool _failed = false;
  int _loadVersion = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ClientArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.accountId != widget.accountId ||
        oldWidget.showDemo != widget.showDemo) {
      _store?.dispose();
      _store = null;
      _projects = null;
      _failed = false;
      _load();
    }
  }

  Future<void> _load() async {
    final version = ++_loadVersion;
    try {
      final store = await ProjectDraftStore.open(widget.accountId);
      if (!mounted || version != _loadVersion) {
        store.dispose();
        return;
      }
      setState(() {
        _store = store;
        if (!widget.showDemo &&
            Firebase.app().options.projectId == 'inproject-3593e') {
          _projects = ClientProjects(widget.accountId);
        }
        _failed = false;
      });
    } catch (_) {
      if (mounted && version == _loadVersion) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _store?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(data: clientTheme, child: _section());
  }

  Widget _section() {
    if (widget.index != 1 && (widget.index != 0 || widget.showDemo)) {
      return DashboardSection(
        index: widget.index,
        userName: widget.userName,
        onNavigate: widget.onNavigate,
      );
    }
    if (_failed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'No pudimos abrir tus borradores. No se han reemplazado tus datos.',
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () {
                  setState(() => _failed = false);
                  _load();
                },
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (_store == null) return const Center(child: CircularProgressIndicator());
    if (widget.index == 0) {
      return ClientHome(
        store: _store!,
        projects: _projects,
        userName: widget.userName,
        onNavigate: widget.onNavigate,
      );
    }
    return ProjectDraftList(
      key: ValueKey(widget.accountId),
      store: _store!,
      projects: _projects,
      showDemo: widget.showDemo,
    );
  }
}
