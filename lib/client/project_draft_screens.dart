import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../panel/dashboard_views.dart';
import 'client_projects.dart';
import 'project_draft_store.dart';
import 'project_request_form.dart';
import 'project_applications_page.dart';
import 'demo_applications.dart';

class ProjectDraftList extends StatelessWidget {
  const ProjectDraftList({
    super.key,
    required this.store,
    this.projects,
    this.showDemo = false,
  });
  final ProjectDraftStore store;
  final ClientProjects? projects;
  final bool showDemo;

  @override
  Widget build(BuildContext context) => projects == null
      ? _buildList()
      : StreamBuilder(
          stream: projects!.published,
          builder: (context, snapshot) => _buildList(
            published: snapshot.data ?? const [],
            remoteError: snapshot.hasError,
            loading: snapshot.connectionState == ConnectionState.waiting,
          ),
        );

  Widget _buildList({
    List<QueryDocumentSnapshot<Map<String, dynamic>>> published = const [],
    bool remoteError = false,
    bool loading = false,
  }) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final publishedIds = published.map((doc) => doc.id).toSet();
      final drafts = store.drafts
          .where((draft) => !publishedIds.contains(projects?.projectId(draft)))
          .toList();
      return ColoredBox(
        color: panelBackground,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Mis proyectos',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: panelNavy,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Prepara los datos del servicio que necesitas contratar.',
            ),
            const SizedBox(height: 16),
            const _LocalNotice(),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: panelNavy,
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ProjectDraftForm(store: store),
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Crear proyecto'),
            ),
            const SizedBox(height: 24),
            if (projects != null) ...[
              Text(
                'Solicitudes enviadas',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (loading) const LinearProgressIndicator(),
              if (remoteError)
                const Text('No se pudieron cargar tus solicitudes enviadas.'),
              if (!loading && !remoteError && published.isEmpty)
                const Text('Aún no hay solicitudes enviadas.'),
              for (final project in published)
                _PublishedProjectTile(project: project),
              const SizedBox(height: 24),
              Text('Borradores', style: Theme.of(context).textTheme.titleLarge),
            ],
            if (showDemo) ...[
              Card(
                color: const Color(0xFFE8EFF9),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recorrido de postulaciones',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: panelNavy,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Explora candidatos, revisa su perfil y confirma una selección con datos de ejemplo. Esta demostración es independiente de tus borradores.',
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => openDemoApplications(context),
                        icon: const Icon(Icons.groups_outlined),
                        label: const Text('Probar postulaciones (demo)'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
            if (drafts.isEmpty) ...[
              const SizedBox(height: 32),
              const Icon(
                Icons.assignment_outlined,
                size: 64,
                color: Color(0xFF8392A7),
              ),
              const SizedBox(height: 16),
              const Text(
                'Todavía no tienes borradores',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  color: panelNavy,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Crea tu primer proyecto y completa la información antes de publicarlo.',
                textAlign: TextAlign.center,
              ),
            ],
            for (final draft in drafts)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                color: Colors.white,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  isThreeLine: true,
                  leading: const Icon(
                    Icons.description_outlined,
                    color: panelNavy,
                  ),
                  title: Text(
                    draft.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${draft.category}\n${draft.location}\n${draft.statusLabel}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ProjectDraftDetail(
                        store: store,
                        id: draft.id,
                        projects: projects,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _LocalNotice extends StatelessWidget {
  const _LocalNotice();
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF1CB),
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Text(
      'Guardado solo en este dispositivo. Aún no se publica ni se envía a profesionales.',
      style: TextStyle(color: panelNavy, height: 1.4),
    ),
  );
}

class ProjectDraftDetail extends StatefulWidget {
  const ProjectDraftDetail({
    super.key,
    required this.store,
    required this.id,
    this.projects,
  });
  final ProjectDraftStore store;
  final String id;
  final ClientProjects? projects;

  @override
  State<ProjectDraftDetail> createState() => _ProjectDraftDetailState();
}

class _ProjectDraftDetailState extends State<ProjectDraftDetail> {
  bool _publishing = false;
  bool _submitted = false;
  String? _submissionError;

  Future<void> _publish(ProjectDraft draft, ClientProjects projects) async {
    if (_publishing) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enviar a revisión'),
        content: const Text(
          'Tu solicitud se envía a moderación. Si se aprueba y publica, estará vigente durante 24 horas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Enviar a revisión'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _publishing) return;
    setState(() {
      _publishing = true;
      _submissionError = null;
    });
    try {
      await widget.store.publish(draft, projects.submitForReview);
      if (!mounted) return;
      setState(() {
        _submitted = true;
        _publishing = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.of(context).pop();
        }
      });
    } on StateError catch (error) {
      if (mounted) _showPublishMessage(error.message);
    } on FirebaseException catch (error) {
      if (mounted) {
        _showPublishMessage(
          error.code == 'permission-denied'
              ? 'El envío a revisión aún no está habilitado. Conservamos tu borrador.'
              : 'No pudimos confirmar el envío. Revisa tu conexión y reintenta.',
        );
      }
    } finally {
      if (mounted && _publishing) setState(() => _publishing = false);
    }
  }

  void _showPublishMessage(String message) {
    setState(() => _submissionError = message);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final store = widget.store;
      final projects = widget.projects;
      final draft = store.drafts
          .where((draft) => draft.id == widget.id)
          .firstOrNull;
      return PopScope(
        canPop: !_publishing,
        child: Scaffold(
          backgroundColor: panelBackground,
          appBar: AppBar(
            title: const Text('Detalle del proyecto'),
            backgroundColor: panelNavy,
            foregroundColor: Colors.white,
          ),
          body: draft == null
              ? Center(
                  child: Text(
                    _submitted
                        ? 'Solicitud enviada a revisión.'
                        : _publishing
                        ? 'Confirmando el envío…'
                        : 'Este borrador ya no está disponible.',
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    const _LocalNotice(),
                    const SizedBox(height: 24),
                    Text(
                      draft.title,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: panelNavy,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _DetailField(label: 'Estado', value: draft.statusLabel),
                    _DetailField(label: 'Rubro técnico', value: draft.category),
                    if (draft.requestDetails case final details?)
                      ..._requestFields(details),
                    _DetailField(label: 'Ubicación', value: draft.location),
                    _DetailField(
                      label: 'Descripción del trabajo',
                      value: draft.description,
                    ),
                    _DetailField(
                      label: 'Presupuesto referencial',
                      value: draft.budget == null
                          ? 'Por definir'
                          : 'S/ ${draft.budget!.toStringAsFixed(2)}',
                    ),
                    const SizedBox(height: 12),
                    if (draft.requestDetails?.hasLocation != true) ...[
                      const Text(
                        'Completa la especialidad, cobertura y tipo de solicitud para continuar.',
                      ),
                      const SizedBox(height: 12),
                    ] else if (!draft.isReady) ...[
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: panelNavy,
                          minimumSize: const Size.fromHeight(50),
                        ),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                ProjectReviewScreen(store: store, draft: draft),
                          ),
                        ),
                        icon: const Icon(Icons.fact_check_outlined),
                        label: const Text('Revisar solicitud'),
                      ),
                      const SizedBox(height: 12),
                    ] else if (projects != null) ...[
                      if (_submissionError case final error?)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            error,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      FilledButton.icon(
                        onPressed: _publishing
                            ? null
                            : () => _publish(draft, projects),
                        icon: const Icon(Icons.publish),
                        label: Text(
                          _publishing ? 'Enviando…' : 'Enviar a revisión',
                        ),
                      ),
                      const SizedBox(height: 12),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2F4EC),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Datos revisados. El envío a moderación se realiza desde la app conectada a Firebase.',
                          style: TextStyle(color: panelNavy, height: 1.5),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    OutlinedButton.icon(
                      onPressed: _publishing
                          ? null
                          : () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ProjectDraftForm(
                                  store: store,
                                  draft: draft,
                                ),
                              ),
                            ),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Editar borrador'),
                    ),
                  ],
                ),
        ),
      );
    },
  );
}

