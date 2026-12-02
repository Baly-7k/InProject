import 'package:material_ui/material_ui.dart';

import '../design/brand.dart';
import 'provider_catalog.dart';

/// Vista de estado pendiente para la pestaña Trabajos en el primer avance,
/// alineada al diseño de `DashboardSection` en `lib/panel/dashboard_views.dart`.
class ProviderJobsPendingTab extends StatelessWidget {
  const ProviderJobsPendingTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const _PendingSectionView(
      icon: Icons.work_outline,
      title: 'Trabajos disponibles',
      description:
          'Aquí aparecerán las solicitudes publicadas por los clientes para que puedas revisar detalles y enviar tu postulación. Este recorrido se habilitará en la siguiente entrega.',
    );
  }
}

/// Vista de estado pendiente para la pestaña Billetera en el primer avance.
class ProviderWalletPendingTab extends StatelessWidget {
  const ProviderWalletPendingTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const _PendingSectionView(
      icon: Icons.account_balance_wallet_outlined,
      title: 'Billetera del Proveedor',
      description:
          'La billetera aún no está habilitada. Por ahora no se realizan cobros, retiros ni pagos desde la aplicación.',
    );
  }
}

/// Pestaña Ayuda básica del Proveedor con el mismo formato del panel de Cliente.
class ProviderHelpTab extends StatelessWidget {
  const ProviderHelpTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: InProjectColors.background,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: const <Widget>[
          Text(
            '¿Cómo podemos ayudarte?',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: InProjectColors.navy,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Encuentra respuestas sobre la navegación del módulo de Proveedor.',
            style: TextStyle(color: InProjectColors.muted),
          ),
          SizedBox(height: 20),
          ProviderBox(
            child: ExpansionTile(
              title: Text('¿Cómo configuro mi oficio y cobertura?'),
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'En la pestaña Inicio, toca la tarjeta de acreditación para elegir tu categoría, hasta 5 profesiones y los departamentos donde atiendes.',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12),
          ProviderBox(
            child: ExpansionTile(
              title: Text('¿Para qué sirve el switch En línea?'),
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Indica si estás disponible para recibir oportunidades de trabajo y visitas técnicas.',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12),
          ProviderBox(
            child: ExpansionTile(
              title: Text('¿Cómo vuelvo al Modo Cliente?'),
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Usa el botón "Ir a Modo Cliente" en Inicio o el menú de los 3 puntos arriba a la derecha.',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingSectionView extends StatelessWidget {
  const _PendingSectionView({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: InProjectColors.background,
      child: ListView(
        padding: const EdgeInsets.all(28),
        children: <Widget>[
          const SizedBox(height: 40),
          Icon(icon, size: 64, color: const Color(0xFFC77700)),
          const SizedBox(height: 24),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: InProjectColors.navy,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(color: InProjectColors.muted, height: 1.6),
          ),
        ],
      ),
    );
  }
}
