import 'package:material_ui/material_ui.dart';

import '../panel/dashboard_views.dart';

const demoApplicationsRoute = '/cliente/postulaciones-demo';

class DemoCandidate {
  const DemoCandidate(
    this.id,
    this.name,
    this.specialty,
    this.price,
    this.rating,
    this.reviews,
    this.dailyRate,
    this.location,
  );
  final String id, name, specialty, location;
  final int price, reviews, dailyRate;
  final double rating;
}

const demoCandidates = [
  DemoCandidate(
    'roberto',
    'Roberto Vargas',
    'Soldador homologado 6G',
    480,
    4.9,
    28,
    120,
    'Paucarpata, Arequipa',
  ),
  DemoCandidate(
    'marcos',
    'Marcos Quispe',
    'Fierrero y estructuras',
    520,
    4.7,
    19,
    130,
    'Mariano Melgar, Arequipa',
  ),
  DemoCandidate(
    'juan',
    'Juan Carlos Ramos',
    'Carpintería y metal',
    450,
    4.8,
    14,
    110,
    'Yura, Arequipa',
  ),
];

class DemoApplicationStore extends ChangeNotifier {
  final Set<String> _discarded = {};
  String? _selectedId;
  String? get selectedId => _selectedId;
  List<DemoCandidate> get candidates => List.unmodifiable(
    demoCandidates.where((candidate) => !_discarded.contains(candidate.id)),
  );
  void select(String id) {
    if (!candidates.any((candidate) => candidate.id == id)) {
      throw ArgumentError('La propuesta ya no está disponible.');
    }
    _selectedId = id;
    notifyListeners();
  }

  void discard(String id) {
    if (_selectedId == id) throw StateError('Primero cambia la selección.');
    if (!candidates.any((candidate) => candidate.id == id)) {
      throw ArgumentError('No existe la propuesta.');
    }
    _discarded.add(id);
    notifyListeners();
  }

  void restore(String id) {
    if (_discarded.remove(id)) notifyListeners();
  }

  void reset() {
    _discarded.clear();
    _selectedId = null;
    notifyListeners();
  }
}

void openDemoApplications(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: demoApplicationsRoute),
      builder: (_) => const DemoApplicationsPage(),
    ),
  );
}

class _DemoScaffold extends StatelessWidget {
  const _DemoScaffold({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: panelBackground,
    appBar: AppBar(
      title: Text(title),
      backgroundColor: panelNavy,
      foregroundColor: Colors.white,
    ),
    body: Column(
      children: [
        const ColoredBox(
          color: Color(0xFFFFF1CB),
          child: Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: Text(
                'Demostración · Datos de ejemplo\nSin contratación ni pagos reales',
                textAlign: TextAlign.center,
                style: TextStyle(color: panelNavy, fontSize: 12),
              ),
            ),
          ),
        ),
        Expanded(child: child),
      ],
    ),
  );
}

class DemoApplicationsPage extends StatefulWidget {
  const DemoApplicationsPage({super.key});
  @override
  State<DemoApplicationsPage> createState() => _DemoApplicationsPageState();
}

