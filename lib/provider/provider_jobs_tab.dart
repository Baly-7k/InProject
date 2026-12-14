import 'package:material_ui/material_ui.dart';

import '../design/brand.dart';
import '../design/components.dart';
import 'provider_accreditation_screen.dart';
import 'provider_catalog.dart';

/// Modelo de oportunidad publicada por un cliente (alineado a `projects/{projectId}`).
class ProviderJobOpportunity {
  const ProviderJobOpportunity({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.publicLocation,
    required this.publishedAgo,
    required this.remainingTime,
    required this.serviceMode,
    required this.providerTypeTarget,
    required this.budgetCents,
    required this.requirements,
    this.clientLabel = 'Cliente verificado',
  });

  final String id;
  final String title;
  final String category;
  final String description;
  final String publicLocation;
  final String publishedAgo;
  final String remainingTime;
  final String serviceMode;
  final String providerTypeTarget;
  final int? budgetCents;
  final List<String> requirements;
  final String clientLabel;

  String get serviceModeLabel =>
      serviceMode == 'visita_tecnica' ? 'Visita técnica' : 'Cotización online';

  String get formattedBudget {
    if (budgetCents == null) return 'Por cotizar';
    return 'S/ ${(budgetCents! / 100).toStringAsFixed(2)}';
  }
}

/// Modelo de postulación del proveedor (alineado a `projects/{projectId}/applications/{providerId}`).
class ProviderJobApplication {
  const ProviderJobApplication({
    required this.projectId,
    required this.quotedAmountCents,
    required this.estimatedDuration,
    required this.message,
    this.status = 'submitted',
    required this.createdAt,
  });

  final String projectId;
  final int quotedAmountCents;
  final String estimatedDuration;
  final String message;
  final String status;
  final DateTime createdAt;

  String get formattedAmount =>
      'S/ ${(quotedAmountCents / 100).toStringAsFixed(2)}';
}

const List<ProviderJobOpportunity> _demoJobOpportunities =
    <ProviderJobOpportunity>[
  ProviderJobOpportunity(
    id: 'demo_proj_techo',
    title: 'Techo metálico y rejas de cochera',
    category: 'Carpintería, metalmecánica y estructuras',
    description:
        'Se requiere fabricación e instalación de estructura metálica liviana con cobertura de policarbonato para cochera de 18 m² y ajuste de reja corrediza.',
    publicLocation: 'Paucarpata, Arequipa',
    publishedAgo: 'Hace 2 horas',
    remainingTime: 'Quedan 22 h',
    serviceMode: 'visita_tecnica',
    providerTypeTarget: 'Independientes',
    budgetCents: 48000,
    requirements: <String>[
      'Soldadura en estructura rectangular y pintura anticorrosiva',
      'Medición en sitio previa a la fabricación',
      'Entrega con prueba de deslizamiento de reja',
    ],
  ),
  ProviderJobOpportunity(
    id: 'demo_proj_electrico',
    title: 'Tablero eléctrico y 6 tomacorrientes dobles',
    category: 'Instalaciones eléctricas y electrónicas',
    description:
        'Actualización de tablero monofásico con llaves termomagnéticas e interruptor diferencial, más cableado e instalación de 6 puntos tomacorriente con línea a tierra.',
    publicLocation: 'Miraflores, Lima',
    publishedAgo: 'Hace 5 horas',
    remainingTime: 'Quedan 19 h',
    serviceMode: 'cotizacion_online',
    providerTypeTarget: 'Empresas / Independientes',
    budgetCents: 35000,
    requirements: <String>[
      'Revisión de carga eléctrica y balanceo de circuitos',
      'Uso de cableado libre de halógenos',
      'Pruebas de continuidad y aislamiento al finalizar',
    ],
  ),
  ProviderJobOpportunity(
    id: 'demo_proj_sanitario',
    title: 'Reparación de fuga y cambio de grifería',
    category: 'Instalaciones sanitarias y gas',
    description:
        'Detección de filtración en lavadero de cocina, reemplazo de trampa y mangueras de abasto, más cambio de mezcladora en baño principal.',
    publicLocation: 'Santiago de Surco, Lima',
    publishedAgo: 'Hace 9 horas',
    remainingTime: 'Quedan 15 h',
    serviceMode: 'visita_tecnica',
    providerTypeTarget: 'Independientes',
    budgetCents: 18000,
    requirements: <String>[
      'Prueba de presión sin filtraciones después del sellado',
      'Herramienta propia para ajuste de grifería cromada',
    ],
  ),
  ProviderJobOpportunity(
    id: 'demo_proj_acabados',
    title: 'Enchape de porcelanato en cocina de 12 m²',
    category: 'Acabados y revestimientos',
    description:
        'Nivelación de piso existente y colocación de porcelanato 60x60 con crucetas de 2 mm, fraguado completo y remate de zócalos.',
    publicLocation: 'Yanahuara, Arequipa',
    publishedAgo: 'Hace 18 horas',
    remainingTime: 'Quedan 6 h',
    serviceMode: 'visita_tecnica',
    providerTypeTarget: 'Empresas',
    budgetCents: null,
    requirements: <String>[
      'Cortadora de porcelanato para remates limpios en esquinas',
      'Aplicación de pegamento flexible y fragua impermeable',
      'Cálculo exacto de metrado durante visita técnica',
    ],
  ),
];

