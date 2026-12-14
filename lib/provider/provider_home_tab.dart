import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../design/brand.dart';
import '../design/components.dart';
import 'provider_accreditation_screen.dart';
import 'provider_catalog.dart';
import 'provider_public_profile_screen.dart';
import 'provider_rates_screen.dart';
import 'provider_storage_service.dart';

/// Pestaña Inicio (Primer Avance) del Proveedor alineada al sistema visual
/// compartido (`lib/design/`).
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
        <String, dynamic>{
          'proveedor': <String, dynamic>{'available': value},
          'updatedAt': FieldValue.serverTimestamp(),
        },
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
    final parsed = ProviderUserData.fromUserData(data);
    final fullName = <String>[
      data['nombre']?.toString() ?? 'Proveedor',
      data['apellidoPaterno']?.toString() ?? '',
    ].where((s) => s.trim().isNotEmpty).join(' ');

    final category = parsed.category;
    final professions = parsed.professions;
    final docs = data['documentos'] as Map<String, dynamic>? ??
        <String, dynamic>{};
    final hasDni = (docs['dni_anverso']?.toString().isNotEmpty ?? false) &&
        (docs['dni_reverso']?.toString().isNotEmpty ?? false);

    final isAvailable = parsed.available;
    final isAccredited = parsed.accredited;
    final allPeru = parsed.coverageAllPeru;
    final departments = parsed.departments;
    final districts = parsed.districts;
    final rates = parsed.rates;
    final portfolio = parsed.portfolio;

    final hasClientRole =
        widget.userRoles.map((r) => r.toString()).contains('cliente');

    final avatar = resolveProviderImageProvider(data['imagen']?.toString());

    final coverageText = allPeru
        ? 'Todo el Perú (24 departamentos)'
        : (departments.isEmpty
            ? 'Cobertura sin configurar'
            : departments.join(', '));

    return ColoredBox(
      color: InProjectColors.background,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text(
            'Hola, $fullName',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: InProjectColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Panel del proveedor • Conectando oportunidades.',
            style: TextStyle(color: InProjectColors.muted),
          ),
          const SizedBox(height: 20),

          // Tarjeta hero azul marino consistente con el apartado de Cliente
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: InProjectColors.navy,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: Colors.white,
                      backgroundImage: avatar,
                      child: avatar == null
                          ? const Icon(
                              Icons.engineering_outlined,
                              color: InProjectColors.navy,
                              size: 28,
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            professions.isNotEmpty
                                ? professions.join(' • ')
                                : (category ?? 'Oficio por configurar'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            coverageText,
                            maxLines: 1,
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
                const SizedBox(height: 14),
                Wrap(
                  spacing: InProjectSpacing.small,
                  runSpacing: InProjectSpacing.small,
                  children: <Widget>[
                    _HeroBadge(
                      icon: hasDni
                          ? Icons.verified_user_outlined
                          : Icons.pending_outlined,
                      label: hasDni ? 'DNI Verificado' : 'DNI Pendiente',
                      color: hasDni
                          ? const Color(0xFF22C55E)
                          : InProjectColors.orange,
                    ),
                    _HeroBadge(
                      icon: Icons.circle,
                      label: isAvailable == true ? 'En línea' : 'No disponible',
                      color: isAvailable == true
                          ? const Color(0xFF22C55E)
                          : const Color(0xFF94A3B8),
                    ),
                  ],
                ),
                if (hasClientRole) ...<Widget>[
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: InProjectColors.orange,
                      foregroundColor: InProjectColors.navy,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => widget.onSwitchRole('cliente'),
                    icon: const Icon(Icons.swap_horiz, size: 18),
                    label: const Text(
                      'Ir a Modo Cliente',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: InProjectSpacing.medium),

          // Toggle de disponibilidad en tiempo real
          ProviderBox(
            child: SwitchListTile(
              title: Text(
                isAvailable == true
                    ? 'Estado: EN LÍNEA (Disponible)'
                    : 'Estado: NO DISPONIBLE',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: isAvailable == true
                      ? InProjectColors.success
                      : InProjectColors.muted,
                ),
              ),
              subtitle: const Text(
                'Actívalo para mostrarte disponible ante solicitudes.',
                style: TextStyle(color: InProjectColors.muted),
              ),
              activeThumbColor: InProjectColors.success,
              value: isAvailable == true,
              onChanged: _updatingAvailability ? null : _toggleAvailability,
            ),
          ),
          const SizedBox(height: InProjectSpacing.medium),

          // Tarjeta de acreditación de oficio y cobertura
          ProviderBox(
            color: isAccredited ? Colors.white : const Color(0xFFFFF8E6),
            borderColor:
                isAccredited ? InProjectColors.border : InProjectColors.orange,
            padding: const EdgeInsets.all(InProjectSpacing.medium),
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
                    color: (isAccredited
                            ? InProjectColors.navy
                            : InProjectColors.orange)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isAccredited
                        ? Icons.badge_outlined
                        : Icons.assignment_late_outlined,
                    color: isAccredited
                        ? InProjectColors.navy
                        : const Color(0xFFC77700),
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
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: InProjectColors.navy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isAccredited
                            ? 'Toca para editar tu categoría, profesiones o departamentos.'
                            : 'Selecciona tu categoría, hasta 5 profesiones y tu cobertura geográfica.',
                        style: const TextStyle(
                          fontSize: 13,
                          color: InProjectColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, color: InProjectColors.muted),
              ],
            ),
          ),
          const SizedBox(height: InProjectSpacing.medium),

          // Tarjeta de Tarifas y Portafolio de obras (nuevo apartado)
          ProviderBox(
            padding: const EdgeInsets.all(InProjectSpacing.medium),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ProviderPortfolioRatesScreen(userData: data),
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: InProjectColors.navy.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.photo_library_outlined,
                    color: InProjectColors.navy,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Tarifas y portafolio de obras',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: InProjectColors.navy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${rates.length} tarifa(s) • ${portfolio.length} foto(s) registradas',
                        style: const TextStyle(
                          fontSize: 13,
                          color: InProjectColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, color: InProjectColors.muted),
              ],
            ),
          ),
          const SizedBox(height: InProjectSpacing.medium),

          // Tarjeta de Vista previa pública (Cómo me ven los clientes - Pág. 4 PDF)
          ProviderBox(
            padding: const EdgeInsets.all(InProjectSpacing.medium),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ProviderPublicProfileScreen(userData: data),
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: InProjectColors.orange.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.visibility_outlined,
                    color: InProjectColors.navy,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Cómo me ven los clientes',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: InProjectColors.navy,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Previsualiza tu ficha pública, insignias, tarifas y portafolio.',
                        style: TextStyle(
                          fontSize: 13,
                          color: InProjectColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, color: InProjectColors.muted),
              ],
            ),
          ),
          const SizedBox(height: InProjectSpacing.medium),

          // Resumen técnico con InProjectStatus
          ProviderBox(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Resumen de tu perfil técnico',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: InProjectColors.navy,
                        ),
                      ),
                    ),
                    InProjectStatus(
                      label: isAccredited ? 'Acreditado' : 'Pendiente',
                      color: isAccredited
                          ? InProjectColors.success
                          : const Color(0xFFC77700),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _SummaryRow(
                  label: 'Categoría',
                  value: category ?? 'Sin definir',
                ),
                const SizedBox(height: 8),
                _SummaryRow(
                  label: 'Profesiones',
                  value: professions.isEmpty
                      ? 'Sin seleccionar'
                      : professions.join(', '),
                ),
                const SizedBox(height: 8),
                _SummaryRow(
                  label: 'Cobertura',
                  value: districts.isNotEmpty
                      ? '$coverageText ($districts)'
                      : coverageText,
                ),
                if (!hasDni || !isAccredited) ...<Widget>[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF9A5B00),
                        side: const BorderSide(color: Color(0xFFE7C770)),
                        backgroundColor: const Color(0xFFFFF8E6),
                      ),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ProviderAccreditationScreen(userData: data),
                        ),
                      ),
                      icon: const Icon(Icons.assignment_late_outlined),
                      label: const Text('Resolver pendiente'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Accesos directos con botones estandarizados
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: InProjectColors.navy,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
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
                    foregroundColor: InProjectColors.navy,
                    side: const BorderSide(color: InProjectColors.border),
                    minimumSize: const Size(48, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => widget.onNavigateTab(2),
                  icon: const Icon(Icons.account_balance_wallet_outlined),
                  label: const Text('Billetera'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: InProjectColors.navy,
            ),
            onPressed: () => widget.onNavigateTab(3),
            icon: const Icon(Icons.help_outline),
            label: const Text('¿Necesitas ayuda?'),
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
              color: InProjectColors.muted,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 14, color: InProjectColors.navy),
          ),
        ),
      ],
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge({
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
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.65)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
