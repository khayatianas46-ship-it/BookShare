import '../models/models.dart';

class LibraryStats {
  /// Livres les plus empruntés (titre, nombre de prêts).
  final List<MapEntry<String, int>> popularBooks;

  /// Membres les plus actifs (nom, nombre de prêts).
  final List<MapEntry<String, int>> activeMembers;

  /// Prêts de la période divisés par le nombre d'exemplaires.
  final double turnover;
  final int loanCount;
  final int currentLoans;
  final int lateLoans;
  final double penalties;

  const LibraryStats({
    required this.popularBooks,
    required this.activeMembers,
    required this.turnover,
    required this.loanCount,
    required this.currentLoans,
    required this.lateLoans,
    required this.penalties,
  });

  factory LibraryStats.compute({
    required List<Loan> loans,
    required List<Book> books,
    required int days,
    required DateTime now,
  }) {
    final since = now.subtract(Duration(days: days));
    final period = loans
        .where((l) => l.borrowedAt != null && l.borrowedAt!.isAfter(since))
        .toList();
    final titles = <String, String>{};
    final names = <String, String>{};
    final byBook = <String, int>{};
    final byMember = <String, int>{};
    for (final loan in period) {
      titles[loan.bookId] = loan.bookTitle;
      names[loan.userId] = loan.userName;
      byBook[loan.bookId] = (byBook[loan.bookId] ?? 0) + 1;
      byMember[loan.userId] = (byMember[loan.userId] ?? 0) + 1;
    }
    final copies = books.fold<int>(0, (sum, b) => sum + b.totalCopies);
    return LibraryStats(
      popularBooks: _top(byBook, titles),
      activeMembers: _top(byMember, names),
      turnover: copies == 0 ? 0 : period.length / copies,
      loanCount: period.length,
      currentLoans: loans.where((l) => l.isOut).length,
      lateLoans: loans.where((l) => l.isLate(now)).length,
      penalties: period.fold<double>(0, (sum, l) => sum + l.penalty),
    );
  }

  static List<MapEntry<String, int>> _top(
    Map<String, int> counts,
    Map<String, String> labels,
  ) {
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries
        .take(10)
        .map((e) => MapEntry(labels[e.key] ?? '', e.value))
        .toList();
  }

  String toCsv() {
    String cell(String value) => '"${value.replaceAll('"', '""')}"';
    return [
      'Rubrique;Nom;Valeur',
      'Résumé;Prêts;$loanCount',
      'Résumé;En cours;$currentLoans',
      'Résumé;En retard;$lateLoans',
      'Résumé;Taux de rotation;${turnover.toStringAsFixed(2)}',
      for (final e in popularBooks) 'Livre;${cell(e.key)};${e.value}',
      for (final e in activeMembers) 'Membre;${cell(e.key)};${e.value}',
    ].join('\n');
  }
}

/// Recommandations : genres favoris, puis genres déjà empruntés, sans les
/// livres déjà lus. À score égal, le plus emprunté passe devant.
List<Book> recommendBooks({
  required List<Book> books,
  required List<String> favoriteGenres,
  required List<Loan> loans,
  int limit = 8,
}) {
  final readIds = loans.map((l) => l.bookId).toSet();
  final genres = <String, int>{};
  for (final genre in favoriteGenres) {
    genres[genre] = 3;
  }
  for (final book in books.where((b) => readIds.contains(b.id))) {
    genres[book.category] = (genres[book.category] ?? 0) + 1;
  }
  int score(Book book) => genres[book.category] ?? 0;
  final result =
      books.where((b) => !readIds.contains(b.id) && score(b) > 0).toList()
        ..sort((a, b) {
          final byScore = score(b).compareTo(score(a));
          return byScore != 0 ? byScore : b.loanCount.compareTo(a.loanCount);
        });
  return result.take(limit).toList();
}
