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

/// Pestaña Inicio del Proveedor alineada al diseño del módulo Cliente
/// (`PageView` interactivo + grilla de accesos en 2 columnas).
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
  final PageController _carouselController = PageController(
    viewportFraction: 0.92,
  );
  int _carouselIndex = 0;
  bool _updatingAvailability = false;

  @override
  void dispose() {
    _carouselController.dispose();
    super.dispose();
  }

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

  void _openAccreditation(Map<String, dynamic> data) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ProviderAccreditationScreen(userData: data),
      ),
    );
  }

  void _openRates(Map<String, dynamic> data) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ProviderPortfolioRatesScreen(userData: data),
      ),
    );
  }

  void _openPublicProfile(Map<String, dynamic> data) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ProviderPublicProfileScreen(userData: data),
      ),
    );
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

    final professionHeadline = professions.isNotEmpty
        ? professions.join(' • ')
        : (category ?? 'Oficio por configurar');

    final quickActions = <_HomeGridAction>[
      _HomeGridAction(
        icon: isAccredited
            ? Icons.badge_outlined
            : Icons.assignment_late_outlined,
        title: isAccredited
            ? 'Acreditación y cobertura'
            : 'Completa tu acreditación de oficio',
        subtitle: isAccredited
            ? 'Edita categoría, profesiones o cobertura.'
            : 'Elige rubro, hasta 5 oficios y zonas.',
        actionLabel: isAccredited ? 'Editar →' : 'Completar →',
        accentColor:
            isAccredited ? InProjectColors.navy : const Color(0xFFC77700),
        highlight: !isAccredited,
        onTap: () => _openAccreditation(data),
      ),
      _HomeGridAction(
        icon: Icons.photo_library_outlined,
        title: 'Tarifas y portafolio de obras',
        subtitle:
            '${rates.length} tarifa(s) • ${portfolio.length} foto(s) registradas',
        actionLabel: 'Gestionar →',
        accentColor: const Color(0xFFC77700),
        onTap: () => _openRates(data),
      ),
      _HomeGridAction(
        icon: Icons.visibility_outlined,
        title: 'Cómo me ven los clientes',
        subtitle: 'Previsualiza tu ficha, insignias y precios.',
        actionLabel: 'Ver ficha →',
        accentColor: InProjectColors.navy,
        onTap: () => _openPublicProfile(data),
      ),
      _HomeGridAction(
        icon: Icons.work_outline,
        title: 'Trabajos',
        subtitle: 'Explora solicitudes activas y postula.',
        actionLabel: 'Explorar →',
        accentColor: const Color(0xFFC77700),
        onTap: () => widget.onNavigateTab(1),
      ),
    ];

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
          const SizedBox(height: 10),

          // Encabezado + flechas del carrusel al estilo del módulo Cliente
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Tu centro de trabajo',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: InProjectColors.navy,
                  ),
                ),
              ),
              Row(
                children: <Widget>[
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: _carouselIndex == 0
                        ? null
                        : () => _carouselController.previousPage(
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOut,
                            ),
                    icon: const Icon(Icons.chevron_left),
                    tooltip: 'Anterior',
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: _carouselIndex == 2
                        ? null
                        : () => _carouselController.nextPage(
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOut,
                            ),
                    icon: const Icon(Icons.chevron_right),
                    tooltip: 'Siguiente',
                  ),
                ],
              ),
            ],
          ),
          SizedBox(
            height: 214,
            child: PageView(
              controller: _carouselController,
              onPageChanged: (index) => setState(() => _carouselIndex = index),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _HeroSummarySlide(
                    professionHeadline: professionHeadline,
                    coverageText: coverageText,
                    hasDni: hasDni,
                    isAvailable: isAvailable == true,
                    hasClientRole: hasClientRole,
                    avatar: avatar,
                    onSwitchToClient: () => widget.onSwitchRole('cliente'),
                    onOpenPublicProfile: () => _openPublicProfile(data),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _PromoCarouselSlide(
                    eyebrow: 'OPORTUNIDADES EN VIVO',
                    title: 'Postula a proyectos publicados',
                    detail:
                        'Revisa solicitudes reales por rubro, distrito y presupuesto referencial.',
                    actionLabel: 'Ver oportunidades →',
                    icon: Icons.work_outline,
                    circleColor: InProjectColors.orange,
                    onAction: () => widget.onNavigateTab(1),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _PromoCarouselSlide(
                    eyebrow: 'DESTACA TU PERFIL',
                    title: isAccredited
                        ? 'Mantén tus tarifas y obras al día'
                        : 'Completa tu acreditación de oficio',
                    detail:
                        'Los clientes eligen más rápido perfiles verificados y con precios claros.',
                    actionLabel: isAccredited
                        ? 'Ir a tarifas y obras →'
                        : 'Acreditarme ahora →',
                    icon: isAccredited
                        ? Icons.auto_awesome_outlined
                        : Icons.verified_outlined,
                    circleColor: const Color(0xFFFFE8B2),
                    onAction: () => isAccredited
                        ? _openRates(data)
                        : _openAccreditation(data),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              for (var i = 0; i < 3; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _carouselIndex ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == _carouselIndex
                        ? InProjectColors.navy
                        : const Color(0xFFB8C5D6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Barra compacta de disponibilidad en tiempo real
          ProviderBox(
            child: SwitchListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 2,
              ),
              title: Text(
                isAvailable == true
                    ? 'Estado: EN LÍNEA (Disponible)'
                    : 'Estado: NO DISPONIBLE',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: isAvailable == true
                      ? InProjectColors.success
                      : InProjectColors.muted,
                ),
              ),
              subtitle: const Text(
                'Actívalo para mostrarte visible ante nuevas solicitudes.',
                style: TextStyle(fontSize: 12, color: InProjectColors.muted),
              ),
              activeThumbColor: InProjectColors.success,
              value: isAvailable == true,
              onChanged: _updatingAvailability ? null : _toggleAvailability,
            ),
          ),
          const SizedBox(height: 14),

          // Grilla en 2 columnas estilo Rubros técnicos de Cliente
          const Text(
            'Gestión y accesos rápidos',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: InProjectColors.navy,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Navega directo a cada apartado de tu cuenta.',
            style: TextStyle(fontSize: 13, color: InProjectColors.muted),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 600 ? 4 : 2;
              final rows = <Widget>[];
              for (var i = 0; i < quickActions.length; i += columns) {
                final slice = quickActions.skip(i).take(columns).toList();
                rows.add(
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        for (var j = 0; j < columns; j++) ...<Widget>[
                          if (j > 0) const SizedBox(width: 12),
                          Expanded(
                            child: j < slice.length
                                ? _ActionGridCard(action: slice[j])
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
                if (i + columns < quickActions.length) {
                  rows.add(const SizedBox(height: 12));
                }
              }
              return Column(children: rows);
            },
          ),
          const SizedBox(height: 20),

          // Resumen técnico compacto
          ProviderBox(
            padding: const EdgeInsets.all(18),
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
                      onPressed: () => _openAccreditation(data),
                      icon: const Icon(Icons.assignment_late_outlined),
                      label: const Text('Resolver pendiente'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Accesos secundarios en fila equilibrada
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: InProjectColors.navy,
                    side: const BorderSide(color: InProjectColors.border),
                    minimumSize: const Size(48, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => widget.onNavigateTab(2),
                  icon: const Icon(Icons.account_balance_wallet_outlined),
                  label: const Text('Billetera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: InProjectColors.navy,
                    minimumSize: const Size(48, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => widget.onNavigateTab(3),
                  icon: const Icon(Icons.help_outline),
                  label: const Text('¿Necesitas ayuda?'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HomeGridAction {
  const _HomeGridAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.accentColor,
    required this.onTap,
    this.highlight = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final Color accentColor;
  final VoidCallback onTap;
  final bool highlight;
}

class _ActionGridCard extends StatelessWidget {
  const _ActionGridCard({required this.action});

  final _HomeGridAction action;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: action.highlight ? const Color(0xFFFFF8E6) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: action.highlight
              ? InProjectColors.orange
              : InProjectColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: action.onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: action.accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(action.icon, color: action.accentColor, size: 22),
              ),
              const SizedBox(height: 12),
              Text(
                action.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  height: 1.25,
                  color: InProjectColors.navy,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                action.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.3,
                  color: InProjectColors.muted,
                ),
              ),
              const Spacer(),
              const SizedBox(height: 10),
              Text(
                action.actionLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: action.highlight
                      ? const Color(0xFF9A5B00)
                      : InProjectColors.navy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroSummarySlide extends StatelessWidget {
  const _HeroSummarySlide({
    required this.professionHeadline,
    required this.coverageText,
    required this.hasDni,
    required this.isAvailable,
    required this.hasClientRole,
    required this.avatar,
    required this.onSwitchToClient,
    required this.onOpenPublicProfile,
  });

  final String professionHeadline;
  final String coverageText;
  final bool hasDni;
  final bool isAvailable;
  final bool hasClientRole;
  final ImageProvider? avatar;
  final VoidCallback onSwitchToClient;
  final VoidCallback onOpenPublicProfile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: InProjectColors.navy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'TU PERFIL ACTIVO',
                      style: TextStyle(
                        color: InProjectColors.orange,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      professionHeadline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      coverageText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFDCE6F5),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white,
                backgroundImage: avatar,
                child: avatar == null
                    ? const Icon(
                        Icons.engineering_outlined,
                        color: InProjectColors.navy,
                        size: 26,
                      )
                    : null,
              ),
            ],
          ),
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
                label: isAvailable ? 'En línea' : 'No disponible',
                color: isAvailable
                    ? const Color(0xFF22C55E)
                    : const Color(0xFF94A3B8),
              ),
            ],
          ),
          SizedBox(
            width: double.infinity,
            child: hasClientRole
                ? FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: InProjectColors.orange,
                      foregroundColor: InProjectColors.navy,
                      minimumSize: const Size(0, 38),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: onSwitchToClient,
                    icon: const Icon(Icons.swap_horiz, size: 18),
                    label: const Text(
                      'Ir a Modo Cliente',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  )
                : OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0x66FFFFFF)),
                      minimumSize: const Size(0, 38),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: onOpenPublicProfile,
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('Ver ficha pública'),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PromoCarouselSlide extends StatelessWidget {
  const _PromoCarouselSlide({
    required this.eyebrow,
    required this.title,
    required this.detail,
    required this.actionLabel,
    required this.icon,
    required this.circleColor,
    required this.onAction,
  });

  final String eyebrow;
  final String title;
  final String detail;
  final String actionLabel;
  final IconData icon;
  final Color circleColor;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: InProjectColors.navy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  eyebrow,
                  style: const TextStyle(
                    color: InProjectColors.orange,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  detail,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFDCE6F5),
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      foregroundColor: InProjectColors.orange,
                      padding: EdgeInsets.zero,
                    ),
                    child: Text(actionLabel),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          CircleAvatar(
            radius: 32,
            backgroundColor: circleColor,
            child: Icon(icon, color: InProjectColors.navy, size: 30),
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
