import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../services/wallet_service.dart';

/// Widget/pantalla reutilizable: WalletScreen(uid: FirebaseAuth.instance.currentUser!.uid)
class WalletScreen extends StatefulWidget {
  final String? uid;
  const WalletScreen({super.key, this.uid});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final _service = WalletService();
  final _amount = TextEditingController();
  final _bank = TextEditingController();
  final _account = TextEditingController();
  final _holder = TextEditingController();
  final _adToken = TextEditingController();
  bool _busy = false;
  // ignore: unused_field
  Map<String, dynamic>? _pendingQr;
  String? get _uid => widget.uid ?? FirebaseAuth.instance.currentUser?.uid;
  static const navy = Color(0xFF16345B);

  @override
  void dispose() { _amount.dispose(); _bank.dispose(); _account.dispose(); _holder.dispose(); _adToken.dispose(); super.dispose(); }

  int? _parseCents() {
    final value = double.tryParse(_amount.text.trim().replaceAll(',', '.'));
    if (value == null || value <= 0 || value > 10000) return null;
    return (value * 100).round();
  }
  String _money(dynamic cents) => 'S/ ${( ((cents is num ? cents : 0).toDouble()) / 100).toStringAsFixed(2)}';

  Future<void> _topup() async {
    final cents = _parseCents();
    if (cents == null) { _toast('Ingresa un monto válido (máximo S/ 10,000).'); return; }
    setState(() => _busy = true);
    try {
      final result = await _service.createTopup(amountCents: cents, concept: 'Recarga de billetera');
      setState(() => _pendingQr = result);
      if (mounted) _showQrDialog(result);
    } catch (e) { _toast('No se pudo generar el QR: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  void _showQrDialog(Map<String, dynamic> result) {
    final raw = (result['qrBase64'] ?? '').toString().replaceFirst(RegExp(r'^data:image/[^;]+;base64,'), '');
    Uint8List? bytes;
    try { if (raw.isNotEmpty) bytes = base64Decode(raw); } catch (_) {}
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Paga escaneando el QR'),
      content: SizedBox(width: 300, child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (bytes != null) Image.memory(bytes, width: 220, height: 220, fit: BoxFit.contain)
        else const Icon(Icons.qr_code_2, size: 150),
        const SizedBox(height: 12),
        Text('Monto: ${_money(result['amountCents'])}', style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('Yape, Plin o una app bancaria compatible. El saldo se acreditará únicamente al confirmarse el pago por el webhook.', textAlign: TextAlign.center),
        if (result['expiresAt'] != null) Text('Vence: ${result['expiresAt']}'),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar'))],
    ));
  }

  Future<void> _releaseGuarantee(String projectId) async {
    setState(() => _busy = true);
    try {
      await _service.releaseGuarantee(projectId: projectId);
      _toast('Saldo en garantía liberado.');
    } catch (e) {
      _toast('No se pudo liberar la garantía: $e');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  void _showAdRewardClaim() {
    _adToken.clear();
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Validar recompensa publicitaria'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('La recompensa de S/ 5 se acredita únicamente con un token firmado por el proveedor de anuncios y validado por Cloud Functions. El límite es de 5 videos por día.'),
        const SizedBox(height: 12),
        TextField(controller: _adToken, decoration: const InputDecoration(labelText: 'Token de impresión verificada')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        ElevatedButton(onPressed: _busy ? null : () async {
          final token = _adToken.text.trim();
          if (token.isEmpty) return;
          setState(() => _busy = true);
          try {
            await _service.claimVerifiedAdReward(impressionToken: token);
            if (ctx.mounted) Navigator.pop(ctx);
            _toast('Recompensa validada por el servidor.');
          } catch (e) { _toast('No se pudo validar la recompensa: $e'); }
          finally { if (mounted) setState(() => _busy = false); }
        }, child: const Text('Validar token')),
      ],
    ));
  }

  Future<void> _withdraw() async {
    final cents = _parseCents();
    if (cents == null || _bank.text.trim().isEmpty || _account.text.trim().isEmpty || _holder.text.trim().isEmpty) {
      _toast('Completa monto, banco, cuenta y titular.'); return;
    }
    setState(() => _busy = true);
    try {
      await _service.requestWithdrawal(amountCents: cents, bank: _bank.text.trim(), accountNumber: _account.text.trim(), accountHolder: _holder.text.trim());
      if (mounted) Navigator.pop(context);
      _toast('Solicitud de retiro registrada. Queda pendiente de revisión.');
    } catch (e) { _toast('No se pudo solicitar el retiro: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  void _showWithdraw() {
    _amount.clear(); _bank.clear(); _account.clear(); _holder.clear();
    showModalBottomSheet(context: context, isScrollControlled: true, builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Solicitar retiro', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        _field(_amount, 'Monto en soles', keyboard: TextInputType.number),
        _field(_bank, 'Banco destino (BCP, Interbank, BBVA...)'),
        _field(_account, 'Número de cuenta / CCI'),
        _field(_holder, 'Titular de la cuenta'),
        SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _busy ? null : _withdraw, child: const Text('Enviar solicitud'))),
      ]),
    ));
  }

  void _showTopup() {
    _amount.clear();
    showModalBottomSheet(context: context, isScrollControlled: true, builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Recargar billetera', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('QR interoperable: paga desde Yape, Plin o una aplicación bancaria compatible.'),
        const SizedBox(height: 14), _field(_amount, 'Monto en soles', keyboard: TextInputType.number),
        ElevatedButton(onPressed: _busy ? null : _topup, child: const Text('Generar QR de pago')),
      ]),
    ));
  }

  Widget _field(TextEditingController c, String label, {TextInputType keyboard = TextInputType.text}) => Padding(
    padding: const EdgeInsets.only(bottom: 10), child: TextField(controller: c, keyboardType: keyboard, decoration: InputDecoration(labelText: label, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
  );

  void _feeDialog() {
    _amount.clear();
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Simular comisión por trabajo'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: _amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monto del trabajo (S/)')),
        const SizedBox(height: 10),
        const Text('Comisión: 5% del trabajo. IGV: 18% aplicado sobre la comisión. Total descontado: 5.9% del monto.'),
        const SizedBox(height: 8),
        ValueListenableBuilder<TextEditingValue>(valueListenable: _amount, builder: (_, v, _) {
          final amount = double.tryParse(v.text.replaceAll(',', '.')) ?? 0;
          final fee = amount * .05; final igv = fee * .18;
          return Text('Comisión: S/ ${fee.toStringAsFixed(2)}\nIGV: S/ ${igv.toStringAsFixed(2)}\nTotal: S/ ${(fee+igv).toStringAsFixed(2)}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600));
        }),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar'))],
    ));
  }

  void _toast(String text) { if (!mounted) return; ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating)); }

  @override
  Widget build(BuildContext context) {
    final uid = _uid;
    if (uid == null) return const Center(child: Text('Inicia sesión para consultar tu billetera.'));
    final userRef = FirebaseFirestore.instance.collection('users').doc(uid);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: userRef.snapshots(),
      builder: (context, userSnap) {
        if (userSnap.hasError) return Center(child: Text('Error de billetera: ${userSnap.error}'));
        if (!userSnap.hasData) return const Center(child: CircularProgressIndicator());
        final data = userSnap.data!.data() ?? {};
        final available = data['walletBalanceCents'] ?? 0;
        final guarantee = data['walletGuaranteeCents'] ?? 0;
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: userRef.collection('walletTransactions').orderBy('createdAt', descending: true).limit(60).snapshots(),
          builder: (context, txSnap) => ListView(padding: const EdgeInsets.all(16), children: [
            Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(22)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Saldo total', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 6), Text(_money((available is num ? available : 0) + (guarantee is num ? guarantee : 0)), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
              const SizedBox(height: 18), Row(children: [Expanded(child: _balance('Disponible', available)), const SizedBox(width: 10), Expanded(child: _balance('En garantía', guarantee))]),
            ])),
            const SizedBox(height: 14), Row(children: [Expanded(child: ElevatedButton.icon(onPressed: _busy ? null : _showTopup, icon: const Icon(Icons.add), label: const Text('Recargar'))), const SizedBox(width: 10), Expanded(child: OutlinedButton.icon(onPressed: _showWithdraw, icon: const Icon(Icons.south_west), label: const Text('Retirar')))]),
            const SizedBox(height: 10), OutlinedButton.icon(onPressed: _feeDialog, icon: const Icon(Icons.percent), label: const Text('Simular comisión 5% + IGV')),
            const SizedBox(height: 10),
            Card(child: ListTile(leading: const Icon(Icons.ondemand_video, color: navy), title: const Text('Recompensas por videos'), subtitle: const Text('S/ 5 por video · máximo 5 al día'), trailing: const Icon(Icons.chevron_right), onTap: _showAdRewardClaim)),
            const SizedBox(height: 12),
            const Text('Saldo en garantía', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('projects').where('providerId', isEqualTo: uid).where('status', isEqualTo: 'completed').snapshots(),
              builder: (context, projectsSnap) {
                if (projectsSnap.hasError) return Text('No se pudieron cargar trabajos completados: ${projectsSnap.error}');
                if (!projectsSnap.hasData) return const LinearProgressIndicator();
                final eligible = projectsSnap.data!.docs.where((d) => ((d.data()['guaranteeAmountCents'] ?? 0) as num) > 0).toList();
                if (eligible.isEmpty) return const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('No hay garantías pendientes de liberación.'));
                return Column(children: eligible.map((project) {
                  final x = project.data();
                  final cents = x['guaranteeAmountCents'] ?? 0;
                  return Card(child: ListTile(title: Text(x['title']?.toString() ?? 'Trabajo completado'), subtitle: Text('Importe a liberar: ${_money(cents)}'), trailing: TextButton(onPressed: _busy ? null : () => _releaseGuarantee(project.id), child: const Text('Liberar'))));
                }).toList());
              },
            ),
            const SizedBox(height: 20), const Text('Movimientos', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            if (txSnap.hasError) Text('Error al cargar movimientos: ${txSnap.error}')
            else if (!txSnap.hasData) const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()))
            else if (txSnap.data!.docs.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('Aún no tienes movimientos.'))
            else ...txSnap.data!.docs.map((doc) => _transactionTile(doc.id, doc.data())),
            const SizedBox(height: 20),
            const Text('Las recompensas publicitarias solo se acreditan tras una verificación del proveedor de anuncios en el servidor. Un temporizador local no genera saldo real.', style: TextStyle(color: Colors.black54, fontSize: 12)),
          ]),
        );
      },
    );
  }

  Widget _balance(String label, dynamic cents) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)), const SizedBox(height: 4), Text(_money(cents), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))]);

  Widget _transactionTile(String id, Map<String, dynamic> data) {
    final type = (data['type'] ?? data['tipo'] ?? '').toString();
    final amount = data['amountCents'] ?? data['montoCentimos'] ?? 0;
    final description = (data['description'] ?? data['descripcion'] ?? 'Movimiento').toString();
    final incoming = ['topup','recarga','reward','recompensa','release','liberacion'].contains(type);
    final fee = type == 'fee' || type == 'comision';
    final ts = data['createdAt'] ?? data['fecha'];
    final date = ts is Timestamp ? ts.toDate() : null;
    return Card(margin: const EdgeInsets.only(bottom: 8), child: ListTile(
      // ignore: deprecated_member_use
      leading: CircleAvatar(backgroundColor: (incoming ? Colors.green : Colors.orange).withOpacity(.12), child: Icon(incoming ? Icons.arrow_downward : Icons.arrow_upward, color: incoming ? Colors.green : Colors.orange)),
      title: Text(description, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text('${type.toUpperCase()}${date == null ? '' : ' · ${date.day}/${date.month}/${date.year}'}'),
      trailing: Text('${incoming ? '+' : '-'}${_money(amount)}', style: TextStyle(fontWeight: FontWeight.bold, color: incoming ? Colors.green : Colors.red)),
      onTap: fee ? () => _showFeeDetail(data) : null,
    ));
  }

  void _showFeeDetail(Map<String, dynamic> data) {
    final m = Map<String, dynamic>.from(data['metadata'] is Map ? data['metadata'] : {});
    final job = m['jobAmountCents'] ?? 0; final fee = m['commissionCents'] ?? 0; final igv = m['igvCents'] ?? 0;
    showDialog(context: context, builder: (ctx) => AlertDialog(title: const Text('Detalle de comisión'), content: Column(mainAxisSize: MainAxisSize.min, children: [
      _detail('Monto del trabajo', job), _detail('Comisión 5%', fee), _detail('IGV 18% sobre comisión', igv), const Divider(), _detail('Total descontado', (fee is num ? fee : 0) + (igv is num ? igv : 0)),
    ]), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar'))]));
  }
  Widget _detail(String label, dynamic cents) => Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [Expanded(child: Text(label)), Text(_money(cents), style: const TextStyle(fontWeight: FontWeight.w600))]));
}
