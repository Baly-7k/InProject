import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../panel/dashboard_views.dart' show technicalCategories;

enum ProjectCoverage {
  regional('Regional', 'regional'),
  departmental('Departamental', 'departamental'),
  national('Nacional', 'nacional');

  const ProjectCoverage(this.label, this.key);
  final String label;
  final String key;
}

enum ProjectRequestType {
  technicalVisit('Visita técnica', 'visita_tecnica'),
  onlineQuote('Cotización en línea', 'cotizacion_online');

  const ProjectRequestType(this.label, this.key);
  final String label;
  final String key;
}

enum ProjectProviderType {
  company('Empresa', 'empresas'),
  independent('Independiente', 'independientes');

  const ProjectProviderType(this.label, this.key);
  final String label;
  final String key;
}

class ProjectRequestDetails {
  const ProjectRequestDetails({
    required this.specialties,
    required this.coverage,
    required this.requestType,
    required this.providerType,
    this.department,
    this.province,
    this.district,
    this.otherSpecialty,
  });

  static const validityHours = 24;
  final List<String> specialties;
  final String? department, province, district, otherSpecialty;
  final ProjectCoverage coverage;
  final ProjectRequestType requestType;
  final ProjectProviderType providerType;
  bool get hasLocation =>
      department?.trim().isNotEmpty == true &&
      province?.trim().isNotEmpty == true &&
      district?.trim().isNotEmpty == true;

  Map<String, Object> toJson() => {
    'specialties': specialties,
    'coverageScope': coverage.key,
    'serviceMode': requestType.key,
    'providerTypeTarget': providerType.key,
    'department': ?department,
    'province': ?province,
    'district': ?district,
    'otherSpecialty': ?otherSpecialty,
  };

  factory ProjectRequestDetails.fromJson(
    Map<String, dynamic> json,
  ) => ProjectRequestDetails(
    specialties: List<String>.unmodifiable(
      (json['specialties'] as List?)?.cast<String>() ??
          [json['specialty'] as String],
    ),
    department: json['department'] as String?,
    province: json['province'] as String?,
    district: json['district'] as String?,
    otherSpecialty: json['otherSpecialty'] as String?,
    coverage: ProjectCoverage.values.firstWhere(
      (value) =>
          value.key == json['coverageScope'] || value.name == json['coverage'],
    ),
    requestType: ProjectRequestType.values.firstWhere(
      (value) =>
          value.key == json['serviceMode'] || value.name == json['requestType'],
    ),
    providerType: ProjectProviderType.values.firstWhere(
      (value) =>
          value.key == json['providerTypeTarget'] ||
          value.name == json['providerType'],
    ),
  );
}

class ProjectDraft {
  const ProjectDraft({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.location,
    required this.createdAt,
    required this.updatedAt,
    this.budget,
    this.readyAt,
    this.requestDetails,
  });
  final String id;
  final String title;
  final String category;
  final String description;
  final String location;
  final double? budget;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? readyAt;
  final ProjectRequestDetails? requestDetails;
  bool get isReady => readyAt != null;
  String get statusLabel => !isReady
      ? 'Borrador local'
      : requestDetails == null
      ? 'Listo para publicar'
      : 'Listo para enviar a revisión';

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'category': category,
    'description': description,
    'location': location,
    'budget': budget,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'readyAt': readyAt?.toIso8601String(),
    if (requestDetails != null) 'requestDetails': requestDetails!.toJson(),
  };

  factory ProjectDraft.fromJson(Map<String, dynamic> json) {
    final draft = ProjectDraft(
      id: json['id'] as String,
      title: json['title'] as String,
      category: json['category'] as String,
      description: json['description'] as String,
      location: json['location'] as String,
      budget: (json['budget'] as num?)?.toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      readyAt: json['readyAt'] == null
          ? null
          : DateTime.parse(json['readyAt'] as String),
      requestDetails: json['requestDetails'] == null
          ? null
          : ProjectRequestDetails.fromJson(
              Map<String, dynamic>.from(json['requestDetails'] as Map),
            ),
    );
    if (draft.id.isEmpty ||
        validateTitle(draft.title) != null ||
        validateDescription(draft.description) != null ||
        validateLocation(draft.location) != null ||
        !validProjectCategory(draft.category) ||
        (draft.requestDetails != null &&
            !validProjectSpecialties(draft.requestDetails!.specialties)) ||
        (draft.budget != null &&
            (!draft.budget!.isFinite || draft.budget! <= 0))) {
      throw const FormatException('Borrador no válido');
    }
    return draft;
  }
}

bool validProjectCategory(String value) =>
    value == 'Otros' ||
    technicalCategories.any((category) => category.title == value);

String? validateSpecialty(String? value) {
  final text = value?.trim() ?? '';
  return text.length < 3 || text.length > 80
      ? 'Indica una especialidad de 3 a 80 caracteres.'
      : null;
}

bool validProjectSpecialties(List<String> values) =>
    values.isNotEmpty &&
    values.length <= 5 &&
    values.toSet().length == values.length &&
    values.every((value) => validateSpecialty(value) == null);

String? validateTitle(String? value) {
  final text = value?.trim() ?? '';
  return text.length < 5 || text.length > 80
      ? 'Escribe un título de 5 a 80 caracteres.'
      : null;
}

String? validateDescription(String? value) {
  final text = value?.trim() ?? '';
  return text.length < 10 || text.length > 1500
      ? 'Describe el trabajo con 10 a 1500 caracteres.'
      : null;
}

String? validateLocation(String? value) {
  final text = value?.trim() ?? '';
  return text.length < 3 || text.length > 120
      ? 'Indica una ubicación de 3 a 120 caracteres.'
      : null;
}

