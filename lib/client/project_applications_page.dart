import 'client_theme.dart';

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
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
            children: [
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PROYECTO',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(letterSpacing: 1),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _text(project['title']) ?? 'Proyecto',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ],
                        ),
                      ),
                      if (proposals.hasData && !proposals.hasError) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(0xFFD6E3FF),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              child: Text(
                                proposals.data!.size == 1
                                    ? '1 postulante'
                                    : '${proposals.data!.size} postulantes',
                                style: const TextStyle(
                                  color: Color(0xFF102A4E),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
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
                  _ApplicationCard(key: ValueKey(doc.id), application: doc),
            ],
          ),
        );
      },
    ),
  );
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({super.key, required this.application});

  final QueryDocumentSnapshot<Map<String, dynamic>> application;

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
        ? 'S/ ${(amount / 100).toStringAsFixed(2)}'
        : 'Pendiente';
    final name = _text(summary['displayName']) ?? 'Proveedor';
    final duration = _text(data['estimatedDuration']);
    final message = _text(data['message']);
    final typography = Theme.of(context).textTheme;
    final profile = application.reference.firestore
        .collection('provider_profiles')
        .doc(application.id);
    return _PublicProviderProfile(
      reference: profile,
      builder: (context, profileData, unavailable) => Card(
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            clientRoute<void>(
              builder: (_) => _PublicProviderProfile(
                reference: profile,
                builder: (context, publicData, unavailable) => Scaffold(
                  backgroundColor: clientPaper,
                  appBar: AppBar(title: const Text('Ficha del postulante')),
                  body: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Text(
                        _text(publicData?['displayName']) ?? name,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      if (specialtyText.isNotEmpty) Text(specialtyText),
                      if (location.isNotEmpty) Text(location),
                      if (publicData != null || unavailable)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: _GuaranteeStatus(profile: publicData),
                        )
                      else
                        const LinearProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(
                        'Propuesta del proveedor',
                        style: typography.titleMedium,
                      ),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _ProposalSummary(
                                quote: quote,
                                duration: duration,
                              ),
                              if (message != null) ...[
                                const Divider(height: 24),
                                Text(message),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _ApplicationDecision(reference: application.reference),
                      if (publicData != null)
                        _ProviderWorks(profile: publicData),
                    ],
                  ),
                ),
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: const Color(0xFFD6E3FF),
                      foregroundColor: const Color(0xFF102A4E),
                      child: Text(
                        (_text(profileData?['displayName']) ?? name)
                            .split(RegExp(r'\s+'))
                            .take(2)
                            .map((part) => part.characters.first.toUpperCase())
                            .join(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _text(profileData?['displayName']) ?? name,
                            style: typography.titleMedium,
                          ),
                          if (specialtyText.isNotEmpty) Text(specialtyText),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: clientInk),
                  ],
                ),
                const SizedBox(height: 12),
                _ProposalSummary(quote: quote, duration: duration),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    _ApplicationStatus(status: data['status']),
                    if (profileData != null || unavailable)
                      _GuaranteeStatus(profile: profileData),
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

class _ProposalSummary extends StatelessWidget {
  const _ProposalSummary({required this.quote, required this.duration});

  final String quote;
  final String? duration;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: const Color(0xFFF3F6FD),
      borderRadius: BorderRadius.circular(12),
    ),
    padding: const EdgeInsets.all(12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _metric(context, 'Cotización', quote)),
        if (duration case final value?) ...[
          const SizedBox(width: 12),
          Expanded(child: _metric(context, 'Plazo', value)),
        ],
      ],
    ),
  );

  Widget _metric(BuildContext context, String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: const Color(0xFF4C5A70)),
      ),
      const SizedBox(height: 2),
      Text(
        value,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
    ],
  );
}

String? _text(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;

class _PublicProviderProfile extends StatefulWidget {
  const _PublicProviderProfile({
    required this.reference,
    required this.builder,
  });

  final DocumentReference<Map<String, dynamic>> reference;
  final Widget Function(BuildContext, Map<String, dynamic>?, bool) builder;

  @override
  State<_PublicProviderProfile> createState() => _PublicProviderProfileState();
}

class _PublicProviderProfileState extends State<_PublicProviderProfile> {
  late final _profile = widget.reference.snapshots();

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _profile,
    builder: (context, snapshot) => widget.builder(
      context,
      snapshot.data?.data(),
      snapshot.hasError || snapshot.data?.exists == false,
    ),
  );
}

