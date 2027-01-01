import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';

class ModerationService {
  final FirebaseFirestore _db;
  ModerationService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _reports =>
      _db.collection('reports');

  Stream<List<ModerationReport>> watchReports() =>
      _reports.orderBy('createdAt', descending: true).snapshots().map(
            (snapshot) => snapshot.docs
                .map((d) => ModerationReport.fromMap(d.id, d.data()))
                .toList(),
          );

  Future<void> report({
    required String type,
    required String targetPath,
    required String subject,
    required String details,
    required Member reporter,
  }) =>
      _reports.add({
        'type': type,
        'targetPath': targetPath,
        'subject': subject,
        'details': details,
        'reporterId': reporter.id,
        'reporterName': reporter.name,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> close(ModerationReport report, {bool deleteTarget = false}) {
    final batch = _db.batch();
    if (deleteTarget && report.canDeleteTarget) {
      batch.delete(_db.doc(report.targetPath));
    }
    batch.delete(_reports.doc(report.id));
    return batch.commit();
  }
}