class _DemoApplicationsPageState extends State<DemoApplicationsPage> {
  final _store = DemoApplicationStore();
  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  Future<void> _discard(DemoCandidate candidate) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Descartar propuesta'),
        content: Text(
          '¿Descartar la propuesta de ${candidate.name}? Este cambio solo afecta esta demostración.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    _store.discard(candidate.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Propuesta descartada en la demostración.'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => _store.restore(candidate.id),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _DemoScaffold(
    title: 'Postulaciones del proyecto',
    child: AnimatedBuilder(
      animation: _store,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Techo metálico y rejas de cochera',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: panelNavy,
            ),
          ),
          const SizedBox(height: 8),
          const Text('Proyecto de ejemplo · Paucarpata, Arequipa'),
          const SizedBox(height: 20),
          Text(
            'Postulantes (${_store.candidates.length})',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: panelNavy,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Compara las propuestas y revisa el perfil antes de elegir.',
          ),
          const SizedBox(height: 16),
          if (_store.candidates.isEmpty) ...[
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No quedan propuestas en esta demostración.',
                textAlign: TextAlign.center,
              ),
            ),
            OutlinedButton(
              onPressed: _store.reset,
              child: const Text('Restablecer demostración'),
            ),
          ],
          for (final candidate in _store.candidates)
            Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const CircleAvatar(
                          backgroundColor: panelOrange,
                          foregroundColor: panelNavy,
                          child: Icon(Icons.engineering_outlined),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                candidate.name,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: panelNavy,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(candidate.specialty),
                              const SizedBox(height: 6),
                              Text(
                                '★ ${candidate.rating} (${candidate.reviews} opiniones de ejemplo)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF65758D),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Propuesta: S/ ${candidate.price.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Color(0xFF087A51),
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (_store.selectedId == candidate.id)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Seleccionado en esta demostración',
                          style: TextStyle(
                            color: Color(0xFF087A51),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => DemoProfessionalPage(
                                candidate: candidate,
                                store: _store,
                              ),
                            ),
                          ),
                          child: const Text('Ver perfil'),
                        ),
                        OutlinedButton(
                          onPressed: _store.selectedId == candidate.id
                              ? null
                              : () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => DemoSelectionPage(
                                      candidate: candidate,
                                      store: _store,
                                    ),
                                  ),
                                ),
                          child: const Text('Revisar propuesta'),
                        ),
                        TextButton(
                          onPressed: _store.selectedId == candidate.id
                              ? null
                              : () => _discard(candidate),
                          child: const Text('Descartar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class DemoProfessionalPage extends StatelessWidget {
  const DemoProfessionalPage({
    super.key,
    required this.candidate,
    required this.store,
  });
  final DemoCandidate candidate;
  final DemoApplicationStore store;
  @override
  Widget build(BuildContext context) => _DemoScaffold(
    title: 'Ficha del profesional',
    child: AnimatedBuilder(
      animation: store,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const CircleAvatar(
            radius: 35,
            backgroundColor: panelOrange,
            foregroundColor: panelNavy,
            child: Icon(Icons.engineering_outlined, size: 38),
          ),
          const SizedBox(height: 16),
          Text(
            candidate.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: panelNavy,
            ),
          ),
          const SizedBox(height: 6),
          Text(candidate.specialty, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(candidate.location, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(
            '★ ${candidate.rating} · ${candidate.reviews} opiniones de ejemplo',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          const _DemoSection(
            title: 'Cuadrilla y oficios disponibles',
            child: Text(
              'Ejemplo de equipo para este servicio:\n• 2 ayudantes: S/ 60 por día cada uno.\n• 1 operario de corte: S/ 90 por día.\nLa cuadrilla no está incluida automáticamente en la propuesta.',
            ),
          ),
          _DemoSection(
            title: 'Tarifas de referencia',
            child: Text(
              'Jornada (8 horas): S/ ${candidate.dailyRate.toStringAsFixed(2)}\nPunto de soldadura: S/ 35.00\nMetro de estructura: S/ 45.00\nValores ilustrativos; no constituyen una cotización real.',
            ),
          ),
          _DemoSection(
            title: 'Trabajos anteriores · ejemplos',
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final item in [
                  'Techo metálico',
                  'Rejas de cochera',
                  'Estructuras de nave',
                ])
                  Chip(
                    avatar: const Icon(Icons.construction_outlined, size: 18),
                    label: Text(item),
                  ),
              ],
            ),
          ),
          const _DemoSection(
            title: 'Opinión de ejemplo',
            child: Text(
              '“Cumplió con los tiempos y entregó el trabajo con buenos acabados.”\nComentario ilustrativo para revisar el diseño de la ficha.',
            ),
          ),
          Text(
            'Propuesta para el proyecto: S/ ${candidate.price.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: panelNavy,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: panelNavy,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: store.selectedId == candidate.id
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          DemoSelectionPage(candidate: candidate, store: store),
                    ),
                  ),
            icon: const Icon(Icons.fact_check_outlined),
            label: Text(
              store.selectedId == candidate.id
                  ? 'Seleccionado en la demostración'
                  : 'Seleccionar propuesta',
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Seleccionar una propuesta aquí no contrata al profesional ni genera cobros.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF65758D), height: 1.5),
          ),
        ],
      ),
    ),
  );
}

class _DemoSection extends StatelessWidget {
  const _DemoSection({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 16),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: panelNavy,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    ),
  );
}

class DemoSelectionPage extends StatefulWidget {
  const DemoSelectionPage({
    super.key,
    required this.candidate,
    required this.store,
  });
  final DemoCandidate candidate;
  final DemoApplicationStore store;
  @override
  State<DemoSelectionPage> createState() => _DemoSelectionPageState();
}

class _DemoSelectionPageState extends State<DemoSelectionPage> {
  bool _accepted = false;
  bool _confirmed = false;
  @override
  Widget build(BuildContext context) => _DemoScaffold(
    title: _confirmed ? 'Selección de ejemplo' : 'Confirmar selección',
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        if (_confirmed) ...[
          const Icon(
            Icons.check_circle_outline,
            color: Color(0xFF087A51),
            size: 70,
          ),
          const SizedBox(height: 20),
          const Text(
            'Selección guardada en la demostración',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: panelNavy,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Elegiste la propuesta de ${widget.candidate.name}. Puedes volver a la lista y comparar otras opciones.',
          ),
          const SizedBox(height: 12),
          const Text(
            'No se envió ninguna notificación, no se contrató al profesional y no se realizó ningún pago. Al salir de la demostración, esta selección se reinicia.',
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.of(context).popUntil(
              (route) =>
                  route.settings.name == demoApplicationsRoute || route.isFirst,
            ),
            child: const Text('Volver a postulantes'),
          ),
        ] else ...[
          const Text(
            'Revisa tu elección',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: panelNavy,
            ),
          ),
          const SizedBox(height: 20),
          const _DemoSection(
            title: 'Proyecto de ejemplo',
            child: Text(
              'Techo metálico y rejas de cochera\nPaucarpata, Arequipa',
            ),
          ),
          _DemoSection(
            title: 'Profesional',
            child: Text(
              '${widget.candidate.name}\n${widget.candidate.specialty}',
            ),
          ),
          _DemoSection(
            title: 'Monto propuesto',
            child: Text(
              'S/ ${widget.candidate.price.toStringAsFixed(2)}\nNo se realizará ningún cobro. No incluye automáticamente ayudantes ni servicios adicionales.',
            ),
          ),
          if (widget.store.selectedId != null &&
              widget.store.selectedId != widget.candidate.id)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Esta elección reemplazará tu selección anterior dentro de la demostración.',
              ),
            ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _accepted,
            onChanged: (value) => setState(() => _accepted = value ?? false),
            title: const Text('He revisado la propuesta de ejemplo.'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: panelNavy,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: !_accepted
                ? null
                : () {
                    widget.store.select(widget.candidate.id);
                    setState(() => _confirmed = true);
                  },
            child: const Text('Confirmar selección (demo)'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Seguir comparando'),
          ),
        ],
      ],
    ),
  );
}
