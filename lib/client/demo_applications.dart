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
  DemoApplicationStore({
    this.projectTitle = 'Techo metálico y rejas de cochera',
    this.projectLocation = 'Paucarpata, Arequipa',
  });

  final String projectTitle;
  final String projectLocation;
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

class _CandidateSummary extends StatelessWidget {
  const _CandidateSummary(this.candidate);
  final DemoCandidate candidate;

  @override
  Widget build(BuildContext context) {
    final names = candidate.name.split(' ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: panelNavy,
              foregroundColor: Colors.white,
              child: Text(
                names.first[0] + names.last[0],
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    candidate.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: panelNavy,
                    ),
                  ),
                  Text(
                    candidate.specialty,
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.star_rounded,
                  color: Color(0xFFDC8300),
                  size: 19,
                ),
                Text(' ${candidate.rating} (${candidate.reviews})'),
              ],
            ),
            Text(
              candidate.location,
              style: const TextStyle(color: Color(0xFF465870), fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F7FA),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Expanded(child: Text('Propuesta')),
              Text(
                'S/ ${candidate.price.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: panelNavy,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DemoScaffold extends StatelessWidget {
  const _DemoScaffold({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Theme(
    data: ThemeData(
      fontFamily: 'Manrope',
      colorScheme: ColorScheme.fromSeed(seedColor: panelNavy)
          .copyWith(primary: panelNavy),
      textTheme: const TextTheme(
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.4,
          color: Color(0xFF465870),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFDDE4ED)),
        ),
      ),
    ),
    child: Scaffold(
      backgroundColor: panelBackground,
      appBar: AppBar(
        title: Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        foregroundColor: panelNavy,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Text(
              'Demo',
              style: TextStyle(fontSize: 12, color: Color(0xFF526578)),
            ),
          ),
        ],
      ),
      body: SafeArea(top: false, child: child),
    ),
  );
}

class DemoApplicationsPage extends StatefulWidget {
  const DemoApplicationsPage({
    super.key,
    this.projectTitle = 'Techo metálico y rejas de cochera',
    this.projectLocation = 'Paucarpata, Arequipa',
  });
  final String projectTitle;
  final String projectLocation;
  @override
  State<DemoApplicationsPage> createState() => _DemoApplicationsPageState();
}

class _DemoApplicationsPageState extends State<DemoApplicationsPage> {
  late final _store = DemoApplicationStore(
    projectTitle: widget.projectTitle,
    projectLocation: widget.projectLocation,
  );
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
    title: 'Postulaciones',
    child: AnimatedBuilder(
      animation: _store,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            widget.projectTitle,
            style: const TextStyle(
              color: panelNavy,
              fontWeight: FontWeight.w700,
              fontSize: 21,
            ),
          ),
          const SizedBox(height: 4),
          Text(widget.projectLocation),
          const SizedBox(height: 18),
          Text(
            'Postulantes (${_store.candidates.length})',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          if (_store.candidates.isEmpty)
            OutlinedButton(
              onPressed: _store.reset,
              child: const Text('Restablecer demostración'),
            ),
          for (final candidate in _store.candidates)
            _DemoSection(
              title: '',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CandidateSummary(candidate),
                  if (_store.selectedId == candidate.id)
                    const Text(
                      'Seleccionado en esta demostración',
                      style: TextStyle(color: Color(0xFF087A51)),
                    ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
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
          _DemoSection(title: '', child: _CandidateSummary(candidate)),
          _DemoSection(
            title: 'Tarifas de referencia',
            child: Column(
              children: [
                for (final rate in [
                  ('Jornada de 8 horas', candidate.dailyRate),
                  ('Punto de soldadura', 35),
                  ('Metro de estructura', 45),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(child: Text(rate.$1)),
                        Text(
                          'S/ ${rate.$2}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const _DemoSection(
            title: 'Cuadrilla disponible',
            child: Text(
              '2 ayudantes · S/ 60 por día cada uno\n1 operario · S/ 90 por día\n\nSe cotizan por separado.',
            ),
          ),
          const _DemoSection(
            title: 'Trabajos anteriores',
            child: Text(
              'Techo metálico · Rejas de cochera · Estructuras de nave',
            ),
          ),
          const _DemoSection(
            title: 'Opinión de ejemplo',
            child: Text(
              '“Cumplió con los tiempos y entregó el trabajo con buenos acabados.”',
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
            'Simulación sin contratación ni cobros.',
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
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty) ...[
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: panelNavy,
              ),
            ),
            const SizedBox(height: 12),
          ],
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
          const Text('La selección se reinicia al salir de la demo.'),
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
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: panelNavy,
            ),
          ),
          const SizedBox(height: 20),
          _DemoSection(
            title: 'Proyecto',
            child: Text(
              '${widget.store.projectTitle}\n${widget.store.projectLocation}',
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
              'S/ ${widget.candidate.price.toStringAsFixed(2)}\nLa cuadrilla y los servicios adicionales se cotizan aparte.',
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
