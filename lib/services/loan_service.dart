import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../utils/constants.dart';
import '../utils/library_exception.dart';
import 'notification_service.dart';
import '../utils/i18n.dart';

/// Prêts, retours et réservations. Les stocks ne changent que dans des
/// transactions, pour que deux bénévoles ne prêtent pas le même exemplaire.
class LoanService {
  final FirebaseFirestore _db;
  final NotificationService _notifications;

  LoanService(this._notifications, {FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _loans =>
      _db.collection('loans');
  CollectionReference<Map<String, dynamic>> get _reservations =>
      _db.collection('reservations');
  DocumentReference<Map<String, dynamic>> _book(String id) =>
      _db.collection('books').doc(id);

  // ---------- Lecture ----------

  Stream<List<Loan>> watchLoans({String? userId}) {
    Query<Map<String, dynamic>> query = _loans;
    if (userId != null) query = query.where('userId', isEqualTo: userId);
    return query.snapshots().map((snapshot) {
      final loans =
          snapshot.docs.map((d) => Loan.fromMap(d.id, d.data())).toList();
      final now = DateTime.now();
      loans.sort(
        (a, b) => (b.requestedAt ?? now).compareTo(a.requestedAt ?? now),
      );
      return loans;
    });
  }

  Stream<List<Reservation>> watchReservations({String? userId}) {
    Query<Map<String, dynamic>> query = _reservations;
    if (userId != null) query = query.where('userId', isEqualTo: userId);
    return query.snapshots().map((snapshot) {
      final items = snapshot.docs
          .map((d) => Reservation.fromMap(d.id, d.data()))
          .toList();
      final now = DateTime.now();
      items.sort(
        (a, b) => (a.requestedAt ?? now).compareTo(b.requestedAt ?? now),
      );
      return items;
    });
  }

  // ---------- Actions du membre ----------

  Future<void> requestLoan(Book book, Member member) => _loans.add({
        ..._bookFields(book),
        'userId': member.id,
        'userName': member.name,
        'status': 'demande',
        'requestedAt': FieldValue.serverTimestamp(),
        'renewCount': 0,
        'penalty': 0,
      });

  Future<void> cancelRequest(Loan loan) =>
      _loans.doc(loan.id).update({'status': 'annule'});

  Future<void> requestReturn(Loan loan) =>
      _loans.doc(loan.id).update({'status': 'retour_demande'});

  Future<void> renew(Loan loan) => _loans.doc(loan.id).update({
        'dueAt': Timestamp.fromDate(
          loan.dueAt!.add(const Duration(days: LibraryConfig.renewDays)),
        ),
        'renewCount': loan.renewCount + 1,
      });

  Future<void> reserve(Book book, Member member) {
    final ref = _reservations.doc(Reservation.idFor(book.id, member.id));
    return _db.runTransaction((tx) async {
      final bookSnapshot = await tx.get(_book(book.id));
      final existing = await tx.get(ref);
      if (!bookSnapshot.exists) {
        throw LibraryException(tr('Ce livre n’existe plus.'));
      }
      if (existing.exists &&
          Reservation.fromMap(existing.id, existing.data()!).isOpen) {
        throw LibraryException(tr('Tu as déjà réservé ce livre.'));
      }
      final current = Book.fromMap(bookSnapshot.id, bookSnapshot.data()!);
      final position = current.waitingCount + 1;
      tx.set(ref, {
        ..._bookFields(current),
        'userId': member.id,
        'userName': member.name,
        'status': 'en_attente',
        'position': position,
        'requestedAt': FieldValue.serverTimestamp(),
      });
      tx.update(bookSnapshot.reference, {'waitingCount': position});
    });
  }

  Future<void> cancelReservation(Reservation reservation) async {
    final ref = _reservations.doc(reservation.id);
    if (reservation.isLegacy) {
      await ref.update({'status': 'annulee'});
      return;
    }
    await _closeWaiting(reservation, 'annulee');
  }

  // ---------- Actions du bibliothécaire ----------

  /// Enregistre un prêt : demande validée, réservation retirée ou prêt direct
  /// au comptoir.
  Future<DateTime> issueLoan({
    required String bookId,
    required String userId,
    required String userName,
    String? loanId,
  }) async {
    final loanRef = loanId == null ? _loans.doc() : _loans.doc(loanId);
    final reservationRef = _reservations.doc(Reservation.idFor(bookId, userId));
    final now = DateTime.now();
    final due = now.add(const Duration(days: LibraryConfig.loanDays));
    String title = '';

    await _db.runTransaction((tx) async {
      final bookSnapshot = await tx.get(_book(bookId));
      final reservationSnapshot = await tx.get(reservationRef);
      final loanSnapshot = loanId == null ? null : await tx.get(loanRef);

      if (!bookSnapshot.exists) {
        throw LibraryException(tr('Ce livre n’existe plus.'));
      }
      if (loanSnapshot != null && loanSnapshot.data()?['status'] != 'demande') {
        throw LibraryException(tr('Cette demande a déjà été traitée.'));
      }

      final book = Book.fromMap(bookSnapshot.id, bookSnapshot.data()!);
      title = book.title;
      final reservation = reservationSnapshot.exists
          ? Reservation.fromMap(
              reservationSnapshot.id,
              reservationSnapshot.data()!,
            )
          : null;
      final changes = <String, dynamic>{'loanCount': book.loanCount + 1};

      if (reservation != null && reservation.isReady) {
        changes['heldCopies'] = _atLeastZero(book.heldCopies - 1);
      } else {
        if (book.availableCopies <= 0) {
          throw LibraryException(tr('Aucun exemplaire disponible.'));
        }
        changes['availableCopies'] = book.availableCopies - 1;
        if (reservation != null && reservation.isWaiting) {
          changes['waitingCount'] = _atLeastZero(book.waitingCount - 1);
        }
      }

      if (reservation != null && reservation.isOpen) {
        tx.update(reservationRef, {'status': 'terminee'});
      }
      tx.update(bookSnapshot.reference, changes);

      final loanData = <String, dynamic>{
        'status': 'en_cours',
        'borrowedAt': Timestamp.fromDate(now),
        'dueAt': Timestamp.fromDate(due),
      };
      if (loanId == null) {
        tx.set(loanRef, {
          ..._bookFields(book),
          'userId': userId,
          'userName': userName,
          'requestedAt': Timestamp.fromDate(now),
          'renewCount': 0,
          'penalty': 0,
          ...loanData,
        });
      } else {
        tx.update(loanRef, loanData);
      }
    });

    await _notifications.notify(
      userId,
      title: 'Prêt enregistré',
      body: '« $title » est à toi pour ${LibraryConfig.loanDays} jours.',
      type: 'pret',
    );
    return due;
  }

  Future<void> refuseLoan(Loan loan) async {
    await _loans.doc(loan.id).update({'status': 'refuse'});
    await _notifications.notify(
      loan.userId,
      title: 'Demande refusée',
      body: 'Ta demande pour « ${loan.bookTitle} » n’a pas été acceptée.',
      type: 'pret',
    );
  }

  /// Valide un retour. L'exemplaire va au premier de la file d'attente, sinon
  /// il revient en rayon. Renvoie la pénalité.
  Future<double> validateReturn(Loan loan) async {
    final queue = await _queue(loan.bookId);
    final now = DateTime.now();
    double penalty = 0;
    Reservation? served;

    await _db.runTransaction((tx) async {
      served = null;
      final loanSnapshot = await tx.get(_loans.doc(loan.id));
      final data = loanSnapshot.data();
      if (data == null || !Loan.fromMap(loan.id, data).isOut) {
        throw LibraryException(tr('Ce retour a déjà été validé.'));
      }
      final bookSnapshot = await tx.get(_book(loan.bookId));
      final next = await _firstWaiting(tx, queue);

      penalty = penaltyFor(Loan.fromMap(loan.id, data).dueAt, now);
      tx.update(loanSnapshot.reference, {
        'status': 'rendu',
        'returnedAt': Timestamp.fromDate(now),
        'penalty': penalty,
      });
      if (bookSnapshot.exists) {
        final book = Book.fromMap(bookSnapshot.id, bookSnapshot.data()!);
        served = _placeCopy(tx, book, next);
      }
    });

    await _notifications.notify(
      loan.userId,
      title: 'Retour validé',
      body: penalty > 0
          ? '« ${loan.bookTitle} » rendu en retard : '
              '${penalty.toStringAsFixed(2)} ${LibraryConfig.currency}.'
          : 'Merci d’avoir rendu « ${loan.bookTitle} ».',
      type: 'pret',
    );
    await _afterServing(loan.bookId, served);
    return penalty;
  }

  /// Met de côté un exemplaire en rayon pour le premier de la file.
  Future<void> serveNext(String bookId) async {
    final queue = await _queue(bookId);
    Reservation? served;
    await _db.runTransaction((tx) async {
      served = null;
      final snapshot = await tx.get(_book(bookId));
      final next = await _firstWaiting(tx, queue);
      if (!snapshot.exists || next == null) {
        throw LibraryException(tr('Personne n’attend ce livre.'));
      }
      final book = Book.fromMap(snapshot.id, snapshot.data()!);
      if (book.availableCopies <= 0) {
        throw LibraryException(tr('Aucun exemplaire disponible.'));
      }
      tx.update(snapshot.reference, {
        'availableCopies': book.availableCopies - 1,
        'heldCopies': book.heldCopies + 1,
        'waitingCount': _atLeastZero(book.waitingCount - 1),
      });
      tx.update(_reservations.doc(next.id), _readyFields());
      served = next;
    });
    await _afterServing(bookId, served);
  }

  /// Refuse une réservation. Si un exemplaire était mis de côté, il passe à la
  /// personne suivante.
  Future<void> refuseReservation(Reservation reservation) async {
    if (reservation.isLegacy) {
      await _reservations.doc(reservation.id).update({'status': 'refusee'});
    } else if (reservation.isWaiting) {
      await _closeWaiting(reservation, 'refusee');
    } else {
      final queue = await _queue(reservation.bookId);
      Reservation? served;
      await _db.runTransaction((tx) async {
        served = null;
        final ref = _reservations.doc(reservation.id);
        final snapshot = await tx.get(ref);
        if (snapshot.data()?['status'] != 'disponible') {
          throw LibraryException(tr('Cette réservation a changé.'));
        }
        final bookSnapshot = await tx.get(_book(reservation.bookId));
        final next = await _firstWaiting(tx, queue);
        tx.update(ref, {'status': 'refusee'});
        if (bookSnapshot.exists) {
          final book = Book.fromMap(bookSnapshot.id, bookSnapshot.data()!);
          served = _placeCopy(tx, book, next, wasHeld: true);
        }
      });
      await _afterServing(reservation.bookId, served);
    }
    await _notifications.notify(
      reservation.userId,
      title: 'Réservation fermée',
      body: 'Ta réservation de « ${reservation.bookTitle} » a été fermée.',
      type: 'reservation',
    );
  }

  // ---------- Outils internes ----------

  Map<String, dynamic> _bookFields(Book book) => {
        'bookId': book.id,
        'bookTitle': book.title,
        'author': book.author,
        'coverUrl': book.coverUrl,
      };

  Map<String, dynamic> _readyFields() => {
        'status': 'disponible',
        'position': 0,
        'readyAt': FieldValue.serverTimestamp(),
      };

  int _atLeastZero(int value) => value < 0 ? 0 : value;

  Future<List<Reservation>> _queue(String bookId) async {
    final snapshot = await _reservations
        .where('bookId', isEqualTo: bookId)
        .where('status', isEqualTo: 'en_attente')
        .get();
    return sortQueue(
      snapshot.docs.map((d) => Reservation.fromMap(d.id, d.data())),
    );
  }

  /// Relit la file dans la transaction : quelqu'un a pu annuler entre-temps.
  Future<Reservation?> _firstWaiting(
    Transaction tx,
    List<Reservation> queue,
  ) async {
    for (final item in queue) {
      final snapshot = await tx.get(_reservations.doc(item.id));
      if (snapshot.data()?['status'] == 'en_attente') return item;
    }
    return null;
  }

  Reservation? _placeCopy(
    Transaction tx,
    Book book,
    Reservation? next, {
    bool wasHeld = false,
  }) {
    final held = wasHeld ? _atLeastZero(book.heldCopies - 1) : book.heldCopies;
    if (next == null) {
      tx.update(_book(book.id), {
        'heldCopies': held,
        'availableCopies': book.availableCopies + 1,
      });
      return null;
    }
    tx.update(_book(book.id), {
      'heldCopies': held + 1,
      'waitingCount': _atLeastZero(book.waitingCount - 1),
    });
    tx.update(_reservations.doc(next.id), _readyFields());
    return next;
  }

  Future<void> _closeWaiting(Reservation reservation, String status) =>
      _db.runTransaction((tx) async {
        final ref = _reservations.doc(reservation.id);
        final snapshot = await tx.get(ref);
        final bookSnapshot = await tx.get(_book(reservation.bookId));
        if (snapshot.data()?['status'] != 'en_attente') {
          throw LibraryException(tr('Cette réservation a changé.'));
        }
        tx.update(ref, {'status': status});
        if (bookSnapshot.exists) {
          final book = Book.fromMap(bookSnapshot.id, bookSnapshot.data()!);
          tx.update(bookSnapshot.reference, {
            'waitingCount': _atLeastZero(book.waitingCount - 1),
          });
        }
      });

  /// Prévient la personne servie et renumérote la file.
  Future<void> _afterServing(String bookId, Reservation? served) async {
    if (served == null) return;
    await _notifications.notify(
      served.userId,
      title: 'Livre disponible',
      body: '« ${served.bookTitle} » t’attend à la bibliothèque.',
      type: 'reservation',
    );
    final queue = await _queue(bookId);
    if (queue.isEmpty) return;
    final batch = _db.batch();
    for (var i = 0; i < queue.length; i++) {
      batch.update(_reservations.doc(queue[i].id), {'position': i + 1});
    }
    await batch.commit();
  }
}