class _PublishedProjectTile extends StatelessWidget {
  const _PublishedProjectTile({required this.project});

  final QueryDocumentSnapshot<Map<String, dynamic>> project;

  @override
  Widget build(BuildContext context) {
    final data = project.data();
    final status = switch (data['status']) {
      'closed' => 'Cerrado',
      'pending_review' => 'Pendiente de revisión',
      'rejected' => 'Observado',
      'published' => 'Publicado',
      _ => 'En seguimiento',
    };
    final budget = data['budgetCents'] as num?;
    return Card(
      child: ExpansionTile(
        title: Text(data['title'] as String),
        subtitle: Text('${data['category']} · $status'),
        childrenPadding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          if (data['status'] == 'published')
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      ProjectApplicationsPage(project: project.reference),
                ),
              ),
              child: const Text('Ver postulaciones'),
            ),
          _DetailField(
            label: 'Zona pública',
            value: data['publicLocation'] as String,
          ),
          _DetailField(
            label: 'Descripción',
            value: data['description'] as String,
          ),
          _DetailField(
            label: 'Presupuesto referencial',
            value: budget == null
                ? 'Por definir'
                : 'S/ ${(budget / 100).toStringAsFixed(2)}',
          ),
        ],
      ),
    );
  }
}

class ProjectReviewScreen extends StatefulWidget {
  const ProjectReviewScreen({
    super.key,
    required this.store,
    required this.draft,
  });
  final ProjectDraftStore store;
  final ProjectDraft draft;
  @override
  State<ProjectReviewScreen> createState() => _ProjectReviewScreenState();
}

