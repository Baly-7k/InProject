import 'package:flutter/material.dart';

import '../panel/dashboard_views.dart';
import 'project_draft_store.dart';

class ProjectDraftForm extends StatefulWidget {
  const ProjectDraftForm({super.key, required this.store, this.draft});

  final ProjectDraftStore store;
  final ProjectDraft? draft;

  @override
  State<ProjectDraftForm> createState() => _ProjectDraftFormState();
}

class _ProjectDraftFormState extends State<ProjectDraftForm> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.draft?.title);
  late final _description = TextEditingController(
    text: widget.draft?.description,
  );
  late final _district = TextEditingController(
    text: widget.draft?.requestDetails?.district,
  );
  late final _province = TextEditingController(
    text: widget.draft?.requestDetails?.province,
  );
  late String? _department = widget.draft?.requestDetails?.department;
  late final _budget = TextEditingController(
    text: widget.draft?.budget?.toStringAsFixed(2),
  );
  late final _other = TextEditingController();
  late String? _category = widget.draft?.category;
  final _selectedSpecialties = <String>{};
  late ProjectCoverage? _coverage = widget.draft?.requestDetails?.coverage;
  late ProjectRequestType? _requestType =
      widget.draft?.requestDetails?.requestType;
  late ProjectProviderType? _providerType =
      widget.draft?.requestDetails?.providerType;
  int _step = 0;
  bool _saving = false;

  static const _headings = [
    '¿Qué proyecto deseas realizar?',
    '¿Qué cobertura necesitas?',
    'Describe tu proyecto',
    'Ya casi terminamos',
  ];
  static const _departments = [
    'Amazonas',
    'Áncash',
    'Apurímac',
    'Arequipa',
    'Ayacucho',
    'Cajamarca',
    'Callao',
    'Cusco',
    'Huancavelica',
    'Huánuco',
    'Ica',
    'Junín',
    'La Libertad',
    'Lambayeque',
    'Lima',
    'Loreto',
    'Madre de Dios',
    'Moquegua',
    'Pasco',
    'Piura',
    'Puno',
    'San Martín',
    'Tacna',
    'Tumbes',
    'Ucayali',
  ];
  static const _specialties = {
    'Albañilería y obra gruesa': [
      'Albañil',
      'Maestro de obra',
      'Fierrero',
      'Encofrador',
    ],
    'Acabados y pintura': ['Pintor', 'Mayoliquero', 'Enchapeador'],
    'Instalaciones eléctricas': ['Electricista', 'Técnico en iluminación'],
    'Instalaciones sanitarias': ['Gasfitero', 'Instalador sanitario'],
    'Soldadura y estructuras': [
      'Soldador',
      'Herrero',
      'Montajista de estructuras',
    ],
    'Carpintería y melamina': [
      'Carpintero',
      'Ebanista',
      'Instalador de melamina',
    ],
  };

  @override
  void initState() {
    super.initState();
    final details = widget.draft?.requestDetails;
    _other.text = details?.otherSpecialty ?? '';
    for (final value in details?.specialties ?? const <String>[]) {
      if (value == 'Otros' ||
          (_specialties[_category]?.contains(value) ?? false)) {
        _selectedSpecialties.add(value);
      } else {
        _selectedSpecialties.add('Otros');
        if (_other.text.isEmpty) _other.text = value;
      }
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _title,
      _description,
      _district,
      _province,
      _budget,
      _other,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _advance() async {
    if (_saving || !_form.currentState!.validate()) return;
    if (_step < _headings.length - 1) {
      setState(() => _step++);
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.store.save(
        id: widget.draft?.id,
        title: _title.text,
        category: _category!,
        description: _description.text,
        location: '${_district.text.trim()}, $_department',
        budget: _budget.text,
        requestDetails: ProjectRequestDetails(
          specialties: List.unmodifiable(_selectedSpecialties),
          otherSpecialty: _selectedSpecialties.contains('Otros')
              ? _other.text.trim()
              : null,
          department: _department!,
          province: _province.text.trim().isEmpty
              ? null
              : _province.text.trim(),
          district: _district.text.trim(),
          coverage: _coverage!,
          requestType: _requestType!,
          providerType: _providerType!,
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo guardar el borrador.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _choice<T>(
    String label,
    T? value,
    Iterable<T> options,
    String Function(T) display,
    ValueChanged<T?> onChanged, {
    Key? key,
  }) => DropdownButtonFormField<T>(
    key: key,
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    items: [
      for (final option in options)
        DropdownMenuItem(value: option, child: Text(display(option))),
    ],
    validator: (selection) =>
        selection == null ? 'Selecciona una opción.' : null,
    onChanged: _saving ? null : onChanged,
  );

  List<Widget> _fields() => switch (_step) {
    0 => [
      _choice(
        'Rubro técnico',
        _category,
        [...technicalCategories.map((category) => category.title), 'Otros'],
        (value) => value,
        (value) => setState(() {
          _category = value;
          _selectedSpecialties.clear();
          if (value == 'Otros') _selectedSpecialties.add('Otros');
          _other.clear();
        }),
      ),
      if (_category != null && _category != 'Otros')
        FormField<Set<String>>(
          key: ValueKey(_category),
          initialValue: Set.of(_selectedSpecialties),
          validator: (value) => value == null || value.isEmpty
              ? 'Selecciona al menos una especialidad.'
              : null,
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Especialidades'),
              Wrap(
                spacing: 8,
                children: [
                  for (final option in [...?_specialties[_category], 'Otros'])
                    FilterChip(
                      label: Text(option),
                      selected: _selectedSpecialties.contains(option),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedSpecialties.add(option);
                          } else {
                            _selectedSpecialties.remove(option);
                          }
                        });
                        field.didChange(Set.of(_selectedSpecialties));
                      },
                    ),
                ],
              ),
              if (field.errorText case final error?)
                Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      if (_selectedSpecialties.contains('Otros'))
        TextFormField(
          controller: _other,
          maxLength: 80,
          validator: validateSpecialty,
          decoration: const InputDecoration(
            labelText: 'Escribe la especialidad',
          ),
        ),
    ],
    1 => [
      _choice(
        'Alcance de la búsqueda',
        _coverage,
        ProjectCoverage.values,
        (value) => value.label,
        (value) => setState(() => _coverage = value),
      ),
      if (widget.draft != null &&
          widget.draft!.requestDetails?.hasLocation != true)
        Text(
          'Zona guardada antes: ${widget.draft!.location}. Completa los campos de abajo.',
        ),
      _choice(
        'Departamento',
        _department,
        _departments,
        (value) => value,
        (value) => setState(() => _department = value),
      ),
      TextFormField(
        key: const Key('project_province'),
        controller: _province,
        maxLength: 75,
        validator: (value) {
          final text = value?.trim() ?? '';
          return text.isNotEmpty && text.length < 2
              ? 'Escribe el nombre de la provincia.'
              : null;
        },
        decoration: const InputDecoration(labelText: 'Provincia (opcional)'),
      ),
      TextFormField(
        key: const Key('project_district'),
        controller: _district,
        maxLength: 75,
        validator: (value) => (value?.trim().length ?? 0) < 2
            ? 'Escribe el nombre del distrito.'
            : null,
        decoration: const InputDecoration(
          labelText: 'Distrito',
          hintText: 'Ej. Paucarpata',
        ),
      ),
    ],
    2 => [
      TextFormField(
        key: const Key('project_title'),
        controller: _title,
        maxLength: 80,
        validator: validateTitle,
        decoration: const InputDecoration(labelText: 'Título del proyecto'),
      ),
      TextFormField(
        key: const Key('project_description'),
        controller: _description,
        minLines: 3,
        maxLines: 5,
        maxLength: 1500,
        validator: validateDescription,
        decoration: const InputDecoration(labelText: 'Descripción del trabajo'),
      ),
      const Text('Evita incluir números de teléfono o direcciones exactas.'),
    ],
    _ => [
      _choice(
        '¿Qué necesitas?',
        _requestType,
        ProjectRequestType.values,
        (value) => value.label,
        (value) => setState(() => _requestType = value),
      ),
      _choice(
        'Tipo de proveedor',
        _providerType,
        ProjectProviderType.values,
        (value) => value.label,
        (value) => setState(() => _providerType = value),
      ),
      TextFormField(
        key: const Key('project_budget'),
        controller: _budget,
        validator: validateBudget,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          labelText: 'Presupuesto opcional',
          prefixText: 'S/ ',
        ),
      ),
      const Text(
        'El anuncio dura 24 horas a partir de su publicación, después de la revisión.',
      ),
    ],
  };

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
          key: ValueKey(_step),
          padding: const EdgeInsets.all(24),
          children: [
            Text('Paso ${_step + 1} de ${_headings.length}'),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (_step + 1) / _headings.length,
              color: panelOrange,
            ),
            const SizedBox(height: 20),
            Text(
              _headings[_step],
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 20),
            for (final field in _fields()) ...[
              field,
              const SizedBox(height: 16),
            ],
            FilledButton(
              onPressed: _saving ? null : _advance,
              child: Text(
                _saving
                    ? 'Guardando…'
                    : _step == _headings.length - 1
                    ? 'Guardar borrador'
                    : 'Continuar',
              ),
            ),
            if (_step > 0)
              TextButton(
                onPressed: _saving ? null : () => setState(() => _step--),
                child: const Text('Atrás'),
              ),
          ],
        ),
      ),
    ),
  );
}