/// Almacén local en memoria para simular postulaciones en presentaciones.
class ProviderJobsDemoStore extends ChangeNotifier {
  ProviderJobsDemoStore();

  static final ProviderJobsDemoStore shared = ProviderJobsDemoStore();

  final List<ProviderJobOpportunity> _jobs = _demoJobOpportunities;
  final Map<String, ProviderJobApplication> _applications =
      <String, ProviderJobApplication>{};

  List<ProviderJobOpportunity> get jobs => _jobs;

  List<ProviderJobApplication> get applications =>
      _applications.values.toList(growable: false)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  ProviderJobApplication? applicationFor(String projectId) =>
      _applications[projectId];

  bool hasApplied(String projectId) => _applications.containsKey(projectId);

  ProviderJobOpportunity? findJob(String projectId) {
    for (final job in _jobs) {
      if (job.id == projectId) return job;
    }
    return null;
  }

  void apply({
    required String projectId,
    required double amountSoles,
    required String estimatedDuration,
    required String message,
  }) {
    _applications[projectId] = ProviderJobApplication(
      projectId: projectId,
      quotedAmountCents: (amountSoles * 100).round(),
      estimatedDuration: estimatedDuration,
      message: message.trim(),
      createdAt: DateTime.now(),
    );
    notifyListeners();
  }

  ProviderJobApplication? withdraw(String projectId) {
    final removed = _applications.remove(projectId);
    if (removed != null) {
      notifyListeners();
    }
    return removed;
  }

  void restore(ProviderJobApplication application) {
    _applications[application.projectId] = application;
    notifyListeners();
  }

  void reset() {
    if (_applications.isEmpty) return;
    _applications.clear();
    notifyListeners();
  }
}

/// Pestaña Trabajos del Proveedor con simulación interactiva de postulación.
class ProviderJobsTab extends StatefulWidget {
  const ProviderJobsTab({
    super.key,
    required this.userData,
    this.store,
  });

  final Map<String, dynamic> userData;
  final ProviderJobsDemoStore? store;

  @override
  State<ProviderJobsTab> createState() => _ProviderJobsTabState();
}

class _ProviderJobsTabState extends State<ProviderJobsTab> {
  int _segmentIndex = 0; // 0: Disponibles, 1: Mis postulaciones
  bool _onlyMyCategory = false;

  ProviderJobsDemoStore get _store =>
      widget.store ?? ProviderJobsDemoStore.shared;

  String get _providerCategory =>
      ProviderUserData.fromUserData(widget.userData).category?.trim() ?? '';

  List<ProviderRate> get _savedRates =>
      ProviderUserData.fromUserData(widget.userData).rates;

