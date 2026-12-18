import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import '../design/brand.dart';
import '../design/components.dart';
import 'provider_accreditation_screen.dart';
import 'provider_catalog.dart';
import 'provider_storage_service.dart';

/// Verifica coincidencia entre categorías del cliente (6 rubros) y proveedor (9 rubros).
bool providerCategoriesMatch(String jobCategory, String providerCategory) {
  final a = jobCategory.trim().toLowerCase();
  final b = providerCategory.trim().toLowerCase();
  if (a.isEmpty || b.isEmpty) return false;
  if (a == b || a.contains(b) || b.contains(a)) return true;

  const Map<String, List<String>> crossMatches = <String, List<String>>{
    'acabados y pintura': <String>['acabados y revestimientos'],
    'instalaciones eléctricas': <String>[
      'instalaciones eléctricas y electrónicas',
    ],
    'instalaciones sanitarias': <String>['instalaciones sanitarias y gas'],
    'soldadura y estructuras': <String>[
      'carpintería, metalmecánica y estructuras',
      'techos, fachadas y trabajos exteriores',
    ],
    'carpintería y melamina': <String>[
      'carpintería, metalmecánica y estructuras',
    ],
  };

  return (crossMatches[a]?.contains(b) ?? false) ||
      (crossMatches[b]?.contains(a) ?? false);
}

