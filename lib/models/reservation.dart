import '../utils/formatters.dart';
import '../utils/i18n.dart';

/// Statuts : 'en_attente', 'disponible' (livre mis de côté), 'terminee',
/// 'annulee', 'refusee'. 'acceptee' vient de l'ancienne version.
class Reservation {
  final String id;
  final String bookId;
  final String bookTitle;
  final String author;
  final String coverUrl;
  final String userId;
  final String userName;
  final String status;
  final int position;
  final DateTime? requestedAt;
  final DateTime? readyAt;

  const Reservation({
    required this.id,
    required this.bookId,
    required this.bookTitle,
    this.author = '',
    this.coverUrl = '',
    required this.userId,
    this.userName = '',
    required this.status,
    this.position = 0,
    this.requestedAt,
    this.readyAt,
  });

  factory Reservation.fromMap(String id, Map<String, dynamic> data) =>
      Reservation(
        id: id,
        bookId: readString(data['bookId']),
        bookTitle: readString(data['bookTitle'], 'Livre inconnu'),
        author: readString(data['author']),
        coverUrl: readString(data['coverUrl']),
        userId: readString(data['userId']),
        userName: readString(data['userName'], 'Membre'),
        status: readString(data['status'], 'en_attente'),
        position: readInt(data['position']),
        requestedAt: readDate(data['requestedAt']),
        readyAt: readDate(data['readyAt']),
      );

  /// Un seul document par livre et par membre : pas de double réservation.
  static String idFor(String bookId, String userId) => '${bookId}_$userId';

  bool get isWaiting => status == 'en_attente';
  bool get isReady => status == 'disponible';
  bool get isOpen => isWaiting || isReady;

  /// Réservation créée par l'ancienne version, sans lien vers un livre.
  bool get isLegacy => bookId.isEmpty;

  String get statusLabel {
    switch (status) {
      case 'en_attente':
        return tr('En attente');
      case 'disponible':
        return tr('Prêt à retirer');
      case 'terminee':
        return tr('Terminée');
      case 'annulee':
        return tr('Annulée');
      case 'refusee':
        return tr('Refusée');
      default:
        return tr('Acceptée');
    }
  }
}

/// Trie la file d'attente : la demande la plus ancienne passe en premier.
List<Reservation> sortQueue(Iterable<Reservation> reservations) {
  final queue = reservations.where((r) => r.isWaiting).toList();
  queue.sort((a, b) {
    final now = DateTime.now();
    return (a.requestedAt ?? now).compareTo(b.requestedAt ?? now);
  });
  return queue;
}
