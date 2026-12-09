import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ProjectApplicationsPage extends StatefulWidget {
  const ProjectApplicationsPage({super.key, required this.project});

  final DocumentReference<Map<String, dynamic>> project;

  @override
  State<ProjectApplicationsPage> createState() =>
      _ProjectApplicationsPageState();
}

class _ProjectApplicationsPageState extends State<ProjectApplicationsPage> {
  late final _project = widget.project.snapshots();
  late final _applications = widget.project
      .collection('applications')
      .orderBy('createdAt', descending: true)
      .snapshots();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Postulaciones')),
    body: StreamBuilder(
      stream: _project,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('No se pudo cargar el proyecto.'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final project = snapshot.data?.data();
        if (project == null) {
          return const Center(
            child: Text('El proyecto ya no está disponible.'),
          );
        }
        return StreamBuilder(
          stream: _applications,
          builder: (context, proposals) => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                project['title'] as String,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              if (proposals.hasError)
                const Text('No se pudieron cargar las postulaciones.')
              else if (!proposals.hasData)
                const LinearProgressIndicator()
              else if (proposals.data!.docs.isEmpty)
                const Text('Aún no hay postulaciones.')
              else
                for (final doc in proposals.data!.docs)
                  _ApplicationCard(application: doc.data()),
            ],
          ),
        );
      },
    ),
  );
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({required this.application});

  final Map<String, dynamic> application;

  String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  @override
  Widget build(BuildContext context) {
    final raw = application['providerSummary'];
    final summary = raw is Map ? raw : const {};
    final specialties = summary['specialties'];
    final specialtyText = specialties is List
        ? specialties.whereType<String>().join(', ')
        : '';
    final location = ['district', 'province', 'department']
        .map((field) => _text(summary[field]))
        .whereType<String>()
        .toSet()
        .join(', ');
    final amount = application['quotedAmountCents'];
    final quote = amount is num
        ? 'Cotización S/ ${(amount / 100).toStringAsFixed(2)}'
        : 'Cotización pendiente';
    return Card(
      child: ExpansionTile(
        title: Text(_text(summary['displayName']) ?? 'Proveedor'),
        subtitle: Text(quote),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (specialtyText.isNotEmpty) Text('Especialidades: $specialtyText'),
          if (location.isNotEmpty) Text('Ubicación: $location'),
          if (_text(application['message']) case final message?) Text(message),
          if (summary.isEmpty)
            const Text('Esta postulación aún no incluye una ficha pública.'),
        ],
      ),
    );
  }
}
