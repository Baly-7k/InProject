import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'provider_accreditation_screen.dart';
import 'provider_catalog.dart';

/// Pestaña Inicio (Primer Avance) del Proveedor: resumen profesional,
/// disponibilidad en tiempo real y acceso a Acreditación y Cobertura.
class ProviderHomeTab extends StatefulWidget {
  const ProviderHomeTab({
    super.key,
    required this.userData,
    required this.userRoles,
    required this.onNavigateTab,
    required this.onSwitchRole,
  });

  final Map<String, dynamic> userData;
  final List<dynamic> userRoles;
  final ValueChanged<int> onNavigateTab;
  final ValueChanged<String> onSwitchRole;

  @override
  State<ProviderHomeTab> createState() => _ProviderHomeTabState();
}

class _ProviderHomeTabState extends State<ProviderHomeTab> {
  bool _updatingAvailability = false;

  Future<void> _toggleAvailability(bool value) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _updatingAvailability = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        <String, dynamic>{'providerAvailable': value},
        SetOptions(merge: true),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value
                ? 'Ahora estás EN LÍNEA (Disponible).'
                : 'Tu estado cambió a NO DISPONIBLE.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo actualizar disponibilidad: $e')),
      );
    } finally {
      if (mounted) setState(() => _updatingAvailability = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.userData;
    final fullName = [
      data['nombre']?.toString() ?? 'Proveedor',
      data['apellidoPaterno']?.toString() ?? '',
    ].where((s) => s.trim().isNotEmpty).join(' ');

    final category = data['providerCategory']?.toString();
    final professions = List<String>.from(
      data['providerProfessions'] ?? <dynamic>[],
    );
    final docs = data['documentos'] as Map<String, dynamic>? ??
        <String, dynamic>{};
    final hasDni = (docs['dni_anverso']?.toString().isNotEmpty ?? false) &&
        (docs['dni_reverso']?.toString().isNotEmpty ?? false);

    final isAvailable = data['providerAvailable'] ?? true;
    final isAccredited = data['providerAccredited'] == true;
    final allPeru = data['providerCoverageAllPeru'] == true;
    final departments = List<String>.from(
      data['providerDepartments'] ?? <dynamic>[],
    );
    final districts = data['providerDistricts']?.toString() ?? '';

    final hasClientRole =
        widget.userRoles.map((r) => r.toString()).contains('cliente');

    ImageProvider? avatar;
    final img = data['imagen']?.toString();
    if (img != null && img.isNotEmpty) {
      try {
        avatar = MemoryImage(base64Decode(img));
      } catch (_) {}
    }

    final coverageText = allPeru
        ? 'Todo el Perú (24 departamentos)'
        : (departments.isEmpty
            ? 'Cobertura sin configurar'
            : departments.join(', '));

    return ColoredBox(
      color: providerBackground,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          // Cabecera principal del proveedor
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: providerNavy,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.white,
                      backgroundImage: avatar,
                      child: avatar == null
                          ? const Icon(
                              Icons.engineering,
                              color: providerNavy,
                              size: 30,
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            fullName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            professions.isNotEmpty
                                ? professions.join(' • ')
                                : (category ?? 'Oficio por configurar'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFDCE6F5),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _StatusBadge(
                      icon: hasDni ? Icons.verified_user : Icons.pending_outlined,
                      label: hasDni ? 'DNI Verificado' : 'DNI Pendiente',
                      color: hasDni
                          ? const Color(0xFF22C55E)
                          : const Color(0xFFF59E0B),
                    ),
                    _StatusBadge(
                      icon: Icons.location_on_outlined,
                      label: coverageText,
                      color: const Color(0xFF60A5FA),
                    ),
                  ],
                ),
                if (hasClientRole) ...<Widget>[
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: providerOrange,
                        side: const BorderSide(color: providerOrange),
                      ),
                      onPressed: () => widget.onSwitchRole('cliente'),
                      icon: const Icon(Icons.swap_horiz, size: 18),
                      label: const Text('Ir a Modo Cliente'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Toggle de disponibilidad
          ProviderBox(
            child: SwitchListTile(
              title: Text(
                isAvailable == true
                    ? 'Estado: EN LÍNEA (Disponible)'
                    : 'Estado: NO DISPONIBLE',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isAvailable == true
                      ? const Color(0xFF15803D)
                      : providerMutedText,
                ),
              ),
              subtitle: const Text(
                'Actívalo para mostrarte disponible ante solicitudes.',
              ),
              activeThumbColor: const Color(0xFF16A34A),
              value: isAvailable == true,
              onChanged: _updatingAvailability ? null : _toggleAvailability,
            ),
          ),
          const SizedBox(height: 14),

          // Tarjeta de acreditación con borde completo sin cortes
          ProviderBox(
            color: isAccredited ? Colors.white : const Color(0xFFFFF8E6),
            borderColor: isAccredited ? providerBorderColor : providerOrange,
            padding: const EdgeInsets.all(16),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ProviderAccreditationScreen(userData: data),
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: (isAccredited ? providerNavy : providerOrange)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isAccredited
                        ? Icons.badge_outlined
                        : Icons.assignment_late_outlined,
                    color:
                        isAccredited ? providerNavy : const Color(0xFFB45309),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        isAccredited
                            ? 'Acreditación y cobertura configurada'
                            : 'Completa tu acreditación de oficio',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: providerNavy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isAccredited
                            ? 'Toca para editar tu categoría, profesiones o departamentos.'
                            : 'Selecciona tu categoría, hasta 5 profesiones y tu cobertura geográfica.',
                        style: const TextStyle(
                          fontSize: 13,
                          color: providerMutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, color: providerMutedText),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Resumen actual del perfil técnico guardado
          ProviderBox(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Resumen de tu perfil técnico',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: providerNavy,
                  ),
                ),
                const SizedBox(height: 10),
                _SummaryRow(
                  label: 'Categoría',
                  value: category ?? 'Sin definir',
                ),
                const SizedBox(height: 6),
                _SummaryRow(
                  label: 'Profesiones',
                  value: professions.isEmpty
                      ? 'Sin seleccionar'
                      : professions.join(', '),
                ),
                const SizedBox(height: 6),
                _SummaryRow(
                  label: 'Cobertura',
                  value: districts.isNotEmpty
                      ? '$coverageText ($districts)'
                      : coverageText,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Botones de navegación rápida a los demás apartados
          Row(
            children: <Widget>[
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: providerNavy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => widget.onNavigateTab(1),
                  icon: const Icon(Icons.work_outline),
                  label: const Text('Trabajos'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: providerNavy,
                    side: const BorderSide(color: providerNavy),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => widget.onNavigateTab(2),
                  icon: const Icon(Icons.account_balance_wallet_outlined),
                  label: const Text('Billetera'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 96,
          child: Text(
            '$label:',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: providerMutedText,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 13, color: providerNavy),
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.65)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
