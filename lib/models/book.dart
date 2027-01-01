import '../utils/formatters.dart';

enum BookAvailability { disponible, reserve, prete }

class Book {
  final String id;
  final String title;
  final String author;
  final String isbn;
  final String barcode;
  final String category;
  final String summary;
  final List<String> tags;
  final String coverUrl;
  final int totalCopies;

  /// Exemplaires en rayon, empruntables tout de suite.
  final int availableCopies;

  /// Exemplaires mis de côté pour une réservation prête.
  final int heldCopies;

  /// Nombre de personnes dans la file d'attente.
  final int waitingCount;
  final int loanCount;
  final DateTime? createdAt;

  const Book({
    this.id = '',
    required this.title,
    required this.author,
    this.isbn = '',
    this.barcode = '',
    this.category = 'Autre',
    this.summary = '',
    this.tags = const [],
    this.coverUrl = '',
    this.totalCopies = 1,
    this.availableCopies = 1,
    this.heldCopies = 0,
    this.waitingCount = 0,
    this.loanCount = 0,
    this.createdAt,
  });

  factory Book.fromMap(String id, Map<String, dynamic> data) => Book(
        id: id,
        title: readString(data['title'], 'Livre sans titre'),
        author: readString(data['author'], 'Auteur inconnu'),
        isbn: readString(data['isbn']),
        barcode: readString(data['barcode']),
        category: readString(data['category'], 'Autre'),
        summary: readString(data['summary']),
        tags: readStrings(data['tags']),
        coverUrl: readString(data['coverUrl']),
        totalCopies: readInt(data['totalCopies'], 1),
        availableCopies: readInt(data['availableCopies']),
        heldCopies: readInt(data['heldCopies']),
        waitingCount: readInt(data['waitingCount']),
        loanCount: readInt(data['loanCount']),
        createdAt: readDate(data['createdAt']),
      );

  /// Champs modifiables depuis le formulaire (sans les compteurs).
  Map<String, dynamic> toFormMap() => {
        'title': title,
        'author': author,
        'isbn': isbn,
        'barcode': barcode,
        'category': category,
        'summary': summary,
        'tags': tags,
        'coverUrl': coverUrl,
        'totalCopies': totalCopies,
      };

  BookAvailability get availability {
    if (availableCopies > 0) return BookAvailability.disponible;
    if (heldCopies > 0) return BookAvailability.reserve;
    return BookAvailability.prete;
  }

  String get qrCode => 'bookshare:book:$id';

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) ||
        author.toLowerCase().contains(q) ||
        category.toLowerCase().contains(q) ||
        isbn.contains(q) ||
        tags.any((tag) => tag.toLowerCase().contains(q));
  }
}
