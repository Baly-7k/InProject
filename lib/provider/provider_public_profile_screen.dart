import 'package:material_ui/material_ui.dart';

import '../design/brand.dart';
import '../design/components.dart';
import 'provider_catalog.dart';
import 'provider_rates_screen.dart';
import 'provider_storage_service.dart';

/// Vista previa de la ficha pública del proveedor (`provider_profiles/{uid}`)
/// tal como la visualiza el cliente al evaluar postulaciones (Pág. 4 del PDF).
class ProviderPublicProfileScreen extends StatelessWidget {
  const ProviderPublicProfileScreen({super.key, required this.userData});

  final Map<String, dynamic> userData;

  @override
  Widget build(BuildContext context) {
    final parsed = ProviderUserData.fromUserData(userData);
    final fullName = <String>[
      userData['nombre']?.toString() ?? 'Proveedor',
      userData['apellidoPaterno']?.toString() ?? '',
    ].where((s) => s.trim().isNotEmpty).join(' ');

    final docs = userData['documentos'] as Map<String, dynamic>? ??
        <String, dynamic>{};
    final hasDni = (docs['dni_anverso']?.toString().isNotEmpty ?? false) &&
        (docs['dni_reverso']?.toString().isNotEmpty ?? false);

    final walletCents =
        (userData['walletBalanceCents'] as num?)?.toInt() ?? 0;
    final guaranteeCents =
        (userData['walletGuaranteeCents'] as num?)?.toInt() ?? 0;
    final hasLiquidity = walletCents > 0 || guaranteeCents > 0;

    final avatar = resolveProviderImageProvider(userData['imagen']?.toString());
    final coverageText = parsed.coverageAllPeru
        ? 'Todo el Perú (24 departamentos)'
        : (parsed.departments.isEmpty
            ? 'Cobertura por configurar'
            : '${parsed.departments.join(', ')}${parsed.districts.isNotEmpty ? ' • ${parsed.districts}' : ''}');

    return Scaffold(
      backgroundColor: InProjectColors.background,
      appBar: AppBar(
        title: const Text('Cómo me ven los clientes'),
        backgroundColor: InProjectColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          const ProviderBox(
            radius: 12,
            color: Color(0xFFEEF4FB),
            borderColor: InProjectColors.border,
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.visibility_outlined,
                  color: InProjectColors.navy,
                  size: 20,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Vista previa pública (provider_profiles): tus documentos DNI y teléfono privado no se muestran al cliente.',
                    style: TextStyle(
                      fontSize: 12,
                      color: InProjectColors.navy,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Tarjeta principal pública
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
                      radius: 28,
                      backgroundColor: Colors.white,
                      backgroundImage: avatar,
                      child: avatar == null
                          ? const Icon(
                              Icons.engineering,
                              size: 30,
                              color: InProjectColors.navy,
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            fullName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            parsed.category ?? 'Categoría por configurar',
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
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _HeroBadge(
                      icon: hasDni
                          ? Icons.verified_user_outlined
                          : Icons.pending_outlined,
                      label:
                          hasDni ? 'Identidad Verificada' : 'DNI en verificación',
                      color: hasDni
                          ? const Color(0xFF0E7C56)
                          : const Color(0xFFC77700),
                    ),
                    _HeroBadge(
                      icon: Icons.shield_outlined,
                      label: hasLiquidity
                          ? 'Garantía de liquidez'
                          : 'Sin garantía activa',
                      color: hasLiquidity
                          ? const Color(0xFF1D4ED8)
                          : const Color(0xFF475569),
                    ),
                    _HeroBadge(
                      icon: Icons.circle,
                      label: parsed.available ? 'En línea' : 'No disponible',
                      color: parsed.available
                          ? const Color(0xFF0E7C56)
                          : const Color(0xFF64748B),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Especialidades y cobertura
          ProviderBox(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Especialidades y cobertura',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: InProjectColors.navy,
                  ),
                ),
                const SizedBox(height: 10),
                if (parsed.professions.isEmpty)
                  const Text(
                    'Aún no has seleccionado profesiones en Acreditación.',
                    style: TextStyle(color: InProjectColors.muted, fontSize: 13),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: parsed.professions
                        .map(
                          (prof) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEEF3FA),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              prof,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: InProjectColors.navy,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: InProjectColors.navy,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        coverageText,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: InProjectColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Calificación y reseñas (Pág. 4 del PDF)
          ProviderBox(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Reseñas y reputación',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: InProjectColors.navy,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF4E0),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: Color(0xFFD97706),
                          ),
                          SizedBox(width: 4),
                          Text(
                            '4.8 • Demo',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: InProjectColors.navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Todas las calificaciones provienen de proyectos verificados dentro de InProject.',
                  style: TextStyle(fontSize: 12.5, color: InProjectColors.muted),
                ),
                const SizedBox(height: 12),
                const ProviderBox(
                  radius: 12,
                  color: InProjectColors.background,
                  padding: EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: Color(0xFFD97706),
                          ),
                          Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: Color(0xFFD97706),
                          ),
                          Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: Color(0xFFD97706),
                          ),
                          Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: Color(0xFFD97706),
                          ),
                          Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: Color(0xFFD97706),
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Ejemplo de reseña verificada',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: InProjectColors.muted,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Puntual en la visita técnica, explicó el presupuesto por unidad y dejó el acabado limpio.',
                        style: TextStyle(
                          fontSize: 13,
                          color: InProjectColors.navy,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Tarifas visibles para el cliente
          ProviderBox(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Tarifas referenciales (${parsed.rates.length})',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: InProjectColors.navy,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ProviderPortfolioRatesScreen(userData: userData),
                        ),
                      ),
                      child: const Text('Editar'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (parsed.rates.isEmpty)
                  const Text(
                    'Sin tarifas publicadas todavía.',
                    style: TextStyle(color: InProjectColors.muted, fontSize: 13),
                  )
                else
                  for (final rate in parsed.rates)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              '${rate.concept} (${rate.unit})',
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: InProjectColors.navy,
                              ),
                            ),
                          ),
                          Text(
                            'S/ ${rate.price.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: InProjectColors.navy,
                            ),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Portafolio visible
          ProviderBox(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Portafolio de obras (${parsed.portfolio.length})',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: InProjectColors.navy,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ProviderPortfolioRatesScreen(userData: userData),
                        ),
                      ),
                      child: const Text('Gestionar'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (parsed.portfolio.isEmpty)
                  const Text(
                    'Sube fotos en Tarifas y Portafolio para que el cliente vea tu trabajo aquí.',
                    style: TextStyle(color: InProjectColors.muted, fontSize: 13),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: parsed.portfolio.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.9,
                    ),
                    itemBuilder: (_, index) {
                      final item = parsed.portfolio[index];
                      return ProviderBox(
                        radius: 12,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              child: buildProviderImageWidget(
                                item.imageUrl,
                                fit: BoxFit.cover,
                                width: double.infinity,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: InProjectColors.navy,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const InProjectStatus(
            label: 'Ficha pública lista para evaluación del cliente',
            color: InProjectColors.success,
          ),
        ],
      ),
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
        color: color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