  Future<void> _openApplyModal(ProviderJobOpportunity job) async {
    final submitted = await _showApplyToJobModal(
      context: context,
      job: job,
      savedRates: _savedRates,
      store: _store,
    );

    if (submitted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Postulación enviada para "${job.title}".'),
          action: SnackBarAction(
            label: 'Ver enviadas',
            onPressed: () {
              if (mounted) setState(() => _segmentIndex = 1);
            },
          ),
        ),
      );
    }
  }

  void _withdrawApplication(ProviderJobOpportunity job) {
    final removed = _store.withdraw(job.id);
    if (removed == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Retiraste tu postulación de "${job.title}".'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => _store.restore(removed),
        ),
      ),
    );
  }

  void _openDetail(ProviderJobOpportunity job) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ProviderJobDetailScreen(
          job: job,
          store: _store,
          savedRates: _savedRates,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: InProjectColors.background,
      child: AnimatedBuilder(
        animation: _store,
        builder: (BuildContext context, _) {
          final applications = _store.applications;
          final availableJobs = _store.jobs.where((job) {
            if (_onlyMyCategory && _providerCategory.isNotEmpty) {
              return job.category == _providerCategory;
            }
            return true;
          }).toList();

          final parsedProfile = ProviderUserData.fromUserData(widget.userData);
          final docs = widget.userData['documentos'] as Map<String, dynamic>? ??
              <String, dynamic>{};
          final hasDni = (docs['dni_anverso']?.toString().isNotEmpty ?? false) &&
              (docs['dni_reverso']?.toString().isNotEmpty ?? false);
          final hasPendingRequirements = !parsedProfile.accredited || !hasDni;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              const Text(
                'Trabajos disponibles',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: InProjectColors.navy,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Los anuncios publicados tienen vigencia de 24 horas para recibir propuestas.',
                style: TextStyle(color: InProjectColors.muted, fontSize: 14),
              ),
              const SizedBox(height: 14),
              if (hasPendingRequirements) ...<Widget>[
                ProviderBox(
                  radius: 12,
                  color: const Color(0xFFFFF8E6),
                  borderColor: const Color(0xFFE7C770),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.assignment_late_outlined,
                        color: Color(0xFF9A5B00),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Falta completar tu documentación u oficio para postular en producción.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: InProjectColors.navy,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => ProviderAccreditationScreen(
                              userData: widget.userData,
                            ),
                          ),
                        ),
                        child: const Text('Resolver pendiente'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              ProviderBox(
                radius: 12,
                color: const Color(0xFFFFF1CB),
                borderColor: const Color(0xFFE7C770),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.play_circle_outline,
                      color: InProjectColors.navy,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Simulación de presentación · Postulación local sin envío ni cobro real',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: InProjectColors.navy,
                        ),
                      ),
                    ),
                    if (applications.isNotEmpty)
                      TextButton(
                        onPressed: _store.reset,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: const Text('Reiniciar'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _SegmentButton(
                      label: 'Disponibles (${_store.jobs.length})',
                      selected: _segmentIndex == 0,
                      onTap: () => setState(() => _segmentIndex = 0),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SegmentButton(
                      label: 'Postuladas (${applications.length})',
                      selected: _segmentIndex == 1,
                      onTap: () => setState(() => _segmentIndex = 1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_segmentIndex == 0 && _providerCategory.isNotEmpty) ...<Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    ChoiceChip(
                      label: const Text('Todas las categorías'),
                      selected: !_onlyMyCategory,
                      onSelected: (_) =>
                          setState(() => _onlyMyCategory = false),
                    ),
                    ChoiceChip(
                      label: const Text('Acorde a mi rubro'),
                      selected: _onlyMyCategory,
                      onSelected: (_) =>
                          setState(() => _onlyMyCategory = true),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              if (_segmentIndex == 0) ...<Widget>[
                if (availableJobs.isEmpty)
                  ProviderBox(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: <Widget>[
                        const Icon(
                          Icons.filter_list_off,
                          size: 40,
                          color: InProjectColors.muted,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'No hay trabajos publicados en tu categoría seleccionada por ahora.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: InProjectColors.muted),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () =>
                              setState(() => _onlyMyCategory = false),
                          child: const Text('Ver todas las categorías'),
                        ),
                      ],
                    ),
                  )
                else
                  for (final job in availableJobs) ...<Widget>[
                    _JobOpportunityCard(
                      job: job,
                      application: _store.applicationFor(job.id),
                      matchesProfile: _providerCategory.isNotEmpty &&
                          job.category == _providerCategory,
                      onViewDetail: () => _openDetail(job),
                      onApply: () => _openApplyModal(job),
                      onWithdraw: () => _withdrawApplication(job),
                    ),
                    const SizedBox(height: 14),
                  ],
              ] else ...<Widget>[
                if (applications.isEmpty)
                  ProviderBox(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: <Widget>[
                        const Icon(
                          Icons.send_outlined,
                          size: 44,
                          color: InProjectColors.muted,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Aún no has enviado postulaciones',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: InProjectColors.navy,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Revisa las oportunidades disponibles y envía tu presupuesto para simular el flujo.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: InProjectColors.muted),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: () => setState(() => _segmentIndex = 0),
                          child: const Text('Explorar trabajos'),
                        ),
                      ],
                    ),
                  )
                else
                  for (final app in applications)
                    if (_store.findJob(app.projectId) != null) ...<Widget>[
                      _MyApplicationCard(
                        job: _store.findJob(app.projectId)!,
                        application: app,
                        onViewDetail: () =>
                            _openDetail(_store.findJob(app.projectId)!),
                        onWithdraw: () => _withdrawApplication(
                          _store.findJob(app.projectId)!,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ProviderBox(
      radius: 12,
      color: selected ? InProjectColors.navy : Colors.white,
      borderColor: selected ? InProjectColors.navy : InProjectColors.border,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      onTap: onTap,
      child: Text(
        label,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : InProjectColors.navy,
        ),
      ),
    );
  }
}

class _JobOpportunityCard extends StatelessWidget {
  const _JobOpportunityCard({
    required this.job,
    required this.application,
    required this.matchesProfile,
    required this.onViewDetail,
    required this.onApply,
    required this.onWithdraw,
  });

  final ProviderJobOpportunity job;
  final ProviderJobApplication? application;
  final bool matchesProfile;
  final VoidCallback onViewDetail;
  final VoidCallback onApply;
  final VoidCallback onWithdraw;

  @override
  Widget build(BuildContext context) {
    final hasApplied = application != null;
    return ProviderBox(
      padding: const EdgeInsets.all(18),
      onTap: onViewDetail,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              _SmallPill(
                text: job.serviceModeLabel,
                background: job.serviceMode == 'visita_tecnica'
                    ? const Color(0xFFFFF1CB)
                    : const Color(0xFFE8EFFA),
                foreground: InProjectColors.navy,
              ),
              _SmallPill(
                text: job.category,
                background: const Color(0xFFEEF3FA),
                foreground: InProjectColors.navy,
              ),
              if (matchesProfile)
                const _SmallPill(
                  text: 'Acorde a tu rubro',
                  background: Color(0xFFE7F6EE),
                  foreground: InProjectColors.success,
                ),
              if (hasApplied)
                const _SmallPill(
                  text: 'Postulado',
                  background: Color(0xFFE7F6EE),
                  foreground: InProjectColors.success,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            job.title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: InProjectColors.navy,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: <Widget>[
              _MetaInfo(
                icon: Icons.location_on_outlined,
                label: job.publicLocation,
              ),
              _MetaInfo(
                icon: Icons.timer_outlined,
                label: job.remainingTime,
              ),
              _MetaInfo(
                icon: Icons.groups_outlined,
                label: job.providerTypeTarget,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            job.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              color: InProjectColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: InProjectColors.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: <Widget>[
                Text(
                  'Presupuesto ref.: ${job.formattedBudget}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: InProjectColors.navy,
                  ),
                ),
                if (hasApplied)
                  Text(
                    'Tu propuesta: ${application!.formattedAmount}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: InProjectColors.success,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: <Widget>[
              OutlinedButton(
                onPressed: onViewDetail,
                child: const Text('Ver detalle'),
              ),
              if (!hasApplied)
                FilledButton.icon(
                  onPressed: onApply,
                  style: FilledButton.styleFrom(
                    backgroundColor: InProjectColors.orange,
                    foregroundColor: InProjectColors.navy,
                  ),
                  icon: const Icon(Icons.send_outlined, size: 18),
                  label: const Text(
                    'Postular',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                )
              else
                TextButton.icon(
                  onPressed: onWithdraw,
                  style: TextButton.styleFrom(
                    foregroundColor: InProjectColors.error,
                  ),
                  icon: const Icon(Icons.undo, size: 18),
                  label: const Text('Retirar'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MyApplicationCard extends StatelessWidget {
  const _MyApplicationCard({
    required this.job,
    required this.application,
    required this.onViewDetail,
    required this.onWithdraw,
  });

  final ProviderJobOpportunity job;
  final ProviderJobApplication application;
  final VoidCallback onViewDetail;
  final VoidCallback onWithdraw;

  @override
  Widget build(BuildContext context) {
    return ProviderBox(
      padding: const EdgeInsets.all(18),
      onTap: onViewDetail,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: InProjectStatus(
                  label: 'Postulación enviada • En revisión',
                  color: InProjectColors.success,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                application.formattedAmount,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: InProjectColors.navy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            job.title,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              color: InProjectColors.navy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${job.publicLocation} • Plazo: ${application.estimatedDuration}',
            style: const TextStyle(fontSize: 13, color: InProjectColors.muted),
          ),
          const SizedBox(height: 10),
          Text(
            application.message,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13.5, color: InProjectColors.navy),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: <Widget>[
              OutlinedButton(
                onPressed: onViewDetail,
                child: const Text('Ver detalle'),
              ),
              TextButton.icon(
                onPressed: onWithdraw,
                style: TextButton.styleFrom(
                  foregroundColor: InProjectColors.error,
                ),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Retirar postulación'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pantalla de detalle completo del requerimiento y estado de postulación.
class ProviderJobDetailScreen extends StatelessWidget {
  const ProviderJobDetailScreen({
    super.key,
    required this.job,
    required this.store,
    required this.savedRates,
  });

  final ProviderJobOpportunity job;
  final ProviderJobsDemoStore store;
  final List<ProviderRate> savedRates;

  Future<void> _openApplyModal(BuildContext context) async {
    final submitted = await _showApplyToJobModal(
      context: context,
      job: job,
      savedRates: savedRates,
      store: store,
    );

    if (submitted == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Postulación enviada para "${job.title}".')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: InProjectColors.background,
      appBar: AppBar(title: const Text('Detalle del trabajo')),
      body: AnimatedBuilder(
        animation: store,
        builder: (BuildContext context, _) {
          final application = store.applicationFor(job.id);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              ProviderBox(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: <Widget>[
                        _SmallPill(
                          text: job.serviceModeLabel,
                          background: job.serviceMode == 'visita_tecnica'
                              ? const Color(0xFFFFF1CB)
                              : const Color(0xFFE8EFFA),
                          foreground: InProjectColors.navy,
                        ),
                        _SmallPill(
                          text: job.category,
                          background: const Color(0xFFEEF3FA),
                          foreground: InProjectColors.navy,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      job.title,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: InProjectColors.navy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      runSpacing: 8,
                      children: <Widget>[
                        _MetaInfo(
                          icon: Icons.location_on_outlined,
                          label: job.publicLocation,
                        ),
                        _MetaInfo(
                          icon: Icons.timer_outlined,
                          label: '${job.remainingTime} (24h)',
                        ),
                        _MetaInfo(
                          icon: Icons.groups_outlined,
                          label: job.providerTypeTarget,
                        ),
                        _MetaInfo(
                          icon: Icons.verified_user_outlined,
                          label: job.clientLabel,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: InProjectColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          const Text(
                            'Presupuesto referencial:',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: InProjectColors.muted,
                            ),
                          ),
                          Text(
                            job.formattedBudget,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: InProjectColors.navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ProviderBox(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Descripción del requerimiento',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: InProjectColors.navy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      job.description,
                      style: const TextStyle(
                        fontSize: 14,
                        color: InProjectColors.navy,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Aspectos solicitados',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: InProjectColors.navy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final req in job.requirements)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.check_circle_outline,
                                size: 17,
                                color: InProjectColors.navy,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                req,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: InProjectColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const ProviderBox(
                radius: 12,
                color: Color(0xFFEEF4FB),
                borderColor: Color(0xFFD2DCE9),
                padding: EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.shield_outlined,
                      color: InProjectColors.navy,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'La dirección exacta y los datos de contacto del cliente se habilitan únicamente si selecciona tu postulación.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: InProjectColors.navy,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (application != null)
                ProviderBox(
                  color: const Color(0xFFF1FAF3),
                  borderColor: InProjectColors.success,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const InProjectStatus(
                        label: 'Tu postulación fue enviada',
                        color: InProjectColors.success,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Presupuesto cotizado: ${application.formattedAmount}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: InProjectColors.navy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Plazo estimado: ${application.estimatedDuration}',
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: InProjectColors.muted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        application.message,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: InProjectColors.navy,
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: () => store.withdraw(job.id),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: InProjectColors.error,
                          side: const BorderSide(color: InProjectColors.error),
                        ),
                        icon: const Icon(Icons.undo, size: 18),
                        label: const Text('Retirar postulación'),
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _openApplyModal(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: InProjectColors.orange,
                      foregroundColor: InProjectColors.navy,
                    ),
                    icon: const Icon(Icons.send_outlined),
                    label: const Text(
                      'Postular a este trabajo',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

Future<bool?> _showApplyToJobModal({
  required BuildContext context,
  required ProviderJobOpportunity job,
  required List<ProviderRate> savedRates,
  required ProviderJobsDemoStore store,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _ApplyToJobSheet(
      job: job,
      savedRates: savedRates,
      onSubmit: (amount, duration, message) {
        store.apply(
          projectId: job.id,
          amountSoles: amount,
          estimatedDuration: duration,
          message: message,
        );
      },
    ),
  );
}

class _ApplyToJobSheet extends StatefulWidget {
  const _ApplyToJobSheet({
    required this.job,
    required this.savedRates,
    required this.onSubmit,
  });

  final ProviderJobOpportunity job;
  final List<ProviderRate> savedRates;
  final void Function(double amount, String duration, String message) onSubmit;

  @override
  State<_ApplyToJobSheet> createState() => _ApplyToJobSheetState();
}

class _ApplyToJobSheetState extends State<_ApplyToJobSheet> {
  static const List<String> _durationOptions = <String>[
    '1 día',
    '2 a 3 días',
    '1 semana',
    'A coordinar en visita técnica',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _messageController;
  String _selectedDuration = _durationOptions[1];

  @override
  void initState() {
    super.initState();
    final initialAmount = widget.job.budgetCents != null
        ? (widget.job.budgetCents! / 100).toStringAsFixed(0)
        : '';
    _amountController = TextEditingController(text: initialAmount);
    _messageController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final parsed =
        double.parse(_amountController.text.trim().replaceAll(',', '.'));
    widget.onSubmit(parsed, _selectedDuration, _messageController.text);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: InProjectColors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Postular al trabajo',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: InProjectColors.navy,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.job.title} • Ref.: ${widget.job.formattedBudget}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: InProjectColors.muted,
                  ),
                ),
                if (widget.savedRates.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  const Text(
                    'Usar una tarifa registrada:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: InProjectColors.navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: widget.savedRates
                        .take(3)
                        .map(
                          (rate) => ActionChip(
                            label: Text(
                              '${rate.concept} (S/ ${rate.price.toStringAsFixed(0)})',
                            ),
                            onPressed: () {
                              _amountController.text =
                                  rate.price.toStringAsFixed(2);
                            },
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 14),
                TextFormField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Tu presupuesto total (S/)',
                    hintText: 'Ej. 450.00',
                  ),
                  validator: (value) {
                    final parsed = double.tryParse(
                      (value ?? '').trim().replaceAll(',', '.'),
                    );
                    if (parsed == null || parsed <= 0) {
                      return 'Ingresa un monto válido mayor a 0.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedDuration,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Plazo estimado de ejecución',
                  ),
                  items: _durationOptions
                      .map(
                        (option) => DropdownMenuItem<String>(
                          value: option,
                          child: Text(option),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedDuration = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _messageController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Propuesta o mensaje para el cliente',
                    hintText:
                        'Detalla qué incluye tu mano de obra, herramientas y garantía.',
                  ),
                  validator: (value) {
                    final text = (value ?? '').trim();
                    if (text.length < 10) {
                      return 'Escribe una breve propuesta (mínimo 10 caracteres).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancelar'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: InProjectColors.orange,
                          foregroundColor: InProjectColors.navy,
                        ),
                        child: const Text(
                          'Enviar postulación',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SmallPill extends StatelessWidget {
  const _SmallPill({
    required this.text,
    required this.background,
    required this.foreground,
  });

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}

class _MetaInfo extends StatelessWidget {
  const _MetaInfo({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 15, color: InProjectColors.muted),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: InProjectColors.muted),
          ),
        ),
      ],
    );
  }
}
