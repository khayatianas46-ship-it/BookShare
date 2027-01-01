import 'package:devmob_bookshare/models/models.dart';
import 'package:devmob_bookshare/services/file_service.dart';
import 'package:devmob_bookshare/services/pdf_service.dart';
import 'package:devmob_bookshare/services/reminder_service.dart';
import 'package:devmob_bookshare/services/scan_service.dart';
import 'package:devmob_bookshare/services/stats_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

Book book(String id, {String category = 'Romans', int copies = 1}) => Book(
      id: id,
      title: 'Titre $id',
      author: 'Auteur',
      category: category,
      isbn: id == 'a' ? '978-2-07-061275-8' : '',
      barcode: 'BIB-$id',
      totalCopies: copies,
      availableCopies: copies,
    );

Loan loan(
  String bookId, {
  String status = 'en_cours',
  DateTime? dueAt,
  DateTime? borrowedAt,
  int renewCount = 0,
}) =>
    Loan(
      id: 'loan_$bookId',
      bookId: bookId,
      bookTitle: 'Titre $bookId',
      userId: 'u1',
      userName: 'Anas',
      status: status,
      dueAt: dueAt,
      borrowedAt: borrowedAt,
      renewCount: renewCount,
    );

void main() {
  final now = DateTime(2027, 1, 7, 10);

  group('Retards et pénalités', () {
    test('rendre le jour prévu ne coûte rien', () {
      expect(lateDays(DateTime(2027, 1, 7, 8), now), 0);
      expect(penaltyFor(DateTime(2027, 1, 7, 8), now), 0);
    });

    test('trois jours de retard', () {
      expect(lateDays(DateTime(2027, 1, 4, 23), now), 3);
      expect(penaltyFor(DateTime(2027, 1, 4), now), closeTo(0.6, 0.001));
    });
  });

  group('Prolongation', () {
    final due = DateTime(2027, 1, 10);

    test('autorisée une fois', () {
      expect(loan('a', dueAt: due).canRenew(now, waitingCount: 0), isTrue);
      expect(
        loan('a', dueAt: due, renewCount: 1).canRenew(now, waitingCount: 0),
        isFalse,
      );
    });

    test('refusée si le livre est attendu ou en retard', () {
      expect(loan('a', dueAt: due).canRenew(now, waitingCount: 1), isFalse);
      expect(
        loan('a', dueAt: DateTime(2027)).canRenew(now, waitingCount: 0),
        isFalse,
      );
    });
  });

  test('la file d’attente sert la demande la plus ancienne', () {
    Reservation item(String id, int day, String status) => Reservation(
          id: id,
          bookId: 'a',
          bookTitle: 'Titre',
          userId: id,
          status: status,
          requestedAt: DateTime(2027, 1, day),
        );
    final queue = sortQueue([
      item('tard', 5, 'en_attente'),
      item('annulee', 1, 'annulee'),
      item('tot', 2, 'en_attente'),
    ]);
    expect(queue.map((r) => r.id), ['tot', 'tard']);
  });

  group('Scan', () {
    final books = [book('a'), book('b')];

    test('reconnaît QR code, ISBN et code-barres interne', () {
      expect(findScannedBook('bookshare:book:b', books)?.id, 'b');
      expect(findScannedBook('9782070612758', books)?.id, 'a');
      expect(findScannedBook('BIB-b', books)?.id, 'b');
    });

    test('ignore une carte de membre et un code inconnu', () {
      expect(findScannedBook('bookshare:member:a', books), isNull);
      expect(findScannedBook('123', books), isNull);
      expect(parseScan('bookshare:member:u1').kind, ScanKind.member);
    });
  });

  test('les recommandations suivent les genres, sans les livres lus', () {
    final books = [
      book('a'),
      book('b'),
      book('c', category: 'Science'),
      book('d', category: 'BD'),
    ];
    final result = recommendBooks(
      books: books,
      favoriteGenres: ['Science'],
      loans: [loan('a', status: 'rendu')],
    );
    expect(result.map((b) => b.id), ['c', 'b']);
  });

  test('le rapport calcule la rotation et le classement', () {
    final recent = DateTime(2027, 1, 2);
    final stats = LibraryStats.compute(
      books: [book('a', copies: 2), book('b', copies: 2)],
      loans: [
        loan('a', borrowedAt: recent, dueAt: DateTime(2027, 1, 20)),
        loan('a', borrowedAt: recent, status: 'rendu'),
        loan('b', borrowedAt: recent, dueAt: DateTime(2027, 1, 3)),
        loan('b', borrowedAt: DateTime(2025), status: 'rendu'),
      ],
      days: 30,
      now: now,
    );
    expect(stats.loanCount, 3);
    expect(stats.turnover, 0.75);
    expect(stats.popularBooks.first.key, 'Titre a');
    expect(stats.lateLoans, 1);
    expect(stats.toCsv(), contains('Livre;"Titre a";2'));
  });

  test('les fichiers sont contrôlés', () {
    const allowed = ['pdf', 'png'];
    expect(validateFile('reglement.PDF', 1000, allowed), isNull);
    expect(validateFile('virus.exe', 1000, allowed), isNotNull);
    expect(validateFile('gros.pdf', 6 * 1024 * 1024, allowed), isNotNull);
  });

  test('le texte du PDF garde les accents', () {
    expect(pdfText('L’été, un cœur'), "L'été, un coeur");
  });

  test('un membre suspendu perd ses droits', () {
    const suspended = Member(
      id: 'u',
      name: 'Test',
      role: 'admin',
      status: 'suspendu',
    );
    const active = Member(id: 'u', name: 'Test', status: 'actif');
    expect(suspended.isActive, isFalse);
    expect(active.isActive, isTrue);
    expect(active.isStaff, isFalse);
  });

  test('rappels programmés avant la date de retour et le lendemain', () async {
    await initializeDateFormatting('fr_FR');
    List<DateTime> dates(Loan loan) =>
        plannedReminders([loan], now).map((r) => r.at).toList();
    expect(
      dates(loan('a', dueAt: DateTime(2027, 1, 20, 15))),
      [DateTime(2027, 1, 18, 9), DateTime(2027, 1, 21, 9)],
    );
    // Trop tard pour prévenir avant : il reste le rappel de retard.
    expect(
      dates(loan('a', dueAt: DateTime(2027, 1, 8))),
      [DateTime(2027, 1, 9, 9)],
    );
    expect(dates(loan('a', dueAt: DateTime(2027, 1, 2))), isEmpty);
    expect(
      dates(loan('a', status: 'rendu', dueAt: DateTime(2027, 1, 20))),
      isEmpty,
    );
  });
}