/// Construye `providerSnapshot` con los campos exactos que lee `ProjectApplicationsPage`
/// en el módulo Cliente.
Map<String, dynamic> buildProviderSnapshot(Map<String, dynamic> userData) {
  final parsed = ProviderUserData.fromUserData(userData);
  final fullName = <String>[
    userData['nombre']?.toString() ?? '',
    userData['apellidoPaterno']?.toString() ?? '',
  ].where((s) => s.trim().isNotEmpty).join(' ');

  final provMap = userData['proveedor'] is Map
      ? Map<String, dynamic>.from(userData['proveedor'] as Map)
      : const <String, dynamic>{};
  final fallbackDept =
      (provMap['department'] ?? userData['department'] ?? '').toString().trim();
  final fallbackProv =
      (provMap['province'] ?? userData['province'] ?? '').toString().trim();
  final fallbackDist =
      (provMap['district'] ?? userData['district'] ?? '').toString().trim();

  final dept = parsed.departments.isNotEmpty
      ? parsed.departments.first
      : (fallbackDept.isNotEmpty
          ? fallbackDept
          : (parsed.coverageAllPeru ? 'Todo el Perú' : ''));
  final province = fallbackProv.isNotEmpty ? fallbackProv : dept;
  final parsedDistrict = parsed.districts.split(',').first.trim();
  final district = parsedDistrict.isNotEmpty ? parsedDistrict : fallbackDist;
  final photoUrl = userData['imagen']?.toString().trim() ?? '';

  return <String, dynamic>{
    'displayName': fullName.isEmpty ? 'Proveedor InProject' : fullName,
    'specialties': parsed.professions.isNotEmpty
        ? parsed.professions
        : <String>[
            if ((parsed.category ?? '').isNotEmpty) parsed.category!,
          ],
    if (dept.isNotEmpty) 'department': dept,
    if (province.isNotEmpty) 'province': province,
    if (district.isNotEmpty) 'district': district,
    if (isRemoteMediaUrl(photoUrl)) 'photoURL': photoUrl,
  };
}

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
    this.clientId,
    this.department,
    this.province,
    this.district,
    this.coverageScope,
    this.specialties = const <String>[],
    this.expiresAt,
    this.isLiveFirestore = false,
  });

  factory ProviderJobOpportunity.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    final district = data['district']?.toString().trim() ?? '';
    final province = data['province']?.toString().trim() ?? '';
    final department = data['department']?.toString().trim() ?? '';
    final fallbackLoc = <String>[district, province, department]
        .where((s) => s.isNotEmpty)
        .toSet()
        .join(', ');
    final publicLocation = (data['publicLocation']?.toString().trim() ?? '')
            .isNotEmpty
        ? data['publicLocation'].toString().trim()
        : (fallbackLoc.isEmpty ? 'Ubicación por confirmar' : fallbackLoc);

    final rawSpecs = data['specialties'] as List<dynamic>? ?? <dynamic>[];
    final specialties = rawSpecs.map((e) => e.toString()).toList();
    final otherSpec = data['otherSpecialty']?.toString().trim() ?? '';
    final coverageScope = data['coverageScope']?.toString().trim() ?? 'regional';
    final serviceMode =
        data['serviceMode']?.toString().trim() ?? 'cotizacion_online';
    final rawTarget =
        data['providerTypeTarget']?.toString().trim() ?? 'independientes';
    final targetLabel =
        rawTarget == 'empresas' ? 'Empresas' : 'Independientes';

    final publishedTs = data['publishedAt'] ?? data['createdAt'];
    final publishedDt =
        publishedTs is Timestamp ? publishedTs.toDate() : null;
    final expiresTs = data['expiresAt'];
    final expiresDt = expiresTs is Timestamp ? expiresTs.toDate() : null;

    final reqs = <String>[
      if (specialties.isNotEmpty)
        'Especialidades: ${specialties.join(', ')}${otherSpec.isNotEmpty ? ' ($otherSpec)' : ''}',
      'Cobertura solicitada: ${_coverageLabel(coverageScope)}',
      'Modalidad: ${serviceMode == 'visita_tecnica' ? 'Visita técnica en sitio' : 'Cotización en línea'}',
    ];

    return ProviderJobOpportunity(
      id: id,
      title: data['title']?.toString() ?? 'Solicitud de proyecto',
      category: data['category']?.toString() ?? 'General',
      description: data['description']?.toString() ?? '',
      publicLocation: publicLocation,
      publishedAgo: _formatAgo(publishedDt),
      remainingTime: _formatRemaining(expiresDt),
      serviceMode: serviceMode,
      providerTypeTarget: targetLabel,
      budgetCents: (data['budgetCents'] as num?)?.toInt(),
      requirements: reqs,
      clientId: data['clientId']?.toString(),
      department: department.isEmpty ? null : department,
      province: province.isEmpty ? null : province,
      district: district.isEmpty ? null : district,
      coverageScope: coverageScope,
      specialties: specialties,
      expiresAt: expiresDt,
      isLiveFirestore: true,
    );
  }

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
  final String? clientId;
  final String? department;
  final String? province;
  final String? district;
  final String? coverageScope;
  final List<String> specialties;
  final DateTime? expiresAt;
  final bool isLiveFirestore;

  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now());

  String get serviceModeLabel =>
      serviceMode == 'visita_tecnica' ? 'Visita técnica' : 'Cotización online';

  String get formattedBudget {
    if (budgetCents == null) return 'Por cotizar';
    return 'S/ ${(budgetCents! / 100).toStringAsFixed(2)}';
  }

  static String _coverageLabel(String scope) => switch (scope) {
        'nacional' => 'Nacional (Todo el Perú)',
        'departamental' => 'Departamental',
        _ => 'Regional',
      };

  static String _formatAgo(DateTime? dt) {
    if (dt == null) return 'Reciente';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Hace un momento';
    if (diff.inHours < 1) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
    return 'Hace ${diff.inDays} d';
  }

  static String _formatRemaining(DateTime? expiresAt) {
    if (expiresAt == null) return 'Vigente 24 h';
    final diff = expiresAt.difference(DateTime.now());
    if (diff.isNegative) return 'Plazo vencido';
    if (diff.inHours >= 1) return 'Quedan ${diff.inHours} h';
    final mins = diff.inMinutes.clamp(1, 59);
    return 'Quedan $mins min';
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

  factory ProviderJobApplication.fromFirestore(
    String projectId,
    Map<String, dynamic> data,
  ) {
    final ts = data['createdAt'];
    return ProviderJobApplication(
      projectId: projectId,
      quotedAmountCents: (data['quotedAmountCents'] as num?)?.toInt() ?? 0,
      estimatedDuration:
          data['estimatedDuration']?.toString() ?? 'A coordinar',
      message: data['message']?.toString() ?? '',
      status: data['status']?.toString() ?? 'submitted',
      createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
    );
  }

  final String projectId;
  final int quotedAmountCents;
  final String estimatedDuration;
  final String message;
  final String status;
  final DateTime createdAt;

  String get formattedAmount =>
      'S/ ${(quotedAmountCents / 100).toStringAsFixed(2)}';

  String get statusLabel => switch (status) {
        'accepted' => 'Postulación aceptada',
        'rejected' => 'Postulación no seleccionada',
        _ => 'Postulación enviada • En revisión',
      };

  Color get statusColor => switch (status) {
        'accepted' => InProjectColors.success,
        'rejected' => InProjectColors.error,
        _ => InProjectColors.navy,
      };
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
    department: 'Arequipa',
    coverageScope: 'regional',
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
    department: 'Lima',
    coverageScope: 'departamental',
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
    department: 'Lima',
    coverageScope: 'regional',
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
    department: 'Arequipa',
    coverageScope: 'nacional',
    budgetCents: null,
    requirements: <String>[
      'Cortadora de porcelanato para remates limpios en esquinas',
      'Aplicación de pegamento flexible y fragua impermeable',
      'Cálculo exacto de metrado durante visita técnica',
    ],
  ),
];