class _GuaranteeStatus extends StatelessWidget {
  const _GuaranteeStatus({required this.profile});

  final Map<String, dynamic>? profile;

  @override
  Widget build(BuildContext context) {
    final status = profile?['verificationStatus'];
    final verified = status == null
        ? (profile?['verified'] == true)
        : status == 'verified';
    final colors = Theme.of(context).colorScheme;
    return Chip(
      visualDensity: VisualDensity.compact,
      backgroundColor: verified ? colors.primaryContainer : null,
      avatar: Icon(verified ? Icons.verified : Icons.shield_outlined, size: 17),
      label: Text(
        profile == null
            ? 'Garantía no disponible'
            : verified
            ? 'Garantía Activa'
            : 'Sin Garantía Activa',
      ),
    );
  }
}

class _ApplicationStatus extends StatelessWidget {
  const _ApplicationStatus({required this.status});

  final Object? status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (label, icon, background) = switch (status) {
      'accepted' => (
        'Aceptada',
        Icons.check_circle_outline,
        const Color(0xFFDCFCE7),
      ),
      'rejected' => ('Rechazada', Icons.cancel_outlined, colors.errorContainer),
      'submitted' => ('Por revisar', Icons.schedule, colors.secondaryContainer),
      _ => (
        'Estado no disponible',
        Icons.info_outline,
        colors.surfaceContainer,
      ),
    };

    return Chip(
      visualDensity: VisualDensity.compact,
      backgroundColor: background,
      avatar: Icon(icon, size: 17),
      label: Text(label),
    );
  }
}

class _ProviderWorks extends StatelessWidget {
  const _ProviderWorks({required this.profile});

  final Map<String, dynamic> profile;

  @override
  Widget build(BuildContext context) {
    final rawTariffs = profile['tariffs'];
    final tariffs = rawTariffs is List
        ? rawTariffs.whereType<Map>().where((rate) {
            final price = rate['price'];
            return _text(rate['concept']) != null &&
                price is num &&
                price.isFinite &&
                price >= 0;
          }).toList()
        : const <Map>[];
    final rawPortfolio = profile['portfolio'];
    final portfolio = rawPortfolio is List
        ? rawPortfolio.whereType<Map>().toList()
        : const <Map>[];
    final sectionStyle = Theme.of(context).textTheme.titleMedium;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text('Tarifas referenciales', style: sectionStyle),
        if (tariffs.isEmpty) const Text('Aún no hay tarifas publicadas.'),
        for (final rate in tariffs)
          Card(
            child: ListTile(
              title: Text(_text(rate['concept'])!),
              subtitle: Text(_formatTariff(rate)),
            ),
          ),
        const SizedBox(height: 16),
        Text('Portafolio de obras', style: sectionStyle),
        if (portfolio.isEmpty) const Text('Aún no hay obras publicadas.'),
        for (final work in portfolio) _PortfolioWork(work: work),
      ],
    );
  }
}

String _formatTariff(Map rate) {
  final price = (rate['price'] as num).toStringAsFixed(2);
  final unit = _text(rate['unit']);
  return unit == null ? 'S/ $price' : 'S/ $price por $unit';
}

class _PortfolioWork extends StatelessWidget {
  const _PortfolioWork({required this.work});

  final Map work;

  @override
  Widget build(BuildContext context) {
    final url = Uri.tryParse(_text(work['imageUrl']) ?? '');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (url != null && url.scheme == 'https' && url.host.isNotEmpty)
            Image.network(
              url.toString(),
              width: double.infinity,
              height: 160,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox(
                height: 56,
                child: Center(child: Text('Foto no disponible')),
              ),
            ),
          ListTile(
            title: Text(_text(work['title']) ?? 'Obra realizada'),
            subtitle: switch (_text(work['description'])) {
              final description? => Text(description),
              null => null,
            },
          ),
        ],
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
      if (snapshot.hasError) {
        return const Text('No se pudo consultar el estado.');
      }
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
