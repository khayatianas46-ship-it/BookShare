import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalogue_provider.dart';
import '../../providers/loans_provider.dart';
import '../../services/pdf_service.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';
import '../../widgets/book_widgets.dart';
import '../../widgets/common.dart';
import '../shell/main_shell.dart';
import '../../utils/i18n.dart';

class LoansPage extends StatelessWidget {
  final VoidCallback onLogin;
  const LoansPage({super.key, required this.onLogin});

  @override
  Widget build(BuildContext context) {
    if (context.watch<AppAuthProvider>().member == null) {
      return LoginRequired(
        message: tr('Connecte-toi pour suivre tes prêts et réservations.'),
        onLogin: onLogin,
      );
    }
    final provider = context.watch<LoansProvider>();
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(text: tr('En cours ({0})', [provider.open.length])),
              Tab(
                  text:
                      tr('Réservés ({0})', [provider.openReservations.length])),
              Tab(text: tr('Historique')),
            ],
          ),
          if (provider.error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(provider.error!),
            ),
          Expanded(
            child: TabBarView(
              children: [
                _OpenLoans(provider.open),
                _Reservations(provider.reservations),
                _History(provider.history),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Color loanColor(Loan loan) {
  if (loan.isLate(DateTime.now())) return const Color(0xFFB3403A);
  switch (loan.status) {
    case 'en_cours':
      return const Color(0xFF2E7D5B);
    case 'demande':
    case 'retour_demande':
      return const Color(0xFFB26A00);
    default:
      return const Color(0xFF5B6B7B);
  }
}

/// Carte d'un prêt, utilisée aussi dans l'espace bibliothécaire.
class LoanCard extends StatelessWidget {
  final Loan loan;
  final bool showMember;
  final List<Widget> actions;

  const LoanCard({
    super.key,
    required this.loan,
    this.showMember = false,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final late = loan.isLate(now);
    final String dates;
    if (loan.isReturned) {
      final penalty = loan.penalty > 0
          ? tr(' · Pénalité : {0} {1}',
              [loan.penalty.toStringAsFixed(2), LibraryConfig.currency])
          : '';
      dates = tr('Rendu le {0}{1}', [formatDate(loan.returnedAt), penalty]);
    } else if (loan.isOut) {
      dates = late
          ? tr('{0} jour(s) de retard · Pénalité : {1} {2}', [
              loan.daysLate(now),
              penaltyFor(loan.dueAt, now).toStringAsFixed(2),
              LibraryConfig.currency
            ])
          : tr('Retour prévu : {0}', [formatDate(loan.dueAt)]);
    } else {
      dates = tr('Demandé le {0}', [formatDate(loan.requestedAt)]);
    }
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(title: loan.bookTitle, url: loan.coverUrl),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loan.bookTitle,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(showMember ? loan.userName : loan.author),
                    const SizedBox(height: 8),
                    StatusBadge(
                      late ? tr('En retard') : loan.statusLabel,
                      loanColor(loan),
                    ),
                    const SizedBox(height: 8),
                    Text(dates, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ],
        ],
      ),
    );
  }
}

class _OpenLoans extends StatelessWidget {
  final List<Loan> loans;
  const _OpenLoans(this.loans);

  @override
  Widget build(BuildContext context) {
    final service = context.read<LoansProvider>().service;
    final pdf = context.read<PdfService>();
    final catalogue = context.watch<CatalogueProvider>();
    return CenteredList(
      children: [
        if (loans.isEmpty)
          EmptyState(
            icon: Icons.menu_book_rounded,
            title: tr('Aucun prêt en cours'),
            message: tr('Choisis un livre dans le catalogue pour l’emprunter.'),
          ),
        for (final loan in loans)
          LoanCard(
            loan: loan,
            actions: [
              if (loan.isRequested)
                OutlinedButton(
                  onPressed: () => runAction(
                    context,
                    () => service.cancelRequest(loan),
                    success: tr('Demande annulée.'),
                  ),
                  child: Text(tr('Annuler la demande')),
                ),
              if (loan.canRenew(
                DateTime.now(),
                waitingCount: catalogue.byId(loan.bookId)?.waitingCount ?? 0,
              ))
                OutlinedButton(
                  onPressed: () => runAction(
                    context,
                    () => service.renew(loan),
                    success: tr('Prêt prolongé de {0} jours.',
                        [LibraryConfig.renewDays]),
                  ),
                  child: Text(tr('Prolonger')),
                ),
              if (loan.status == 'en_cours')
                FilledButton(
                  onPressed: () => runAction(
                    context,
                    () => service.requestReturn(loan),
                    success:
                        tr('Dépose le livre : un bénévole validera le retour.'),
                  ),
                  child: Text(tr('Rendre')),
                ),
              if (loan.isOut)
                TextButton.icon(
                  onPressed: () =>
                      runAction(context, () => pdf.shareReceipt(loan)),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(tr('Reçu')),
                ),
            ],
          ),
        if (loans.any((l) => l.isOut))
          Panel(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: Text(
              tr(
                  'Pense à rendre tes livres à temps : le retard coûte {0} {1} par jour.',
                  [
                    LibraryConfig.penaltyPerDay.toStringAsFixed(2),
                    LibraryConfig.currency
                  ]),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSecondaryContainer,
              ),
            ),
          ),
      ],
    );
  }
}