/// Almacén local en memoria para simular postulaciones cuando no hay Firestore vivo.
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

/// Pestaña Trabajos del Proveedor conectada a `projects` publicados en Firestore
/// con respaldo automático de ejemplos para presentaciones sin conexión.
class ProviderJobsTab extends StatefulWidget {
  const ProviderJobsTab({
    super.key,
    required this.userData,
    this.store,
    this.initialSegmentIndex = 0,
    this.segmentSelectionKey = 0,
  });

  final Map<String, dynamic> userData;
  final ProviderJobsDemoStore? store;
  final int initialSegmentIndex;
  final int segmentSelectionKey;

  @override
  State<ProviderJobsTab> createState() => _ProviderJobsTabState();
}

class _ProviderJobsTabState extends State<ProviderJobsTab> {
  late int _segmentIndex; // 0: Disponibles, 1: Postuladas
  bool _onlyMyCategory = false;
  bool _includeDemoFallback = false;

  @override
  void initState() {
    super.initState();
    _segmentIndex = widget.initialSegmentIndex.clamp(0, 1);
  }

  @override
  void didUpdateWidget(covariant ProviderJobsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.segmentSelectionKey != oldWidget.segmentSelectionKey ||
        widget.initialSegmentIndex != oldWidget.initialSegmentIndex) {
      _segmentIndex = widget.initialSegmentIndex.clamp(0, 1);
    }
  }

  final Map<String, ProviderJobApplication> _liveApplications =
      <String, ProviderJobApplication>{};
  String _loadedProjectIdsSignature = '';

  ProviderJobsDemoStore get _store =>
      widget.store ?? ProviderJobsDemoStore.shared;

  bool get _useLiveFirestore =>
      widget.store == null &&
      Firebase.apps.isNotEmpty &&
      FirebaseAuth.instance.currentUser != null;

  String get _providerCategory =>
      ProviderUserData.fromUserData(widget.userData).category?.trim() ?? '';

  List<ProviderRate> get _savedRates =>
      ProviderUserData.fromUserData(widget.userData).rates;

  Future<void> _submitApplication(
    ProviderJobOpportunity job,
    double amount,
    String duration,
    String message,
  ) async {
    if (!job.isLiveFirestore) {
      _store.apply(
        projectId: job.id,
        amountSoles: amount,
        estimatedDuration: duration,
        message: message,
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Vuelve a iniciar sesión para postular.');
    }

    final appRef = FirebaseFirestore.instance
        .collection('projects')
        .doc(job.id)
        .collection('applications')
        .doc(user.uid);

    final quotedAmountCents = (amount * 100).round();
    final trimmedMessage = message.trim();

    await appRef.set(<String, dynamic>{
      'providerId': user.uid,
      'quotedAmountCents': quotedAmountCents,
      'estimatedDuration': duration,
      'message': trimmedMessage,
      'status': 'submitted',
      'providerSnapshot': buildProviderSnapshot(widget.userData),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;
    setState(() {
      _liveApplications[job.id] = ProviderJobApplication(
        projectId: job.id,
        quotedAmountCents: quotedAmountCents,
        estimatedDuration: duration,
        message: trimmedMessage,
        status: 'submitted',
        createdAt: DateTime.now(),
      );
    });
  }

  Future<void> _syncMyApplicationsForProjects(List<String> projectIds) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || projectIds.isEmpty) return;
    final signature = projectIds.join('|');
    if (signature == _loadedProjectIdsSignature) return;
    _loadedProjectIdsSignature = signature;

    final fetched = <String, ProviderJobApplication>{};
    await Future.wait(
      projectIds.map((id) async {
        try {
          final snap = await FirebaseFirestore.instance
              .collection('projects')
              .doc(id)
              .collection('applications')
              .doc(user.uid)
              .get();
          final data = snap.data();
          if (snap.exists && data != null) {
            fetched[id] = ProviderJobApplication.fromFirestore(id, data);
          }
        } catch (_) {}
      }),
    );

    if (!mounted) return;
    setState(() {
      _liveApplications
        ..clear()
        ..addAll(fetched);
    });
  }

  Future<void> _openApplyModal(ProviderJobOpportunity job) async {
    final submitted = await _showApplyToJobModal(
      context: context,
      job: job,
      savedRates: _savedRates,
      onSubmit: (amount, duration, message) =>
          _submitApplication(job, amount, duration, message),
    );

    if (submitted == true && mounted) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text('Postulación enviada para "${job.title}".'),
        ),
      );
    }
  }

  void _withdrawDemoApplication(ProviderJobOpportunity job) {
    if (job.isLiveFirestore) return;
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
          initialApplication: job.isLiveFirestore
              ? _liveApplications[job.id]
              : _store.applicationFor(job.id),
          onSubmitLiveApplication: job.isLiveFirestore
              ? (amount, duration, message) =>
                  _submitApplication(job, amount, duration, message)
              : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_useLiveFirestore) {
      return AnimatedBuilder(
        animation: _store,
        builder: (BuildContext context, _) => _buildContent(
          allJobs: _store.jobs,
          liveCount: 0,
          hasLiveError: false,
          isLoadingLive: false,
          applicationLookup: _store.applicationFor,
        ),
      );
    }

    final query = FirebaseFirestore.instance
        .collection('projects')
        .where('status', isEqualTo: 'published')
        .snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query,
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs.toList() ??
            <QueryDocumentSnapshot<Map<String, dynamic>>>[];

        docs.sort((a, b) {
          final tsA = (a.data()['publishedAt'] ?? a.data()['createdAt'])
              as Timestamp?;
          final tsB = (b.data()['publishedAt'] ?? b.data()['createdAt'])
              as Timestamp?;
          return (tsB?.millisecondsSinceEpoch ?? 0).compareTo(
            tsA?.millisecondsSinceEpoch ?? 0,
          );
        });

        final liveJobs = docs
            .map((d) => ProviderJobOpportunity.fromFirestore(d.id, d.data()))
            .toList();

        if (liveJobs.isNotEmpty) {
          final ids = liveJobs.map((j) => j.id).toList();
          if (ids.join('|') != _loadedProjectIdsSignature) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _syncMyApplicationsForProjects(ids);
            });
          }
        }

        final combinedJobs = <ProviderJobOpportunity>[
          ...liveJobs,
          if (liveJobs.isEmpty || _includeDemoFallback) ..._store.jobs,
        ];

        return AnimatedBuilder(
          animation: _store,
          builder: (BuildContext context, _) => _buildContent(
            allJobs: combinedJobs,
            liveCount: liveJobs.length,
            hasLiveError: snapshot.hasError,
            isLoadingLive:
                snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData,
            applicationLookup: (id) =>
                _liveApplications[id] ?? _store.applicationFor(id),
          ),
        );
      },
    );
  }

  Widget _buildContent({
    required List<ProviderJobOpportunity> allJobs,
    required int liveCount,
    required bool hasLiveError,
    required bool isLoadingLive,
    required ProviderJobApplication? Function(String projectId)
        applicationLookup,
  }) {
    final parsedProfile = ProviderUserData.fromUserData(widget.userData);
    final docs = widget.userData['documentos'] as Map<String, dynamic>? ??
        <String, dynamic>{};
    final hasDni = (docs['dni_anverso']?.toString().isNotEmpty ?? false) &&
        (docs['dni_reverso']?.toString().isNotEmpty ?? false);
    final hasPendingRequirements = !parsedProfile.accredited || !hasDni;

    final filteredJobs = allJobs.where((job) {
      if (_onlyMyCategory && _providerCategory.isNotEmpty) {
        return providerCategoriesMatch(job.category, _providerCategory);
      }
      return true;
    }).toList();

    final appliedPairs = <({ProviderJobOpportunity job, ProviderJobApplication app})>[];
    for (final job in allJobs) {
      final app = applicationLookup(job.id);
      if (app != null) {
        appliedPairs.add((job: job, app: app));
      }
    }
    appliedPairs.sort((a, b) => b.app.createdAt.compareTo(a.app.createdAt));

    return ColoredBox(
      color: InProjectColors.background,
      child: ListView(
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
                      'Falta completar tu documentación u oficio para acreditar tu perfil.',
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
          _buildSourceBanner(
            liveCount: liveCount,
            hasLiveError: hasLiveError,
            isLoadingLive: isLoadingLive,
            hasDemoApps: _store.applications.isNotEmpty,
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: _SegmentButton(
                  label: 'Disponibles (${allJobs.length})',
                  selected: _segmentIndex == 0,
                  onTap: () => setState(() => _segmentIndex = 0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SegmentButton(
                  label: 'Postuladas (${appliedPairs.length})',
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
                  onSelected: (_) => setState(() => _onlyMyCategory = false),
                ),
                ChoiceChip(
                  label: const Text('Acorde a mi rubro'),
                  selected: _onlyMyCategory,
                  onSelected: (_) => setState(() => _onlyMyCategory = true),
                ),
                if (liveCount > 0)
                  FilterChip(
                    label: const Text('Incluir ejemplos'),
                    selected: _includeDemoFallback,
                    onSelected: (v) =>
                        setState(() => _includeDemoFallback = v),
                  ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          if (_segmentIndex == 0) ...<Widget>[
            if (isLoadingLive && allJobs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (filteredJobs.isEmpty)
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
                      onPressed: () => setState(() => _onlyMyCategory = false),
                      child: const Text('Ver todas las categorías'),
                    ),
                  ],
                ),
              )
            else
              for (final job in filteredJobs) ...<Widget>[
                _JobOpportunityCard(
                  job: job,
                  application: applicationLookup(job.id),
                  matchesProfile: _providerCategory.isNotEmpty &&
                      providerCategoriesMatch(job.category, _providerCategory),
                  onViewDetail: () => _openDetail(job),
                  onApply: () => _openApplyModal(job),
                  onWithdraw: () => _withdrawDemoApplication(job),
                ),
                const SizedBox(height: 14),
              ],
          ] else ...<Widget>[
            if (appliedPairs.isEmpty)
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
                      'Revisa las oportunidades disponibles y envía tu presupuesto para postular.',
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
              for (final pair in appliedPairs) ...<Widget>[
                _MyApplicationCard(
                  job: pair.job,
                  application: pair.app,
                  onViewDetail: () => _openDetail(pair.job),
                  onWithdraw: pair.job.isLiveFirestore
                      ? null
                      : () => _withdrawDemoApplication(pair.job),
                ),
                const SizedBox(height: 14),
              ],
          ],
        ],
      ),
    );
  }

  Widget _buildSourceBanner({
    required int liveCount,
    required bool hasLiveError,
    required bool isLoadingLive,
    required bool hasDemoApps,
  }) {
    if (_useLiveFirestore && liveCount > 0) {
      return ProviderBox(
        radius: 12,
        color: const Color(0xFFE7F6EE),
        borderColor: const Color(0xFFB7DFC8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: <Widget>[
            const Icon(
              Icons.cloud_done_outlined,
              color: InProjectColors.success,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Conectado a Firestore · $liveCount solicitud(es) publicada(s) en vivo',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: InProjectColors.navy,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final bannerText = hasLiveError
        ? 'No se pudieron consultar proyectos en Firestore; mostrando ejemplos locales.'
        : (_useLiveFirestore && !isLoadingLive)
            ? 'Sin solicitudes publicadas en Firestore ahora; mostrando ejemplos locales.'
            : 'Simulación de presentación · Postulación local sin envío ni cobro real';

    return ProviderBox(
      radius: 12,
      color: const Color(0xFFFFF1CB),
      borderColor: const Color(0xFFE7C770),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.play_circle_outline,
            color: InProjectColors.navy,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              bannerText,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: InProjectColors.navy,
              ),
            ),
          ),
          if (hasDemoApps)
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
              if (job.isLiveFirestore)
                const _SmallPill(
                  text: 'En vivo',
                  background: Color(0xFFE7F6EE),
                  foreground: InProjectColors.success,
                ),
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
                _SmallPill(
                  text: application!.status == 'accepted'
                      ? 'Aceptada'
                      : application!.status == 'rejected'
                          ? 'No seleccionada'
                          : 'Postulado',
                  background: application!.status == 'rejected'
                      ? const Color(0xFFFDECEC)
                      : const Color(0xFFE7F6EE),
                  foreground: application!.status == 'rejected'
                      ? InProjectColors.error
                      : InProjectColors.success,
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
                  onPressed: job.isExpired ? null : onApply,
                  style: FilledButton.styleFrom(
                    backgroundColor: InProjectColors.orange,
                    foregroundColor: InProjectColors.navy,
                  ),
                  icon: const Icon(Icons.send_outlined, size: 18),
                  label: Text(
                    job.isExpired ? 'Vencido' : 'Postular',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                )
              else if (!job.isLiveFirestore)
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
  final VoidCallback? onWithdraw;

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
              Expanded(
                child: InProjectStatus(
                  label: application.statusLabel,
                  color: application.statusColor == InProjectColors.navy
                      ? InProjectColors.success
                      : application.statusColor,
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
              if (onWithdraw != null)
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
class ProviderJobDetailScreen extends StatefulWidget {
  const ProviderJobDetailScreen({
    super.key,
    required this.job,
    required this.store,
    required this.savedRates,
    this.initialApplication,
    this.onSubmitLiveApplication,
  });

  final ProviderJobOpportunity job;
  final ProviderJobsDemoStore store;
  final List<ProviderRate> savedRates;
  final ProviderJobApplication? initialApplication;
  final Future<void> Function(double amount, String duration, String message)?
      onSubmitLiveApplication;

  @override
  State<ProviderJobDetailScreen> createState() =>
      _ProviderJobDetailScreenState();
}

class _ProviderJobDetailScreenState extends State<ProviderJobDetailScreen> {
  ProviderJobApplication? _liveAppOverride;

  Future<void> _openApplyModal(BuildContext context) async {
    final submitted = await _showApplyToJobModal(
      context: context,
      job: widget.job,
      savedRates: widget.savedRates,
      onSubmit: (amount, duration, message) async {
        if (widget.onSubmitLiveApplication != null) {
          await widget.onSubmitLiveApplication!(amount, duration, message);
          if (mounted) {
            setState(() {
              _liveAppOverride = ProviderJobApplication(
                projectId: widget.job.id,
                quotedAmountCents: (amount * 100).round(),
                estimatedDuration: duration,
                message: message.trim(),
                status: 'submitted',
                createdAt: DateTime.now(),
              );
            });
          }
        } else {
          widget.store.apply(
            projectId: widget.job.id,
            amountSoles: amount,
            estimatedDuration: duration,
            message: message,
          );
        }
      },
    );

    if (submitted == true && context.mounted) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text('Postulación enviada para "${widget.job.title}".'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = widget.job.isLiveFirestore && Firebase.apps.isNotEmpty
        ? FirebaseAuth.instance.currentUser?.uid
        : null;

    if (uid == null) {
      return AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) => _buildDetailScaffold(
          context,
          _liveAppOverride ??
              widget.store.applicationFor(widget.job.id) ??
              widget.initialApplication,
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('projects')
          .doc(widget.job.id)
          .collection('applications')
          .doc(uid)
          .snapshots(),
      builder: (context, snapshot) {
        final docData = snapshot.data?.data();
        final liveApp = (snapshot.data?.exists == true && docData != null)
            ? ProviderJobApplication.fromFirestore(widget.job.id, docData)
            : (_liveAppOverride ?? widget.initialApplication);
        return _buildDetailScaffold(context, liveApp);
      },
    );
  }

  Widget _buildDetailScaffold(
    BuildContext context,
    ProviderJobApplication? application,
  ) {
    final job = widget.job;

    return Scaffold(
      backgroundColor: InProjectColors.background,
      appBar: AppBar(title: const Text('Detalle del trabajo')),
      body: ListView(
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
                    if (job.isLiveFirestore)
                      const _SmallPill(
                        text: 'En vivo',
                        background: Color(0xFFE7F6EE),
                        foreground: InProjectColors.success,
                      ),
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
                  InProjectStatus(
                    label: job.isLiveFirestore
                        ? application.statusLabel
                        : 'Tu postulación fue enviada',
                    color: application.status == 'rejected'
                        ? InProjectColors.error
                        : InProjectColors.success,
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
                  if (!job.isLiveFirestore) ...<Widget>[
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () => widget.store.withdraw(job.id),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: InProjectColors.error,
                        side: const BorderSide(color: InProjectColors.error),
                      ),
                      icon: const Icon(Icons.undo, size: 18),
                      label: const Text('Retirar postulación'),
                    ),
                  ],
                ],
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed:
                    job.isExpired ? null : () => _openApplyModal(context),
                style: FilledButton.styleFrom(
                  backgroundColor: InProjectColors.orange,
                  foregroundColor: InProjectColors.navy,
                ),
                icon: const Icon(Icons.send_outlined),
                label: Text(
                  job.isExpired
                      ? 'Anuncio expirado'
                      : 'Postular a este trabajo',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Future<bool?> _showApplyToJobModal({
  required BuildContext context,
  required ProviderJobOpportunity job,
  required List<ProviderRate> savedRates,
  required Future<void> Function(
    double amount,
    String duration,
    String message,
  ) onSubmit,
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
      onSubmit: onSubmit,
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
  final Future<void> Function(double amount, String duration, String message)
      onSubmit;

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
  bool _submitting = false;
  String? _submitError;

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

  Future<void> _submit() async {
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;
    final parsed =
        double.parse(_amountController.text.trim().replaceAll(',', '.'));
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      await widget.onSubmit(parsed, _selectedDuration, _messageController.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _submitError = 'No se pudo enviar la postulación: $e';
        });
      }
    }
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
                            onPressed: _submitting
                                ? null
                                : () {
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
                  enabled: !_submitting,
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
                  onChanged: _submitting
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _selectedDuration = value);
                          }
                        },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _messageController,
                  enabled: !_submitting,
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
                if (_submitError != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    _submitError!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: InProjectColors.error,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextButton(
                        onPressed: _submitting
                            ? null
                            : () => Navigator.pop(context, false),
                        child: const Text('Cancelar'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: _submitting ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: InProjectColors.orange,
                          foregroundColor: InProjectColors.navy,
                        ),
                        child: _submitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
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
