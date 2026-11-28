import 'package:flutter/material.dart';

import '../panel/dashboard_views.dart';
import 'project_draft_store.dart';

class ProjectDraftList extends StatelessWidget {
  const ProjectDraftList({super.key, required this.store});
  final ProjectDraftStore store;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) => ColoredBox(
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
          const Text('Prepara los datos del servicio que necesitas contratar.'),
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
          if (store.drafts.isEmpty) ...[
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
          for (final draft in store.drafts)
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
                  '${draft.category}\n${draft.location}\nBorrador local',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        ProjectDraftDetail(store: store, id: draft.id),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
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
      'Borradores guardados solo en este celular. Aún no se publican ni se envían a profesionales.',
      style: TextStyle(color: panelNavy, height: 1.4),
    ),
  );
}

class ProjectDraftDetail extends StatelessWidget {
  const ProjectDraftDetail({super.key, required this.store, required this.id});
  final ProjectDraftStore store;
  final String id;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final draft = store.drafts.where((draft) => draft.id == id).firstOrNull;
      return Scaffold(
        backgroundColor: panelBackground,
        appBar: AppBar(
          title: const Text('Detalle del proyecto'),
          backgroundColor: panelNavy,
          foregroundColor: Colors.white,
        ),
        body: draft == null
            ? const Center(child: Text('Este borrador ya no está disponible.'))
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
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ProjectDraftForm(store: store, draft: draft),
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar borrador'),
                  ),
                ],
              ),
      );
    },
  );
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