Color reservationColor(Reservation reservation) {
  if (reservation.isReady) return const Color(0xFF2E7D5B);
  if (reservation.isWaiting) return const Color(0xFFB26A00);
  return const Color(0xFF5B6B7B);
}

class _Reservations extends StatelessWidget {
  final List<Reservation> reservations;
  const _Reservations(this.reservations);

  @override
  Widget build(BuildContext context) {
    final service = context.read<LoansProvider>().service;
    final sorted = [
      ...reservations.where((r) => r.isOpen),
      ...reservations.where((r) => !r.isOpen),
    ];
    return CenteredList(
      children: [
        if (sorted.isEmpty)
          EmptyState(
            icon: Icons.hourglass_empty_rounded,
            title: tr('Aucune réservation'),
            message: tr(
                'Quand un livre est déjà prêté, tu peux le réserver et entrer dans la file d’attente.'),
          ),
        for (final item in sorted)
          Panel(
            child: Row(
              children: [
                BookCover(title: item.bookTitle, url: item.coverUrl),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.bookTitle,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(item.author),
                      const SizedBox(height: 8),
                      StatusBadge(item.statusLabel, reservationColor(item)),
                      const SizedBox(height: 6),
                      Text(
                        item.isWaiting && item.position > 0
                            ? tr('Position estimée : {0}', [item.position])
                            : tr('Demandé le {0}',
                                [formatDate(item.requestedAt)]),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if (item.isWaiting)
                  IconButton(
                    tooltip: tr('Annuler la réservation'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () async {
                      final ok = await confirm(
                        context,
                        tr('Annuler cette réservation ?'),
                        message: tr('Tu perdras ta place dans la file.'),
                        action: tr('Annuler la réservation'),
                      );
                      if (!ok) return;
                      if (!context.mounted) return;
                      await runAction(
                        context,
                        () => service.cancelReservation(item),
                        success: tr('Réservation annulée.'),
                      );
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _History extends StatelessWidget {
  final List<Loan> loans;
  const _History(this.loans);

  @override
  Widget build(BuildContext context) {
    final pdf = context.read<PdfService>();
    return CenteredList(
      children: [
        if (loans.isEmpty)
          EmptyState(
            icon: Icons.history_rounded,
            title: tr('Historique vide'),
            message: tr('Tes livres rendus apparaîtront ici.'),
          ),
        for (final loan in loans)
          LoanCard(
            loan: loan,
            actions: [
              if (loan.isReturned)
                TextButton.icon(
                  onPressed: () =>
                      runAction(context, () => pdf.shareReceipt(loan)),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(tr('Reçu')),
                ),
            ],
          ),
      ],
    );
  }
}
