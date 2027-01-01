import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';

/// Clubs de lecture : groupes et listes partagées.
class ClubService {
  final FirebaseFirestore _db;
  ClubService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _clubs =>
      _db.collection('clubs');

  Stream<List<ReadingClub>> watchClubs() => _clubs.snapshots().map((snapshot) {
        final clubs = snapshot.docs
            .map((d) => ReadingClub.fromMap(d.id, d.data()))
            .toList();
        clubs.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
        return clubs;
      });

  Future<void> create(String name, String description, Member owner) =>
      _clubs.add({
        'name': name,
        'description': description,
        'ownerId': owner.id,
        'ownerName': owner.name,
        'memberIds': [owner.id],
        'bookIds': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> join(String clubId, String uid) => _clubs.doc(clubId).update({
        'memberIds': FieldValue.arrayUnion([uid]),
      });

  Future<void> leave(String clubId, String uid) => _clubs.doc(clubId).update({
        'memberIds': FieldValue.arrayRemove([uid]),
      });

  Future<void> addBook(String clubId, String bookId) =>
      _clubs.doc(clubId).update({
        'bookIds': FieldValue.arrayUnion([bookId]),
      });

  Future<void> removeBook(String clubId, String bookId) =>
      _clubs.doc(clubId).update({
        'bookIds': FieldValue.arrayRemove([bookId]),
      });

  Future<void> delete(String clubId) => _clubs.doc(clubId).delete();
}
