import 'package:material_ui/material_ui.dart';

import 'provider_catalog.dart';

/// Vista de estado pendiente para la pestaña Trabajos en el primer avance.
class ProviderJobsPendingTab extends StatelessWidget {
  const ProviderJobsPendingTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const _PendingSectionView(
      icon: Icons.work_outline,
      title: 'Trabajos disponibles',
      description:
          'Aquí aparecerán las solicitudes publicadas por los clientes para que puedas revisar detalles y enviar tu postulación.',
      note: 'Se habilitará en la siguiente entrega al integrar las publicaciones del módulo Cliente.',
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
          'Aquí consultarás tus fondos en custodia, comisiones y saldo disponible para retiro.',
      note: 'Los pagos y retiros aún no están habilitados en este primer avance.',
    );
  }
}

/// Pestaña Ayuda básica del Proveedor.
class ProviderHelpTab extends StatelessWidget {
  const ProviderHelpTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: providerBackground,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: const <Widget>[
          Text(
            'Ayuda para el Proveedor',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: providerNavy,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Información básica de este primer avance del módulo.',
            style: TextStyle(color: providerMutedText),
          ),
          SizedBox(height: 16),
          ProviderBox(
            child: ExpansionTile(
              title: Text('¿Cómo configuro mi oficio y cobertura?'),
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Text(
                    'En la pestaña Inicio, toca la tarjeta de acreditación para elegir tu categoría, hasta 5 profesiones y los departamentos donde atiendes.',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 10),
          ProviderBox(
            child: ExpansionTile(
              title: Text('¿Para qué sirve el switch En línea?'),
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Text(
                    'Indica si estás disponible para recibir oportunidades de trabajo y visitas técnicas.',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 10),
          ProviderBox(
            child: ExpansionTile(
              title: Text('¿Cómo vuelvo al Modo Cliente?'),
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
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
    required this.note,
  });

  final IconData icon;
  final String title;
  final String description;
  final String note;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: providerBackground,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ProviderBox(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: providerOrange.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 36, color: providerNavy),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: providerNavy,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: providerNavy, height: 1.5),
                ),
                const SizedBox(height: 12),
                Text(
                  note,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: providerMutedText,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
