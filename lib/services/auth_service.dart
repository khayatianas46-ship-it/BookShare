import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../models/member.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection('users').doc(uid);

  Stream<User?> authChanges() => _auth.authStateChanges();

  Stream<Member?> watchMember(String uid) => _user(uid).snapshots().map((doc) {
        final data = doc.data();
        return data == null ? null : Member.fromMap(doc.id, data);
      });

  Future<void> signIn(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    await _ensureProfile(credential.user!);
  }

  Future<void> register(String name, String email, String password) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user!;
    await user.updateDisplayName(name);
    await _ensureProfile(user, name: name);
  }

  Future<void> signInWithGoogle() async {
    final provider = GoogleAuthProvider();
    final credential = kIsWeb
        ? await _auth.signInWithPopup(provider)
        : await _auth.signInWithProvider(provider);
    await _ensureProfile(credential.user!);
  }

  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  Future<void> signOut() => _auth.signOut();

  /// Crée la fiche du membre à la première connexion.
  Future<void> _ensureProfile(User user, {String? name}) async {
    final snapshot = await _user(user.uid).get();
    if (snapshot.exists) return;
    final displayName =
        name ?? user.displayName ?? user.email?.split('@').first ?? 'Membre';
    await _user(user.uid).set({
      'uid': user.uid,
      'name': displayName,
      'email': user.email ?? '',
      'role': 'membre',
      'status': 'visiteur',
      'favoriteGenres': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Annuaire public : le nom seulement, pour la messagerie.
  Future<void> syncDirectory(Member member) => _db
      .collection('directory')
      .doc(member.id)
      .set({'name': member.name});

  Future<void> updateProfile(
    String uid, {
    required String name,
    required String phone,
    required List<String> favoriteGenres,
  }) async {
    await _user(uid).update({
      'name': name,
      'phone': phone,
      'favoriteGenres': favoriteGenres,
    });
    await _db.collection('directory').doc(uid).set({'name': name});
  }

  Future<void> applyForMembership(
    String uid, {
    required String phone,
    required String address,
    required List<String> favoriteGenres,
    required String proofUrl,
  }) =>
      _user(uid).update({
        'phone': phone,
        'address': address,
        'favoriteGenres': favoriteGenres,
        'proofUrl': proofUrl,
        'status': 'en_attente',
      });

  // ---------- Gestion des membres (bibliothécaire) ----------

  Stream<List<Member>> watchMembers() =>
      _db.collection('users').snapshots().map((snapshot) {
        final members = snapshot.docs
            .map((doc) => Member.fromMap(doc.id, doc.data()))
            .toList();
        members.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
        return members;
      });

  Future<void> setStatus(String uid, String status) =>
      _user(uid).update({'status': status});

  Future<void> setRole(String uid, String role) =>
      _user(uid).update({'role': role});
}
