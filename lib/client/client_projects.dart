import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'project_draft_store.dart';

class ClientProjects {
  ClientProjects(this.accountId);

  final String accountId;
  final _auth = FirebaseAuth.instance;
  final _projects = FirebaseFirestore.instance.collection('projects');

  late final published = _projects
      .where('clientId', isEqualTo: accountId)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.toList()
          ..sort((a, b) {
            final first = a.data()['createdAt'] as Timestamp?;
            final second = b.data()['createdAt'] as Timestamp?;
            return (second?.millisecondsSinceEpoch ?? 0).compareTo(
              first?.millisecondsSinceEpoch ?? 0,
            );
          }),
      );

  String projectId(ProjectDraft draft) => '${accountId}_${draft.id}';

  Future<void> submitForReview(ProjectDraft draft) async {
    if (_auth.currentUser?.uid != accountId) {
      throw StateError('Vuelve a iniciar sesión para enviar el proyecto.');
    }
    final request = draft.requestDetails;
    if (request == null || !request.hasLocation) {
      throw StateError('Completa la ubicación y los datos de la solicitud.');
    }
    final amount = draft.budget;
    if (amount != null && (amount > 10000000000 || amount < 0.01)) {
      throw StateError('Revisa el presupuesto del borrador.');
    }
    final project = _projects.doc(projectId(draft));
    await project.firestore.runTransaction((transaction) async {
      final existing = await transaction.get(project);
      if (existing.exists) {
        if (existing.data()?['clientId'] != accountId) {
          throw StateError('El identificador del proyecto ya está en uso.');
        }
        return;
      }
      transaction.set(project, {
        'clientId': accountId,
        'title': draft.title,
        'category': draft.category,
        'description': draft.description,
        'publicLocation': draft.location,
        'budgetCents': amount == null ? null : (amount * 100).round(),
        ...request.toJson(),
        'validityHours': ProjectRequestDetails.validityHours,
        'status': 'pending_review',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
