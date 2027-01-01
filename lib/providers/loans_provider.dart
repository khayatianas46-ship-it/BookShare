import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/loan_service.dart';
import '../services/notification_service.dart';
import '../services/reminder_service.dart';
import '../utils/constants.dart';
import '../utils/library_exception.dart';
import 'bound_provider.dart';
import '../utils/i18n.dart';

/// Prêts et réservations de la personne connectée.
class LoansProvider extends BoundProvider {
  final LoanService service;
  final NotificationService _notifications;
  final ReminderService? _reminders;
  LoansProvider(this.service, this._notifications, [this._reminders]);

  List<Loan> loans = [];
  List<Reservation> reservations = [];
  bool loading = true;
  final Set<String> _reminded = {};

  void bind(Member? member) {
    rebind('${member?.id}', () {
      if (member == null) return;
      listen(service.watchLoans(userId: member.id), (List<Loan> data) {
        loans = data;
        loading = false;
        _remind();
        _reminders?.sync(data);
      });
      listen(
        service.watchReservations(userId: member.id),
        (List<Reservation> data) => reservations = data,
      );
    });
  }

  @override
  void reset() {
    loans = [];
    reservations = [];
    loading = true;
    _reminded.clear();
    _reminders?.sync(const []);
  }

  List<Loan> get open => loans.where((l) => l.isOpen).toList();
  List<Loan> get history => loans.where((l) => !l.isOpen).toList();
  List<Reservation> get openReservations =>
      reservations.where((r) => r.isOpen).toList();

  Loan? openLoanFor(String bookId) {
    for (final loan in open) {
      if (loan.bookId == bookId) return loan;
    }
    return null;
  }

  Reservation? openReservationFor(String bookId) {
    for (final reservation in openReservations) {
      if (reservation.bookId == bookId) return reservation;
    }
    return null;
  }

  Future<void> borrow(Book book, Member member) async {
    if (!member.isActive) {
      throw LibraryException(tr('Ton adhésion doit d’abord être validée.'));
    }
    if (openLoanFor(book.id) != null) {
      throw LibraryException(tr('Tu as déjà emprunté ou demandé ce livre.'));
    }
    if (open.length >= LibraryConfig.maxActiveLoans) {
      throw LibraryException(
        tr('Maximum {0} prêts en même temps.', [LibraryConfig.maxActiveLoans]),
      );
    }
    await service.requestLoan(book, member);
  }

  Future<void> reserve(Book book, Member member) async {
    if (!member.isActive) {
      throw LibraryException(tr('Ton adhésion doit d’abord être validée.'));
    }
    if (openLoanFor(book.id) != null) {
      throw LibraryException(tr('Tu as déjà ce livre.'));
    }
    await service.reserve(book, member);
  }

  /// Rappels de retour, vérifiés à chaque ouverture de l'application.
  void _remind() {
    final now = DateTime.now();
    for (final loan in loans) {
      final due = loan.dueAt;
      if (loan.status != 'en_cours' || due == null) continue;
      final late = loan.isLate(now);
      final soon = due.difference(now).inDays <= LibraryConfig.reminderDays;
      if (!late && !soon) continue;
      if (!_reminded.add('${loan.id}$late$due')) continue;
      _notifications.remindLoan(loan, late: late).catchError(
            (Object e) => debugPrint('Rappel : $e'),
          );
    }
  }
}