String? validateBudget(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  final number = double.tryParse(text.replaceAll(',', '.'));
  return !RegExp(r'^\d+([.,]\d{1,2})?$').hasMatch(text) ||
          number == null ||
          !number.isFinite ||
          number <= 0
      ? 'Ingresa un monto mayor que cero, con hasta 2 decimales.'
      : null;
}

class ProjectDraftStore extends ChangeNotifier {
  ProjectDraftStore._(this._prefs, this._key, this._drafts);
  final SharedPreferences _prefs;
  final String _key;
  List<ProjectDraft> _drafts;
  bool _saving = false;
  bool _disposed = false;

  static Future<ProjectDraftStore> open(String accountId) async {
    if (accountId.trim().isEmpty) {
      throw ArgumentError(
        'Se requiere una cuenta para separar los borradores.',
      );
    }
    final prefs = await SharedPreferences.getInstance();
    final key = 'inproject.client.drafts.v1.$accountId';
    final saved = prefs.getString(key);
    final drafts = saved == null
        ? <ProjectDraft>[]
        : (jsonDecode(saved) as List)
              .map(
                (item) => ProjectDraft.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList();
    if (drafts.map((draft) => draft.id).toSet().length != drafts.length) {
      throw const FormatException('Borradores duplicados');
    }
    return ProjectDraftStore._(prefs, key, drafts);
  }

  List<ProjectDraft> get drafts => List.unmodifiable(
    [..._drafts]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)),
  );

  Future<ProjectDraft> save({
    String? id,
    required String title,
    required String category,
    required String description,
    required String location,
    String budget = '',
    ProjectRequestDetails? requestDetails,
  }) async {
    if (_saving) throw StateError('Ya hay un borrador guardándose.');
    final error =
        validateTitle(title) ??
        validateDescription(description) ??
        validateLocation(location) ??
        validateBudget(budget);
    if (error != null) throw ArgumentError(error);
    if (!validProjectCategory(category)) {
      throw ArgumentError('Selecciona un rubro técnico.');
    }
    if (requestDetails != null &&
        !validProjectSpecialties(requestDetails.specialties)) {
      throw ArgumentError('Indica una especialidad válida.');
    }
    final index = id == null
        ? -1
        : _drafts.indexWhere((draft) => draft.id == id);
    if (id != null && index < 0) {
      throw StateError('El borrador ya no está disponible.');
    }
    final now = _nextUpdate(index < 0 ? null : _drafts[index].updatedAt);
    var nextId = id ?? now.microsecondsSinceEpoch.toString();
    while (id == null && _drafts.any((draft) => draft.id == nextId)) {
      nextId = '${nextId}1';
    }
    final draft = ProjectDraft(
      id: nextId,
      title: title.trim(),
      category: category,
      description: description.trim(),
      location: location.trim(),
      budget: budget.trim().isEmpty
          ? null
          : double.parse(budget.trim().replaceAll(',', '.')),
      createdAt: index < 0 ? now : _drafts[index].createdAt,
      updatedAt: now,
      requestDetails: requestDetails,
    );
    final next = [..._drafts];
    if (index < 0) {
      next.add(draft);
    } else {
      next[index] = draft;
    }
    await _persist(next);
    return draft;
  }

  Future<void> markReady(
    String id, {
    required DateTime expectedUpdatedAt,
  }) async {
    if (_saving) throw StateError('Ya se está guardando un cambio.');
    final index = _drafts.indexWhere((draft) => draft.id == id);
    if (index < 0) throw StateError('El proyecto ya no está disponible.');
    final draft = _drafts[index];
    if (draft.updatedAt != expectedUpdatedAt) {
      throw StateError('El proyecto cambió. Revisa los datos otra vez.');
    }
    if (draft.isReady) {
      throw StateError('El proyecto ya está listo para publicar.');
    }
    final now = _nextUpdate(draft.updatedAt);
    final next = [..._drafts];
    next[index] = ProjectDraft(
      id: draft.id,
      title: draft.title,
      category: draft.category,
      description: draft.description,
      location: draft.location,
      budget: draft.budget,
      createdAt: draft.createdAt,
      updatedAt: now,
      readyAt: now,
      requestDetails: draft.requestDetails,
    );
    await _persist(next);
  }

  DateTime _nextUpdate(DateTime? previous) {
    final now = DateTime.now().toUtc();
    return previous != null && !now.isAfter(previous)
        ? previous.add(const Duration(microseconds: 1))
        : now;
  }

  Future<void> publish(
    ProjectDraft draft,
    Future<void> Function(ProjectDraft) write,
  ) async {
    if (_saving) throw StateError('Ya se está guardando un cambio.');
    final current = _drafts.where((item) => item.id == draft.id).firstOrNull;
    if (current == null ||
        !current.isReady ||
        current.updatedAt != draft.updatedAt) {
      throw StateError('El borrador cambió. Revisa los datos otra vez.');
    }

    _saving = true;
    try {
      await write(current);
      await _writeDrafts(_drafts.where((item) => item.id != draft.id).toList());
    } finally {
      _saving = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> _persist(List<ProjectDraft> next) async {
    _saving = true;
    try {
      await _writeDrafts(next);
    } finally {
      _saving = false;
    }
  }

  Future<void> _writeDrafts(List<ProjectDraft> next) async {
    if (!await _prefs.setString(
      _key,
      jsonEncode(next.map((draft) => draft.toJson()).toList()),
    )) {
      throw StateError('No se pudo guardar en este dispositivo.');
    }
    _drafts = next;
    if (!_disposed) notifyListeners();
  }
}
