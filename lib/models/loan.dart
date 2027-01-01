import '../utils/constants.dart';
import '../utils/formatters.dart';
import '../utils/i18n.dart';

/// Statuts : 'demande', 'en_cours', 'retour_demande', 'rendu', 'refuse',
/// 'annule'.
class Loan {
  final String id;
  final String bookId;
  final String bookTitle;
  final String author;
  final String coverUrl;
  final String userId;
  final String userName;
  final String status;
  final DateTime? requestedAt;
  final DateTime? borrowedAt;
  final DateTime? dueAt;
  final DateTime? returnedAt;
  final int renewCount;
  final double penalty;

  const Loan({
    required this.id,
    required this.bookId,
    required this.bookTitle,
    this.author = '',
    this.coverUrl = '',
    required this.userId,
    this.userName = '',
    required this.status,
    this.requestedAt,
    this.borrowedAt,
    this.dueAt,
    this.returnedAt,
    this.renewCount = 0,
    this.penalty = 0,
  });

  factory Loan.fromMap(String id, Map<String, dynamic> data) => Loan(
        id: id,
        bookId: readString(data['bookId']),
        bookTitle: readString(data['bookTitle'], 'Livre inconnu'),
        author: readString(data['author']),
        coverUrl: readString(data['coverUrl']),
        userId: readString(data['userId']),
        userName: readString(data['userName'], 'Membre'),
        status: readString(data['status'], 'demande'),
        requestedAt: readDate(data['requestedAt']),
        borrowedAt: readDate(data['borrowedAt']),
        dueAt: readDate(data['dueAt']),
        returnedAt: readDate(data['returnedAt']),
        renewCount: readInt(data['renewCount']),
        penalty:
            data['penalty'] is num ? (data['penalty'] as num).toDouble() : 0,
      );

  bool get isRequested => status == 'demande';

  /// Le livre est chez le membre.
  bool get isOut => status == 'en_cours' || status == 'retour_demande';
  bool get isOpen => isRequested || isOut;
  bool get isReturned => status == 'rendu';

  int daysLate(DateTime now) => lateDays(dueAt, returnedAt ?? now);
  bool isLate(DateTime now) => isOut && daysLate(now) > 0;

  /// Prolongation autorisée une fois, avant la date de retour, si personne
  /// n'attend le livre.
  bool canRenew(DateTime now, {required int waitingCount}) =>
      status == 'en_cours' &&
      renewCount < LibraryConfig.maxRenewals &&
      waitingCount == 0 &&
      dueAt != null &&
      !isLate(now);

  String get statusLabel {
    switch (status) {
      case 'demande':
        return tr('Demande en attente');
      case 'en_cours':
        return tr('En cours');
      case 'retour_demande':
        return tr('Retour à valider');
      case 'rendu':
        return tr('Rendu');
      case 'refuse':
        return tr('Refusé');
      default:
        return tr('Annulé');
    }
  }
}

/// Nombre de jours de retard, en jours calendaires.
int lateDays(DateTime? dueAt, DateTime at) {
  if (dueAt == null) return 0;
  final due = DateTime.utc(dueAt.year, dueAt.month, dueAt.day);
  final day = DateTime.utc(at.year, at.month, at.day);
  final days = day.difference(due).inDays;
  return days > 0 ? days : 0;
}

double penaltyFor(DateTime? dueAt, DateTime at) =>
    lateDays(dueAt, at) * LibraryConfig.penaltyPerDay;
