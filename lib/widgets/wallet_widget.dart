import 'package:material_ui/material_ui.dart';
import '../screens/wallet_screen.dart';

/// Widget reutilizable de billetera para cualquier dashboard.
/// Usa el UID autenticado por FirebaseAuth, por lo que cada cuenta consulta
/// exclusivamente su propio saldo e historial.
class WalletWidget extends StatelessWidget {
  final String? uid;

  const WalletWidget({super.key, this.uid});

  @override
  Widget build(BuildContext context) => WalletScreen(uid: uid);
}
