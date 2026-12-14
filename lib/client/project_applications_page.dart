import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../panel/dashboard_views.dart';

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
                  _ApplicationCard(application: doc),
            ],
          ),
        );
      },
    ),
  );
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({required this.application});

  final QueryDocumentSnapshot<Map<String, dynamic>> application;

  String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  @override
  Widget build(BuildContext context) {
    final data = application.data();
    final raw = data['providerSnapshot'] ?? data['providerSummary'];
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
    final amount = data['quotedAmountCents'];
    final quote = amount is num
        ? 'Cotización S/ ${(amount / 100).toStringAsFixed(2)}'
        : 'Cotización pendiente';
    final name = _text(summary['displayName']) ?? 'Proveedor';
    return Card(
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.construction)),
        title: Text(name),
        subtitle: Text(
          specialtyText.isEmpty ? quote : '$specialtyText · $quote',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              backgroundColor: panelBackground,
              appBar: AppBar(title: const Text('Ficha del postulante')),
              body: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(name, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 12),
                  if (specialtyText.isNotEmpty) Text(specialtyText),
                  if (location.isNotEmpty) Text(location),
                  const SizedBox(height: 16),
                  Card(
                    child: ListTile(
                      title: Text(quote),
                      subtitle: switch (_text(data['message'])) {
                        final message? => Text(message),
                        null => null,
                      },
                    ),
                  ),
                  if (summary.isEmpty)
                    const Text(
                      'Esta postulación aún no incluye una ficha pública.',
                    ),
                  const SizedBox(height: 16),
                  _ApplicationDecision(reference: application.reference),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ApplicationDecision extends StatefulWidget {
  const _ApplicationDecision({required this.reference});

  final DocumentReference<Map<String, dynamic>> reference;

  @override
  State<_ApplicationDecision> createState() => _ApplicationDecisionState();
}

class _ApplicationDecisionState extends State<_ApplicationDecision> {
  late final _updates = widget.reference.snapshots();
  bool _saving = false;
  String? _error;

  Future<void> _review(String status, String label) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$label postulación'),
        content: const Text('La decisión se guardará en la solicitud.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(label),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.reference.update({
        'status': status,
        'reviewedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      if (mounted) setState(() => _error = 'No se pudo guardar la decisión.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _updates,
    builder: (context, snapshot) {
      if (snapshot.hasError)
        return const Text('No se pudo consultar el estado.');
      if (!snapshot.hasData || _saving) return const LinearProgressIndicator();
      final status = snapshot.data?.data()?['status'];
      if (status != 'submitted') {
        return Text(switch (status) {
          'accepted' => 'Postulación aceptada',
          'rejected' => 'Postulación rechazada',
          _ => 'Postulación no disponible',
        });
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error case final error?) Text(error),
          FilledButton(
            onPressed: () => _review('accepted', 'Aceptar'),
            child: const Text('Aceptar postulación'),
          ),
          OutlinedButton(
            onPressed: () => _review('rejected', 'Rechazar'),
            child: const Text('Rechazar postulación'),
          ),
        ],
      );
    },
  );
}
