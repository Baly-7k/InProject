import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Todas las operaciones que cambian dinero pasan por Cloud Functions.
/// La app solo consulta Firestore y solicita operaciones al backend.
class WalletService {
  WalletService({FirebaseFunctions? functions})
      : _functions = functions ?? FirebaseFunctions.instance;
  final FirebaseFunctions _functions;

  Future<Map<String, dynamic>> createTopup({required int amountCents, required String concept}) async {
    _requireAuth();
    final result = await _functions.httpsCallable('createWalletTopup').call({
      'amountCents': amountCents,
      'concept': concept,
    });
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<void> requestWithdrawal({required int amountCents, required String bank,
      required String accountNumber, required String accountHolder}) async {
    _requireAuth();
    await _functions.httpsCallable('requestWalletWithdrawal').call({
      'amountCents': amountCents, 'bank': bank,
      'accountNumber': accountNumber, 'accountHolder': accountHolder,
    });
  }

  Future<Map<String, dynamic>> calculateAndChargeFee({required int jobAmountCents,
      required String projectId}) async {
    _requireAuth();
    final result = await _functions.httpsCallable('chargeProjectFee').call({
      'jobAmountCents': jobAmountCents, 'projectId': projectId,
    });
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<void> releaseGuarantee({required String projectId}) async {
    _requireAuth();
    await _functions.httpsCallable('releaseProjectGuarantee').call({'projectId': projectId});
  }

  /// No acredita recompensas por un temporizador local. El token debe venir
  /// firmado/validado por el proveedor de anuncios (SSV) desde el backend.
  Future<void> claimVerifiedAdReward({required String impressionToken}) async {
    _requireAuth();
    await _functions.httpsCallable('claimVerifiedAdReward').call({'impressionToken': impressionToken});
  }

  void _requireAuth() {
    if (FirebaseAuth.instance.currentUser == null) {
      throw StateError('Debes iniciar sesión para usar la billetera.');
    }
  }
}
