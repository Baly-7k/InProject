import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../design/brand.dart';
import 'provider_catalog.dart';

/// Pantalla de acreditación de oficio, documentos y cobertura geográfica del proveedor.
class ProviderAccreditationScreen extends StatefulWidget {
  const ProviderAccreditationScreen({super.key, required this.userData});

  final Map<String, dynamic> userData;

  @override
  State<ProviderAccreditationScreen> createState() =>
      _ProviderAccreditationScreenState();
}

class _ProviderAccreditationScreenState
    extends State<ProviderAccreditationScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _districtsController = TextEditingController();

  late String _selectedCategory;
  late List<String> _selectedProfessions;
  late bool _allPeru;
  late List<String> _selectedDepartments;

  String? _dniAnversoBase64;
  String? _dniReversoBase64;
  String? _antecedentesBase64;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final categories = providerCategoriesCatalog.keys.toList();
    final savedCat = widget.userData['providerCategory']?.toString();
    _selectedCategory = (savedCat != null && categories.contains(savedCat))
        ? savedCat
        : categories.first;

    _selectedProfessions = List<String>.from(
      widget.userData['providerProfessions'] ?? <dynamic>[],
    );
    _allPeru = widget.userData['providerCoverageAllPeru'] == true;
    _selectedDepartments = List<String>.from(
      widget.userData['providerDepartments'] ?? <dynamic>[],
    );
    _districtsController.text =
        widget.userData['providerDistricts']?.toString() ?? '';

    final docs = widget.userData['documentos'] as Map<String, dynamic>? ??
        <String, dynamic>{};
    _dniAnversoBase64 = docs['dni_anverso']?.toString();
    _dniReversoBase64 = docs['dni_reverso']?.toString();
    _antecedentesBase64 = docs['antecedentes']?.toString();
  }

  @override
  void dispose() {
    _districtsController.dispose();
    super.dispose();
  }

  Future<void> _pickDocument(String docKey, ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 35,
      maxWidth: 900,
    );
    if (picked == null) return;
    final bytes = await File(picked.path).readAsBytes();
    final encoded = base64Encode(bytes);
    if (!mounted) return;
    setState(() {
      if (docKey == 'dni_anverso') _dniAnversoBase64 = encoded;
      if (docKey == 'dni_reverso') _dniReversoBase64 = encoded;
      if (docKey == 'antecedentes') _antecedentesBase64 = encoded;
    });
  }

  void _showPickerSheet(String docKey, String title) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text('Tomar foto ($title)'),
              onTap: () {
                Navigator.pop(ctx);
                _pickDocument(docKey, ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text('Elegir de galería ($title)'),
              onTap: () {
                Navigator.pop(ctx);
                _pickDocument(docKey, ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _toggleProfession(String profession, bool selected) {
    setState(() {
      if (selected) {
        if (_selectedProfessions.length >= 5) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Puedes seleccionar hasta 5 profesiones.'),
            ),
          );
          return;
        }
        if (!_selectedProfessions.contains(profession)) {
          _selectedProfessions.add(profession);
        }
      } else {
        _selectedProfessions.remove(profession);
      }
    });
  }

  void _toggleDepartment(String dept, bool selected) {
    setState(() {
      if (selected) {
        if (!_selectedDepartments.contains(dept)) {
          _selectedDepartments.add(dept);
        }
        if (_selectedDepartments.length >= peruDepartments.length) {
          _allPeru = true;
          _selectedDepartments.clear();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Seleccionaste los 24 departamentos: cobertura ajustada a Todo el Perú.',
              ),
            ),
          );
        }
      } else {
        _selectedDepartments.remove(dept);
      }
    });
  }

  Future<void> _saveAccreditation() async {
    if (_selectedProfessions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona al menos una profesión.')),
      );
      return;
    }
    if (!_allPeru && _selectedDepartments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Indica cobertura nacional o elige al menos un departamento.',
          ),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        <String, dynamic>{
          'providerCategory': _selectedCategory,
          'providerProfessions': _selectedProfessions,
          'providerCoverageAllPeru': _allPeru,
          'providerDepartments': _allPeru ? <String>[] : _selectedDepartments,
          'providerDistricts': _districtsController.text.trim(),
          'providerAccredited': true,
          'documentos': <String, dynamic>{
            'dni_anverso': _dniAnversoBase64 ?? '',
            'dni_reverso': _dniReversoBase64 ?? '',
            'antecedentes': _antecedentesBase64 ?? '',
          },
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Acreditación y cobertura guardadas correctamente.'),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar acreditación: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final professionsForCategory =
        providerCategoriesCatalog[_selectedCategory] ?? <String>[];

    return Scaffold(
      backgroundColor: InProjectColors.background,
      appBar: AppBar(
        title: const Text('Acreditación de Proveedor'),
        backgroundColor: InProjectColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          _SectionBox(
            title: '1. Categoría y profesiones (máx. 5)',
            subtitle:
                'Elige tu categoría principal y las especialidades que dominas.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Categoría técnica',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: InProjectColors.border),
                    ),
                  ),
                  items: providerCategoriesCatalog.keys
                      .map(
                        (cat) => DropdownMenuItem<String>(
                          value: cat,
                          child: Text(cat),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _selectedCategory = value);
                  },
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: professionsForCategory.map((prof) {
                    final selected = _selectedProfessions.contains(prof);
                    return FilterChip(
                      label: Text(prof),
                      selected: selected,
                      selectedColor:
                          InProjectColors.orange.withValues(alpha: 0.25),
                      checkmarkColor: InProjectColors.navy,
                      onSelected: (val) => _toggleProfession(prof, val),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Text(
                  'Seleccionadas (${_selectedProfessions.length}/5): '
                  '${_selectedProfessions.isEmpty ? "Ninguna" : _selectedProfessions.join(", ")}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: InProjectColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: InProjectSpacing.medium),
          _SectionBox(
            title: '2. Cobertura geográfica',
            subtitle:
                'Define dónde puedes atender visitas técnicas y ejecutar trabajos.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Todo el Perú (24 departamentos)',
                    style: TextStyle(color: InProjectColors.navy),
                  ),
                  activeThumbColor: InProjectColors.orange,
                  value: _allPeru,
                  onChanged: (val) => setState(() => _allPeru = val),
                ),
                if (!_allPeru) ...<Widget>[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: peruDepartments.map((dept) {
                      final selected = _selectedDepartments.contains(dept);
                      return FilterChip(
                        label: Text(dept, style: const TextStyle(fontSize: 12)),
                        selected: selected,
                        selectedColor:
                            InProjectColors.navy.withValues(alpha: 0.14),
                        onSelected: (val) => _toggleDepartment(dept, val),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _districtsController,
                  decoration: InputDecoration(
                    labelText: 'Distritos o zonas prioritarias (opcional)',
                    hintText: 'Ej. Paucarpata, Cayma, Miraflores',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: InProjectColors.border),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: InProjectSpacing.medium),
          _SectionBox(
            title: '3. Documentos de verificación',
            subtitle:
                'Tu DNI valida tu identidad. Los antecedentes puedes subirlos ahora o después.',
            child: Column(
              children: <Widget>[
                _DocumentTile(
                  label: 'DNI Anverso',
                  hasFile: (_dniAnversoBase64 ?? '').isNotEmpty,
                  onTap: () => _showPickerSheet('dni_anverso', 'DNI Anverso'),
                ),
                const SizedBox(height: 8),
                _DocumentTile(
                  label: 'DNI Reverso',
                  hasFile: (_dniReversoBase64 ?? '').isNotEmpty,
                  onTap: () => _showPickerSheet('dni_reverso', 'DNI Reverso'),
                ),
                const SizedBox(height: 8),
                _DocumentTile(
                  label: 'Antecedentes policiales / judiciales (opcional)',
                  hasFile: (_antecedentesBase64 ?? '').isNotEmpty,
                  onTap: () => _showPickerSheet('antecedentes', 'Antecedentes'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: InProjectColors.navy,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: _isSaving ? null : _saveAccreditation,
            child: _isSaving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Guardar acreditación y cobertura',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SectionBox extends StatelessWidget {
  const _SectionBox({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ProviderBox(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: InProjectColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 13, color: InProjectColors.muted),
          ),
          const SizedBox(height: InProjectSpacing.medium),
          child,
        ],
      ),
    );
  }
}

class _DocumentTile extends StatelessWidget {
  const _DocumentTile({
    required this.label,
    required this.hasFile,
    required this.onTap,
  });

  final String label;
  final bool hasFile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ProviderBox(
      radius: 12,
      color: hasFile ? const Color(0xFFF1FAF3) : InProjectColors.background,
      borderColor:
          hasFile ? InProjectColors.success : InProjectColors.border,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: <Widget>[
          Icon(
            hasFile ? Icons.check_circle : Icons.upload_file_outlined,
            color: hasFile ? InProjectColors.success : InProjectColors.navy,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    color: InProjectColors.navy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hasFile ? 'Documento cargado' : 'Pendiente (toca para cargar)',
                  style: TextStyle(
                    fontSize: 12,
                    color: hasFile
                        ? InProjectColors.success
                        : InProjectColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: InProjectColors.muted),
        ],
      ),
    );
  }
}
