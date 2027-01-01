import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:devmob_bookshare/models/models.dart';
import 'package:devmob_bookshare/services/book_service.dart';
import 'package:devmob_bookshare/services/chat_service.dart';
import 'package:devmob_bookshare/services/club_service.dart';
import 'package:devmob_bookshare/services/event_service.dart';
import 'package:devmob_bookshare/services/loan_service.dart';
import 'package:devmob_bookshare/services/notification_service.dart';
import 'package:devmob_bookshare/utils/library_exception.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Services réels sur une base Firestore simulée. Les règles de sécurité ne
/// sont pas vérifiées ici.
void main() {
  const anas = Member(id: 'anas', name: 'Anas', status: 'actif');
  const sonia = Member(id: 'sonia', name: 'Sonia', status: 'actif');
  const lina = Member(id: 'lina', name: 'Lina', status: 'actif');
  late FakeFirebaseFirestore db;
  late LoanService loans;
  late BookService books;

  setUpAll(() => initializeDateFormatting('fr_FR'));
  setUp(() {
    db = FakeFirebaseFirestore();
    loans = LoanService(NotificationService(db: db), db: db);
    books = BookService(db: db);
  });

  Future<Book> onlyBook() async =>
      (await books.watchBooks(limited: false).first).single;
  Future<Loan> loanOf(Member m) async =>
      (await loans.watchLoans(userId: m.id).first).first;
  Future<Reservation> reservationOf(Member m) async =>
      (await loans.watchReservations(userId: m.id).first).single;
  final refused = throwsA(isA<LibraryException>());

  test('prêt, file d’attente, retour puis remise au premier', () async {
    await books.addBook(const Book(title: 'Le Petit Prince', author: 'ASE'));
    var book = await onlyBook();

    await loans.requestLoan(book, anas);
    final request = await loanOf(anas);
    await loans.issueLoan(
      bookId: book.id,
      userId: anas.id,
      userName: anas.name,
      loanId: request.id,
    );
    book = await onlyBook();
    expect(book.availability, BookAvailability.prete);
    expect((await loanOf(anas)).status, 'en_cours');

    // Plus d'exemplaire : un prêt direct est refusé, on passe par la file.
    await expectLater(
      loans.issueLoan(bookId: book.id, userId: 'sonia', userName: 'Sonia'),
      refused,
    );
    await loans.reserve(book, sonia);
    await loans.reserve(book, lina);
    await expectLater(loans.reserve(book, sonia), refused);
    expect((await reservationOf(lina)).position, 2);

    expect(await loans.validateReturn(await loanOf(anas)), 0);
    book = await onlyBook();
    expect(book.availability, BookAvailability.reserve);
    expect(book.waitingCount, 1);
    expect((await reservationOf(sonia)).isReady, isTrue);
    expect((await reservationOf(lina)).position, 1);
    final notes = await db.collection('users/sonia/notifications').get();
    expect(notes.docs.single['title'], 'Livre disponible');

    await loans.issueLoan(
      bookId: book.id,
      userId: sonia.id,
      userName: sonia.name,
    );
    book = await onlyBook();
    expect(book.heldCopies, 0);
    expect(book.loanCount, 2);
    await expectLater(books.deleteBook(book), refused);
  });

  test('un retour en retard crée une pénalité', () async {
    await books.addBook(const Book(title: 'A', author: 'B'));
    final book = await onlyBook();
    await loans.issueLoan(bookId: book.id, userId: 'anas', userName: 'Anas');
    final loan = await loanOf(anas);
    await db.doc('loans/${loan.id}').update({
      'dueAt': Timestamp.fromDate(
        DateTime.now().subtract(const Duration(days: 5)),
      ),
    });
    expect(await loans.validateReturn(loan), closeTo(1, 0.001));
    await expectLater(loans.validateReturn(loan), refused);
    expect((await onlyBook()).availableCopies, 1);
  });

  test('les places d’un événement sont limitées', () async {
    final service = EventService(db: db);
    await service.save(
      LibraryEvent(
        title: 'Conte',
        description: 'd',
        location: 'l',
        date: DateTime(2030),
        capacity: 1,
      ),
      'admin',
    );
    final event = (await service.watchEvents().first).single;
    await service.register(event, anas);
    await expectLater(service.register(event, anas), refused);
    await expectLater(service.register(event, sonia), refused);
    await service.unregister(event, anas.id);
    await service.register(event, sonia);
    expect((await service.watchEvents().first).single.registeredCount, 1);
    expect(await service.delete(event), ['sonia']);
  });

  test('un message est non lu pour le destinataire seulement', () async {
    final service = ChatService(db: db);
    final chat =
        await service.openDirect(anas, const Contact('sonia', 'Sonia'));
    await service.send(chat, anas, 'Bonjour');
    var saved = (await service.watchMine('sonia').first).single;
    expect(saved.isUnread('sonia'), isTrue);
    expect(saved.isUnread('anas'), isFalse);
    await service.markRead(saved, 'sonia');
    saved = (await service.watchMine('sonia').first).single;
    expect(saved.isUnread('sonia'), isFalse);
  });

  test('un club partage une liste de lecture', () async {
    final service = ClubService(db: db);
    await service.create('Polars', '', anas);
    var club = (await service.watchClubs().first).single;
    await service.join(club.id, sonia.id);
    await service.join(club.id, sonia.id);
    await service.addBook(club.id, 'livre1');
    club = (await service.watchClubs().first).single;
    expect(club.memberIds, ['anas', 'sonia']);
    expect(club.bookIds, ['livre1']);
    await service.leave(club.id, sonia.id);
    club = (await service.watchClubs().first).single;
    expect(club.hasMember('sonia'), isFalse);
  });
}
