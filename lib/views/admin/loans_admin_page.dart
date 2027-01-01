import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/admin_provider.dart';
import '../../providers/catalogue_provider.dart';
import '../../services/loan_service.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import '../loans/loans_page.dart' show LoanCard, reservationColor;

/// Valide un retour et annonce la pénalité éventuelle.
Future<void> validateReturn(
  BuildContext context,
  LoanService service,
  Loan loan,
) async {
  var penalty = 0.0;
  final ok = await runAction(context, () async {
    penalty = await service.validateReturn(loan);
  });
  if (!ok || !context.mounted) return;
  showMessage(
    context,
    penalty > 0
        ? 'Retour validé. Pénalité : ${penalty.toStringAsFixed(2)} '
            '${LibraryConfig.currency}.'
        : 'Retour validé.',
  );
}

class LoansAdminPage extends StatelessWidget {
  const LoansAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final service = admin.loanService;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Emprunts et réservations'),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Demandes (${admin.requests.length})'),
              Tab(text: 'Prêts (${admin.outLoans.length})'),
              Tab(text: 'Réservés (${admin.openReservations.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            CenteredList(
              children: [
                if (admin.requests.isEmpty)
                  const EmptyState(
                    icon: Icons.inbox_outlined,
                    title: 'Aucune demande',
                    message: 'Les demandes d’emprunt apparaîtront ici.',
                  ),
                for (final loan in admin.requests)
                  LoanCard(
                    loan: loan,
                    showMember: true,
                    actions: [
                      FilledButton(
                        onPressed: () => runAction(
                          context,
                          () => service.issueLoan(
                            bookId: loan.bookId,
                            userId: loan.userId,
                            userName: loan.userName,
                            loanId: loan.id,
                          ),
                          success: 'Prêt validé.',
                        ),
                        child: const Text('Valider le prêt'),
                      ),
                      OutlinedButton(
                        onPressed: () => runAction(
                          context,
                          () => service.refuseLoan(loan),
                          success: 'Demande refusée.',
                        ),
                        child: const Text('Refuser'),
                      ),
                    ],
                  ),
              ],
            ),
            CenteredList(
              children: [
                if (admin.outLoans.isEmpty)
                  const EmptyState(
                    icon: Icons.done_all_rounded,
                    title: 'Aucun prêt en cours',
                    message: 'Tous les livres sont à la bibliothèque.',
                  ),
                for (final loan in admin.outLoans)
                  LoanCard(
                    loan: loan,
                    showMember: true,
                    actions: [
                      FilledButton(
                        onPressed: () => validateReturn(context, service, loan),
                        child: const Text('Valider le retour'),
                      ),
                    ],
                  ),
              ],
            ),
            CenteredList(
              children: [
                if (admin.openReservations.isEmpty)
                  const EmptyState(
                    icon: Icons.hourglass_empty_rounded,
                    title: 'Aucune réservation',
                    message: 'Les files d’attente apparaîtront ici.',
                  ),
                for (final item in admin.openReservations)
                  _ReservationCard(item, service),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReservationCard extends StatelessWidget {
  final Reservation reservation;
  final LoanService service;
  const _ReservationCard(this.reservation, this.service);

  @override
  Widget build(BuildContext context) {
    final book =
        context.watch<CatalogueProvider>().byId(reservation.bookId);
    final canServe =
        reservation.isWaiting && book != null && book.availableCopies > 0;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            reservation.bookTitle,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(
            '${reservation.userName} · ${formatDate(reservation.requestedAt)}',
          ),
          const SizedBox(height: 8),
          StatusBadge(
            reservation.isWaiting && reservation.position > 0
                ? 'En attente · n° ${reservation.position}'
                : reservation.statusLabel,
            reservationColor(reservation),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (reservation.isReady)
                FilledButton(
                  onPressed: () => runAction(
                    context,
                    () => service.issueLoan(
                      bookId: reservation.bookId,
                      userId: reservation.userId,
                      userName: reservation.userName,
                    ),
                    success: 'Livre remis, prêt enregistré.',
                  ),
                  child: const Text('Remettre le livre'),
                ),
              if (canServe)
                FilledButton(
                  onPressed: () => runAction(
                    context,
                    () => service.serveNext(reservation.bookId),
                    success: 'Livre mis de côté pour le premier de la file.',
                  ),
                  child: const Text('Servir la file'),
                ),
              OutlinedButton(
                onPressed: () => runAction(
                  context,
                  () => service.refuseReservation(reservation),
                  success: 'Réservation fermée.',
                ),
                child: Text(reservation.isReady ? 'Libérer' : 'Refuser'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
