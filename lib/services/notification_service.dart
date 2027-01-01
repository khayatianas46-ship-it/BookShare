import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../utils/formatters.dart';

/// Notifications dans l'application, en temps réel grâce à Firestore.
class NotificationService {
  final FirebaseFirestore _db;
  NotificationService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _of(String uid) =>
      _db.collection('users').doc(uid).collection('notifications');

  Map<String, dynamic> _data(String title, String body, String type) => {
        'title': title,
        'body': body,
        'type': type,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      };

  Stream<List<AppNotification>> watch(String uid) =>
      _of(uid).orderBy('createdAt', descending: true).limit(50).snapshots().map(
            (snapshot) => snapshot.docs
                .map((d) => AppNotification.fromMap(d.id, d.data()))
                .toList(),
          );

  /// N'interrompt jamais l'action principale : un prêt validé reste validé
  /// même si la notification échoue.
  Future<void> notify(
    String uid, {
    required String title,
    required String body,
    required String type,
  }) async {
    try {
      await _of(uid).add(_data(title, body, type));
    } on FirebaseException {
      // Le membre verra quand même le changement dans ses emprunts.
    }
  }

  Future<void> notifyMany(
    Iterable<String> uids, {
    required String title,
    required String body,
    required String type,
  }) async {
    final targets = uids.toList();
    for (var start = 0; start < targets.length; start += 400) {
      final batch = _db.batch();
      for (final uid in targets.skip(start).take(400)) {
        batch.set(_of(uid).doc(), _data(title, body, type));
      }
      await batch.commit();
    }
  }

  /// Rappel de retour, créé une seule fois par prêt et par échéance.
  Future<void> remindLoan(Loan loan, {required bool late}) async {
    final due = loan.dueAt!;
    final key = '${late ? 'retard' : 'rappel'}_${loan.id}_'
        '${due.year}${due.month}${due.day}';
    final ref = _of(loan.userId).doc(key);
    if ((await ref.get()).exists) return;
    await ref.set(
      _data(
        late ? 'Livre en retard' : 'Retour bientôt',
        late
            ? '« ${loan.bookTitle} » devait être rendu le ${formatDate(due)}.'
            : 'Pense à rendre « ${loan.bookTitle} » avant le '
                '${formatDate(due)}.',
        'rappel',
      ),
    );
  }

  Future<void> markAllRead(String uid, List<AppNotification> items) async {
    final unread = items.where((n) => !n.read).toList();
    if (unread.isEmpty) return;
    final batch = _db.batch();
    for (final item in unread) {
      batch.update(_of(uid).doc(item.id), {'read': true});
    }
    await batch.commit();
  }

  Future<void> delete(String uid, String id) => _of(uid).doc(id).delete();
}
