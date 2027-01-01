import 'package:devmob_bookshare/app.dart';
import 'package:devmob_bookshare/models/models.dart';
import 'package:devmob_bookshare/services/auth_service.dart';
import 'package:devmob_bookshare/services/book_service.dart';
import 'package:devmob_bookshare/services/event_service.dart';
import 'package:devmob_bookshare/utils/i18n.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeUser extends Fake implements User {
  @override
  final String uid;
  _FakeUser(this.uid);
}

/// Session simulée. Un [member] nul correspond à un visiteur.
class _FakeAuth extends Fake implements AuthService {
  final Member? member;
  _FakeAuth(this.member);

  @override
  Stream<User?> authChanges() =>
      Stream.value(member == null ? null : _FakeUser(member!.id));
  @override
  Stream<Member?> watchMember(String uid) => Stream.value(member);
  @override
  Stream<List<Member>> watchMembers() => Stream.value([member!]);
  @override
  Future<void> syncDirectory(Member member) async {}
}

const _phone = Size(360, 740);
const _landscape = Size(740, 360);
const _tablet = Size(1024, 768);

void main() {
  const member = Member(
    id: 'anas',
    name: 'Anas Khayati',
    status: 'actif',
    favoriteGenres: ['Romans'],
  );
  const admin = Member(id: 'lib', name: 'Mourad Ben Salem', role: 'admin');

  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    await initializeDateFormatting('en_US');
  });
  tearDown(() => setAppLanguage('fr'));

  Future<FakeFirebaseFirestore> start(
    WidgetTester tester,
    Member? user, {
    Size size = _phone,
    String language = 'fr',
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'language': language});
    final preferences = await SharedPreferences.getInstance();
    final db = FakeFirebaseFirestore();
    await BookService(db: db).importSamples();
    // Pas de réseau dans les tests : on garde les couvertures de secours.
    for (final doc in (await db.collection('books').get()).docs) {
      await doc.reference.update({'coverUrl': ''});
    }
    await EventService(db: db).importSamples('lib');
    await tester.pumpWidget(
      BookShareApp(preferences: preferences, auth: _FakeAuth(user), db: db),
    );
    await tester.pumpAndSettle();
    return db;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    // Les listes ne construisent que ce qui est visible : on fait défiler.
    if (finder.evaluate().isEmpty) {
      await tester.dragUntilVisible(
        finder,
        find.byType(ListView).last,
        const Offset(0, -80),
      );
    }
    await tester.ensureVisible(finder.first);
    await tester.pumpAndSettle();
    await tester.tap(finder.first);
    await tester.pumpAndSettle();
  }

  testWidgets('un visiteur voit un catalogue limité', (tester) async {
    await start(tester, null);
    expect(find.text('Bienvenue !'), findsOneWidget);
    expect(find.text('8 livre(s)', skipOffstage: false), findsOneWidget);
    await tap(tester, find.text('Emprunts'));
    expect(find.text('Connexion nécessaire'), findsOneWidget);
  });

  testWidgets('un membre demande un livre', (tester) async {
    final db = await start(tester, member);
    await tester.enterText(find.byType(TextField).first, 'petit prince');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Le Petit Prince'));
    await tap(tester, find.text('Emprunter ce livre'));
    final loans = await db.collection('loans').get();
    expect(loans.docs.single['status'], 'demande');
    expect(loans.docs.single['userId'], 'anas');
  });

  testWidgets('un membre crée un club', (tester) async {
    final db = await start(tester, member);
    await tap(tester, find.text('Profil'));
    await tap(tester, find.text('Clubs de lecture'));
    await tap(tester, find.text('Créer un club'));
    await tester.enterText(find.byType(TextFormField).first, 'Les Polars');
    await tap(tester, find.text('Enregistrer'));
    expect(
        (await db.collection('clubs').get()).docs.single['name'], 'Les Polars');
    await tap(tester, find.text('Les Polars'));
    expect(find.text('La liste est vide.'), findsOneWidget);
  });

  testWidgets('changer la langue traduit les onglets', (tester) async {
    await start(tester, member);
    await tap(tester, find.text('Profil'));
    await tap(tester, find.text('Apparence et langue'));
    await tap(tester, find.text('English'));
    expect(find.text('Appearance and language'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Loans'), findsOneWidget);
    expect(find.text('Sign out', skipOffstage: false), findsOneWidget);
  });

  testWidgets('le bibliothécaire valide une demande', (tester) async {
    final db = await start(tester, admin);
    final book = (await db.collection('books').limit(1).get()).docs.single;
    await db.collection('loans').add({
      'bookId': book.id,
      'bookTitle': book['title'],
      'userId': 'anas',
      'userName': 'Anas Khayati',
      'status': 'demande',
      'renewCount': 0,
      'penalty': 0,
    });
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Espace bibliothécaire'));
    await tap(tester, find.text('Emprunts et réservations'));
    await tap(tester, find.text('Valider le prêt'));
    final loan = (await db.collection('loans').get()).docs.single;
    expect(loan['status'], 'en_cours');
  });

  // Un débordement d'affichage fait échouer ces tests.
  for (final size in [_phone, _landscape, _tablet]) {
    for (final language in appLanguages) {
      testWidgets('écrans sans débordement $size $language', (tester) async {
        await start(tester, admin, size: size, language: language);
        for (final label in ['Emprunts', 'Événements', 'Messages', 'Profil']) {
          await tap(tester, find.text(tr(label)));
        }
        for (final page in ['Clubs de lecture', 'Documents']) {
          await tap(tester, find.text(tr(page)));
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
        }
        await tap(tester, find.byTooltip(tr('Espace bibliothécaire')));
        for (final page in [
          'Comptoir : prêt et retour',
          'Emprunts et réservations',
          'Ajouter, modifier ou supprimer des livres',
          'Membres',
          'Signalements',
          'Rapports',
        ]) {
          await tap(tester, find.text(tr(page)));
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
        }
      });
    }
  }
}
