import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../panel/dashboard_views.dart';
import 'client_projects.dart';
import 'project_draft_store.dart';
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
              Text('Publicados', style: Theme.of(context).textTheme.titleLarge),
              if (loading) const LinearProgressIndicator(),
              if (remoteError)
                const Text('No se pudieron cargar tus proyectos publicados.'),
              if (!loading && !remoteError && published.isEmpty)
                const Text('Aún no hay proyectos publicados.'),
              for (final project in published)
                _PublishedProjectTile(data: project.data()),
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

  Future<void> _publish(ProjectDraft draft, ClientProjects projects) async {
    if (_publishing) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Publicar proyecto'),
        content: const Text(
          'La descripción y la zona se compartirán con proveedores cuando se habilite su acceso. Revisa que no incluyan una dirección exacta ni datos de contacto.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Publicar'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _publishing) return;
    setState(() => _publishing = true);
    try {
      await widget.store.publish(draft, projects.publish);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Proyecto publicado.')));
      setState(() => _publishing = false);
      Navigator.of(context).pop();
    } on StateError catch (error) {
      if (mounted) _showPublishMessage(error.message);
    } on FirebaseException catch (error) {
      if (mounted) {
        _showPublishMessage(
          error.code == 'permission-denied'
              ? 'Firestore no permitió la publicación. Revisa los permisos con el equipo.'
              : 'No pudimos confirmar la publicación. Revisa tu conexión y reintenta.',
        );
      }
    } finally {
      if (mounted && _publishing) setState(() => _publishing = false);
    }
  }

  void _showPublishMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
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
              ? const Center(
                  child: Text('Este borrador ya no está disponible.'),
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
                    if (!draft.isReady) ...[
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
                        label: const Text('Revisar para publicar'),
                      ),
                      const SizedBox(height: 12),
                    ] else if (projects != null) ...[
                      FilledButton.icon(
                        onPressed: _publishing
                            ? null
                            : () => _publish(draft, projects),
                        icon: const Icon(Icons.publish),
                        label: Text(_publishing ? 'Publicando…' : 'Publicar'),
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
                          'Datos revisados. La publicación está disponible en la app conectada al Firebase de la empresa.',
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
  const _PublishedProjectTile({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final status = data['status'] == 'closed' ? 'Cerrado' : 'Publicado';
    final budget = data['budgetCents'] as num?;
    return Card(
      child: ExpansionTile(
        title: Text(data['title'] as String),
        subtitle: Text('${data['category']} · $status'),
        childrenPadding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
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
              'Revisa estos datos antes de dejar el proyecto listo para su publicación.',
              style: TextStyle(height: 1.5),
            ),
            const SizedBox(height: 24),
            _DetailField(label: 'Título', value: draft.title),
            _DetailField(label: 'Rubro técnico', value: draft.category),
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
              'Se marcará como “Listo para publicar” en este dispositivo. Este paso todavía no envía el proyecto a proveedores.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF65758D), height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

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

class ProjectDraftForm extends StatefulWidget {
  const ProjectDraftForm({super.key, required this.store, this.draft});
  final ProjectDraftStore store;
  final ProjectDraft? draft;
  @override
  State<ProjectDraftForm> createState() => _ProjectDraftFormState();
}

class _ProjectDraftFormState extends State<ProjectDraftForm> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _location;
  late final TextEditingController _budget;
  String? _category;
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    final draft = widget.draft;
    _title = TextEditingController(text: draft?.title);
    _description = TextEditingController(text: draft?.description);
    _location = TextEditingController(text: draft?.location);
    _budget = TextEditingController(text: draft?.budget?.toStringAsFixed(2));
    _category = draft?.category;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.store.save(
        id: widget.draft?.id,
        title: _title.text,
        category: _category!,
        description: _description.text,
        location: _location.text,
        budget: _budget.text,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No se pudo guardar el borrador. Tus datos siguen en el formulario.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      backgroundColor: panelBackground,
      appBar: AppBar(
        title: Text(
          widget.draft == null ? 'Nuevo proyecto' : 'Editar borrador',
        ),
        backgroundColor: panelNavy,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const _LocalNotice(),
            if (widget.draft?.isReady ?? false) ...[
              const SizedBox(height: 12),
              const Text(
                'Al guardar cambios, el proyecto volverá a Borrador y necesitarás revisar sus datos otra vez.',
                style: TextStyle(color: panelNavy, height: 1.5),
              ),
            ],
            const SizedBox(height: 24),
            TextFormField(
              key: const Key('project_title'),
              controller: _title,
              enabled: !_saving,
              validator: validateTitle,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Título del proyecto',
                hintText: 'Ej. Instalación de rejas para cochera',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Rubro técnico',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final category in technicalCategories)
                  DropdownMenuItem(
                    value: category.title,
                    child: Text(category.title),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _category = value),
              validator: (value) =>
                  value == null ? 'Selecciona un rubro.' : null,
            ),
            const SizedBox(height: 22),
            TextFormField(
              key: const Key('project_description'),
              controller: _description,
              enabled: !_saving,
              validator: validateDescription,
              maxLength: 1500,
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Descripción del trabajo',
                hintText:
                    'Indica qué necesitas y las características del servicio.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('project_location'),
              controller: _location,
              enabled: !_saving,
              validator: validateLocation,
              maxLength: 120,
              decoration: const InputDecoration(
                labelText: 'Ubicación',
                hintText: 'Distrito y ciudad',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('project_budget'),
              controller: _budget,
              enabled: !_saving,
              validator: validateBudget,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Presupuesto referencial (opcional)',
                prefixText: 'S/ ',
                helperText: 'Puedes dejarlo vacío si aún no tienes un monto.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: panelNavy,
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Guardando…' : 'Guardar borrador'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    ),
  );
}
