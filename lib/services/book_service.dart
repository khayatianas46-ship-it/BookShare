import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

import '../models/models.dart';
import '../utils/constants.dart';
import '../utils/library_exception.dart';
import 'sample_books.dart';
import '../utils/i18n.dart';

class BookService {
  final FirebaseFirestore _db;
  BookService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _books =>
      _db.collection('books');

  /// Un visiteur ne voit qu'une partie du catalogue.
  Stream<List<Book>> watchBooks({required bool limited}) {
    Query<Map<String, dynamic>> query = _books;
    if (limited) query = query.limit(LibraryConfig.guestBookLimit);
    return query.snapshots().map((snapshot) {
      final books =
          snapshot.docs.map((doc) => Book.fromMap(doc.id, doc.data())).toList();
      books.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
      return books;
    });
  }

  Future<void> addBook(Book book) => _books.add(_newBook(book));

  Map<String, dynamic> _newBook(Book book) => {
        ...book.toFormMap(),
        'availableCopies': book.totalCopies,
        'heldCopies': 0,
        'waitingCount': 0,
        'loanCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
      };

  Future<void> updateBook(Book book) => _db.runTransaction((tx) async {
        final ref = _books.doc(book.id);
        final snapshot = await tx.get(ref);
        if (!snapshot.exists) {
          throw LibraryException(tr('Ce livre n’existe plus.'));
        }
        final current = Book.fromMap(snapshot.id, snapshot.data()!);
        final available =
            current.availableCopies + book.totalCopies - current.totalCopies;
        if (available < 0) {
          throw LibraryException(
            tr('Des exemplaires sont prêtés : ce nombre est trop petit.'),
          );
        }
        tx.update(ref, {...book.toFormMap(), 'availableCopies': available});
      });

  Future<void> deleteBook(Book book) => _db.runTransaction((tx) async {
        final ref = _books.doc(book.id);
        final snapshot = await tx.get(ref);
        if (!snapshot.exists) return;
        final current = Book.fromMap(snapshot.id, snapshot.data()!);
        if (current.availableCopies < current.totalCopies ||
            current.waitingCount > 0) {
          throw LibraryException(
            tr('Impossible : ce livre est prêté ou réservé.'),
          );
        }
        tx.delete(ref);
      });

  Future<void> importSamples() async {
    final batch = _db.batch();
    for (final book in sampleBooks) {
      batch.set(_books.doc(), _newBook(book));
    }
    await batch.commit();
  }

  // ---------- Avis ----------

  CollectionReference<Map<String, dynamic>> _reviews(String bookId) =>
      _books.doc(bookId).collection('reviews');

  Stream<List<Review>> watchReviews(String bookId) =>
      _reviews(bookId).snapshots().map((snapshot) {
        final reviews = snapshot.docs
            .map((doc) => Review.fromMap(doc.id, doc.data()))
            .toList();
        final now = DateTime.now();
        reviews.sort(
          (a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now),
        );
        return reviews;
      });

  Future<void> saveReview(
    String bookId,
    Member member,
    int rating,
    String comment,
  ) =>
      _reviews(bookId).doc(member.id).set({
        'userName': member.name,
        'rating': rating,
        'comment': comment,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> deleteReview(String bookId, String userId) =>
      _reviews(bookId).doc(userId).delete();

  // ---------- Recherche par ISBN (API publiques) ----------

  /// Cherche les informations d'un livre sur Open Library puis Google Books.
  Future<Book?> lookupIsbn(String rawIsbn) async {
    final isbn = rawIsbn.replaceAll(RegExp('[^0-9Xx]'), '');
    if (isbn.length != 10 && isbn.length != 13) {
      throw LibraryException(tr('Un ISBN contient 10 ou 13 chiffres.'));
    }
    return await _tryLookup(() => _openLibrary(isbn)) ??
        await _tryLookup(() => _googleBooks(isbn));
  }

  Future<Book?> _tryLookup(Future<Book?> Function() lookup) async {
    try {
      return await lookup().timeout(const Duration(seconds: 10));
    } catch (_) {
      return null;
    }
  }

  Future<Book?> _openLibrary(String isbn) async {
    final response = await http.get(
      Uri.https('openlibrary.org', '/api/books', {
        'bibkeys': 'ISBN:$isbn',
        'format': 'json',
        'jscmd': 'data',
      }),
    );
    if (response.statusCode != 200) return null;
    final json = jsonDecode(utf8.decode(response.bodyBytes));
    final data = json is Map ? json['ISBN:$isbn'] : null;
    if (data is! Map) return null;
    final authors = data['authors'];
    final cover = data['cover'];
    return Book(
      title: data['title']?.toString() ?? '',
      author: authors is List
          ? authors
              .whereType<Map>()
              .map((a) => a['name']?.toString() ?? '')
              .join(', ')
          : '',
      isbn: isbn,
      coverUrl: cover is Map ? cover['large']?.toString() ?? '' : '',
    );
  }

  Future<Book?> _googleBooks(String isbn) async {
    final response = await http.get(
      Uri.https('www.googleapis.com', '/books/v1/volumes', {'q': 'isbn:$isbn'}),
    );
    if (response.statusCode != 200) return null;
    final json = jsonDecode(utf8.decode(response.bodyBytes));
    final items = json is Map ? json['items'] : null;
    if (items is! List || items.isEmpty) return null;
    final info = (items.first as Map)['volumeInfo'];
    if (info is! Map) return null;
    final authors = info['authors'];
    final images = info['imageLinks'];
    return Book(
      title: info['title']?.toString() ?? '',
      author: authors is List ? authors.join(', ') : '',
      isbn: isbn,
      summary: info['description']?.toString() ?? '',
      coverUrl: images is Map
          ? (images['thumbnail']?.toString() ?? '')
              .replaceFirst('http://', 'https://')
          : '',
    );
  }
}
