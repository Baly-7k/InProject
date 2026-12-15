import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../design/brand.dart';
import 'provider_catalog.dart';
import 'provider_storage_service.dart';

/// Pantalla de gestión de tarifas estándar y portafolio de obras del proveedor.
class ProviderPortfolioRatesScreen extends StatefulWidget {
  const ProviderPortfolioRatesScreen({super.key, required this.userData});

  final Map<String, dynamic> userData;

  @override
  State<ProviderPortfolioRatesScreen> createState() =>
      _ProviderPortfolioRatesScreenState();
}

class _ProviderPortfolioRatesScreenState
    extends State<ProviderPortfolioRatesScreen> {
  final ImagePicker _picker = ImagePicker();
  late List<ProviderRate> _rates;
  late List<PortfolioItem> _portfolio;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final parsed = ProviderUserData.fromUserData(widget.userData);
    _rates = List<ProviderRate>.from(parsed.rates);
    _portfolio = List<PortfolioItem>.from(parsed.portfolio);
  }

  Future<void> _persistChanges({String? successMessage}) async {
    if (Firebase.apps.isEmpty) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _isSaving = true);
    try {
      final serializedRates = _rates.map((r) => r.toMap()).toList();
      final serializedPortfolio = _portfolio.map((p) => p.toMap()).toList();

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        <String, dynamic>{
          'proveedor': <String, dynamic>{
            'rates': serializedRates,
            'portfolio': serializedPortfolio,
          },
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await syncPublicProviderProfile(
        user: user,
        userData: widget.userData,
        tariffs: serializedRates,
        portfolio: serializedPortfolio,
      );

      if (!mounted) return;
      if (successMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(successMessage)),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar cambios: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _openRateDialog({int? editIndex}) async {
    final existing = editIndex != null ? _rates[editIndex] : null;
    final saved = await showDialog<ProviderRate>(
      context: context,
      builder: (_) => _RateFormDialog(existing: existing),
    );

    if (saved == null || !mounted) return;
    setState(() {
      if (editIndex == null) {
        _rates.add(saved);
      } else {
        _rates[editIndex] = saved;
      }
    });
    await _persistChanges(successMessage: 'Tarifario actualizado.');
  }

  Future<void> _addPortfolioWork(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 65,
      maxWidth: 1200,
    );
    if (picked == null || !mounted) return;

    final file = File(picked.path);
    final size = await file.length();
    if (size >= providerMaxImageBytes) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'La imagen supera el límite de 10 MB permitido en Storage.',
          ),
        ),
      );
      return;
    }

    final bytes = await file.readAsBytes();
    if (!mounted) return;

    final draft = await showDialog<_PortfolioDraft>(
      context: context,
      builder: (_) => _PortfolioItemDialog(bytes: bytes),
    );

    if (draft == null || !mounted) return;

    String imageUrl = '';
    if (Firebase.apps.isNotEmpty) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      setState(() => _isSaving = true);
      try {
        final fileName = 'obra_${DateTime.now().millisecondsSinceEpoch}.jpg';
        imageUrl = await uploadOrKeepProviderImage(
          pickedFile: file,
          existingValue: '',
          uid: user.uid,
          storagePath: 'users/${user.uid}/documents/portfolio/$fileName',
          originalName: fileName,
        );
      } catch (e) {
        if (mounted) {
          setState(() => _isSaving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error al subir imagen a Storage: $e')),
          );
        }
        return;
      }
    }

    if (!mounted) return;
    setState(() {
      _portfolio.add(
        PortfolioItem(
          title: draft.title,
          description: draft.description,
          imageUrl: imageUrl,
        ),
      );
    });
    await _persistChanges(successMessage: 'Obra agregada a tu portafolio.');
  }

  void _showPortfolioPicker() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Tomar foto con cámara'),
              onTap: () {
                Navigator.pop(ctx);
                _addPortfolioWork(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir de galería'),
              onTap: () {
                Navigator.pop(ctx);
                _addPortfolioWork(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: InProjectColors.background,
      appBar: AppBar(
        title: const Text('Tarifas y Portafolio'),
        backgroundColor: InProjectColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: <Widget>[
          ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'Mis tarifas estándar',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: InProjectColors.navy,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: InProjectColors.orange,
                      foregroundColor: InProjectColors.navy,
                      minimumSize: const Size(48, 42),
                    ),
                    onPressed: _isSaving ? null : () => _openRateDialog(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Agregar'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_rates.isEmpty)
                const ProviderBox(
                  padding: EdgeInsets.all(18),
                  child: Text(
                    'Aún no registras tarifas referenciales. Agrega tus precios por jornada, m², metro lineal o unidad para presentar tu trabajo.',
                    style: TextStyle(color: InProjectColors.muted, height: 1.5),
                  ),
                )
              else
                ..._rates.asMap().entries.map((entry) {
                  final index = entry.key;
                  final rate = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ProviderBox(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: <Widget>[
                          const CircleAvatar(
                            backgroundColor: Color(0xFFFFF4E0),
                            child: Icon(
                              Icons.sell_outlined,
                              color: InProjectColors.navy,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  rate.concept,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: InProjectColors.navy,
                                  ),
                                ),
                                Text(
                                  'Unidad: ${rate.unit}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: InProjectColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'S/ ${rate.price.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: InProjectColors.navy,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 20,
                              color: InProjectColors.navy,
                            ),
                            onPressed: _isSaving
                                ? null
                                : () => _openRateDialog(editIndex: index),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 20,
                              color: InProjectColors.error,
                            ),
                            onPressed: _isSaving
                                ? null
                                : () async {
                                    setState(() => _rates.removeAt(index));
                                    await _persistChanges(
                                      successMessage: 'Tarifa eliminada.',
                                    );
                                  },
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Portafolio de obras (${_portfolio.length})',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: InProjectColors.navy,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: InProjectColors.navy,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 42),
                    ),
                    onPressed: _isSaving ? null : _showPortfolioPicker,
                    icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: const Text('Subir foto'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_portfolio.isEmpty)
                const ProviderBox(
                  padding: EdgeInsets.all(18),
                  child: Text(
                    'Sube fotografías de tus obras terminadas para mostrar la calidad de tu trabajo a futuros clientes.',
                    style: TextStyle(color: InProjectColors.muted, height: 1.5),
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _portfolio.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemBuilder: (context, index) {
                    final item = _portfolio[index];
                    final photoWidget = buildProviderImageWidget(
                      item.imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                    );

                    return ProviderBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Stack(
                              fit: StackFit.expand,
                              children: <Widget>[
                                photoWidget,
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: CircleAvatar(
                                    radius: 15,
                                    backgroundColor: Colors.black54,
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      icon: const Icon(
                                        Icons.close,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                      onPressed: _isSaving
                                          ? null
                                          : () async {
                                              final removed = _portfolio[index];
                                              setState(
                                                () => _portfolio.removeAt(index),
                                              );
                                              await _persistChanges(
                                                successMessage:
                                                    'Foto eliminada del portafolio.',
                                              );
                                              await deleteStorageUrlSilently(
                                                removed.imageUrl,
                                              );
                                            },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: InProjectColors.navy,
                                  ),
                                ),
                                if (item.description.isNotEmpty)
                                  Text(
                                    item.description,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: InProjectColors.muted,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
          if (_isSaving)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(color: InProjectColors.orange),
            ),
        ],
      ),
    );
  }
}

class _RateFormDialog extends StatefulWidget {
  const _RateFormDialog({this.existing});

  final ProviderRate? existing;

  @override
  State<_RateFormDialog> createState() => _RateFormDialogState();
}

class _RateFormDialogState extends State<_RateFormDialog> {
  late final TextEditingController _conceptCtrl;
  late final TextEditingController _priceCtrl;
  late String _unit;

  @override
  void initState() {
    super.initState();
    _conceptCtrl = TextEditingController(text: widget.existing?.concept ?? '');
    _priceCtrl = TextEditingController(
      text: widget.existing != null
          ? widget.existing!.price.toStringAsFixed(2)
          : '',
    );
    final existingUnit = widget.existing?.unit ?? providerWorkUnits.first;
    _unit = providerWorkUnits.contains(existingUnit)
        ? existingUnit
        : providerWorkUnits.first;
  }

  @override
  void dispose() {
    _conceptCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Agregar tarifa' : 'Editar tarifa'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: _conceptCtrl,
              decoration: const InputDecoration(
                labelText: 'Servicio o concepto',
                hintText: 'Ej. Jornada de albañil / Punto eléctrico',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _unit,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Unidad de medida',
              ),
              items: providerWorkUnits
                  .map(
                    (u) => DropdownMenuItem<String>(
                      value: u,
                      child: Text(u),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _unit = val);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _priceCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Precio referencial (S/)',
                prefixText: 'S/ ',
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final concept = _conceptCtrl.text.trim();
            final parsedPrice =
                double.tryParse(_priceCtrl.text.trim().replaceAll(',', '.'));
            if (concept.isEmpty || parsedPrice == null || parsedPrice <= 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Ingresa un concepto y monto mayor a cero.'),
                ),
              );
              return;
            }
            Navigator.pop(
              context,
              ProviderRate(
                concept: concept,
                unit: _unit,
                price: parsedPrice,
              ),
            );
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _PortfolioDraft {
  const _PortfolioDraft({required this.title, required this.description});

  final String title;
  final String description;
}

class _PortfolioItemDialog extends StatefulWidget {
  const _PortfolioItemDialog({required this.bytes});

  final Uint8List bytes;

  @override
  State<_PortfolioItemDialog> createState() => _PortfolioItemDialogState();
}

class _PortfolioItemDialogState extends State<_PortfolioItemDialog> {
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Detalles de la obra'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                widget.bytes,
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Título del trabajo',
                hintText: 'Ej. Techo metálico cochera',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Descripción breve (opcional)',
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final title = _titleCtrl.text.trim();
            Navigator.pop(
              context,
              _PortfolioDraft(
                title: title.isEmpty ? 'Obra realizada' : title,
                description: _descCtrl.text.trim(),
              ),
            );
          },
          child: const Text('Subir al portafolio'),
        ),
      ],
    );
  }
}
