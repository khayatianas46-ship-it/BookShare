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
import '../../utils/i18n.dart';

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
  if (!ok) return;
  if (!context.mounted) return;
  showMessage(
    context,
    penalty > 0
        ? tr('Retour validé. Pénalité : {0} {1}.',
            [penalty.toStringAsFixed(2), LibraryConfig.currency])
        : tr('Retour validé.'),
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
          title: Text(tr('Emprunts et réservations')),
          bottom: TabBar(
            tabs: [
              Tab(text: tr('Demandes ({0})', [admin.requests.length])),
              Tab(text: tr('Prêts ({0})', [admin.outLoans.length])),
              Tab(text: tr('Réservés ({0})', [admin.openReservations.length])),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            CenteredList(
              children: [
                if (admin.requests.isEmpty)
                  EmptyState(
                    icon: Icons.inbox_outlined,
                    title: tr('Aucune demande'),
                    message: tr('Les demandes d’emprunt apparaîtront ici.'),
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
                          success: tr('Prêt validé.'),
                        ),
                        child: Text(tr('Valider le prêt')),
                      ),
                      OutlinedButton(
                        onPressed: () => runAction(
                          context,
                          () => service.refuseLoan(loan),
                          success: tr('Demande refusée.'),
                        ),
                        child: Text(tr('Refuser')),
                      ),
                    ],
                  ),
              ],
            ),
            CenteredList(
              children: [
                if (admin.outLoans.isEmpty)
                  EmptyState(
                    icon: Icons.done_all_rounded,
                    title: tr('Aucun prêt en cours'),
                    message: tr('Tous les livres sont à la bibliothèque.'),
                  ),
                for (final loan in admin.outLoans)
                  LoanCard(
                    loan: loan,
                    showMember: true,
                    actions: [
                      FilledButton(
                        onPressed: () => validateReturn(context, service, loan),
                        child: Text(tr('Valider le retour')),
                      ),
                    ],
                  ),
              ],
            ),
            CenteredList(
              children: [
                if (admin.openReservations.isEmpty)
                  EmptyState(
                    icon: Icons.hourglass_empty_rounded,
                    title: tr('Aucune réservation'),
                    message: tr('Les files d’attente apparaîtront ici.'),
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
    final book = context.watch<CatalogueProvider>().byId(reservation.bookId);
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
                ? tr('En attente · n° {0}', [reservation.position])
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
                    success: tr('Livre remis, prêt enregistré.'),
                  ),
                  child: Text(tr('Remettre le livre')),
                ),
              if (canServe)
                FilledButton(
                  onPressed: () => runAction(
                    context,
                    () => service.serveNext(reservation.bookId),
                    success:
                        tr('Livre mis de côté pour le premier de la file.'),
                  ),
                  child: Text(tr('Servir la file')),
                ),
              OutlinedButton(
                onPressed: () => runAction(
                  context,
                  () => service.refuseReservation(reservation),
                  success: tr('Réservation fermée.'),
                ),
                child:
                    Text(reservation.isReady ? tr('Libérer') : tr('Refuser')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