class _ProjectReviewScreenState extends State<ProjectReviewScreen> {
  bool _accepted = false;
  bool _saving = false;
  String? _error;

  Future<void> _confirm() async {
    if (!_accepted || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.store.markReady(
        widget.draft.id,
        expectedUpdatedAt: widget.draft.updatedAt,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } on StateError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'No se pudo guardar la revisión. El proyecto conserva su estado anterior.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: panelBackground,
        appBar: AppBar(
          title: const Text('Revisar proyecto'),
          backgroundColor: panelNavy,
          foregroundColor: Colors.white,
        ),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'Verifica la información',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: panelNavy,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Revisa estos datos antes de enviar la solicitud a moderación.',
              style: TextStyle(height: 1.5),
            ),
            const SizedBox(height: 24),
            _DetailField(label: 'Título', value: draft.title),
            _DetailField(label: 'Rubro técnico', value: draft.category),
            if (draft.requestDetails case final details?)
              ..._requestFields(details),
            _DetailField(
              label: 'Descripción del trabajo',
              value: draft.description,
            ),
            _DetailField(label: 'Ubicación', value: draft.location),
            _DetailField(
              label: 'Presupuesto referencial',
              value: draft.budget == null
                  ? 'Por definir'
                  : 'S/ ${draft.budget!.toStringAsFixed(2)}',
            ),
            const _LocalNotice(),
            const SizedBox(height: 12),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _accepted,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _accepted = value ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Confirmo que revisé los datos del proyecto.'),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: panelNavy,
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: _accepted && !_saving ? _confirm : null,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_circle_outline),
              label: Text(_saving ? 'Guardando…' : 'Confirmar revisión'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _saving ? null : () => Navigator.of(context).pop(),
              child: const Text('Volver al proyecto'),
            ),
            const SizedBox(height: 16),
            const Text(
              'La revisión se guarda en este dispositivo. Luego podrás enviar la solicitud a moderación.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF65758D), height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

List<Widget> _requestFields(ProjectRequestDetails details) => [
  _DetailField(
    label: 'Especialidades',
    value: details.specialties
        .map((specialty) {
          if (specialty == 'Otros' && details.otherSpecialty != null) {
            return 'Otros (${details.otherSpecialty})';
          }
          return specialty;
        })
        .join(', '),
  ),
  if (details.province case final province?)
    _DetailField(label: 'Provincia', value: province),
  _DetailField(label: 'Cobertura', value: details.coverage.label),
  _DetailField(label: 'Solicitud', value: details.requestType.label),
  _DetailField(label: 'Tipo de proveedor', value: details.providerType.label),
  const _DetailField(label: 'Vigencia', value: '24 horas desde la publicación'),
];

class _DetailField extends StatelessWidget {
  const _DetailField({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Color(0xFF65758D), fontSize: 13),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(fontSize: 16, color: panelNavy, height: 1.5),
        ),
      ],
    ),
  );
}
