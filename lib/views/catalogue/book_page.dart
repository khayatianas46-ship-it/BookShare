import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalogue_provider.dart';
import '../../providers/loans_provider.dart';
import '../../services/moderation_service.dart';
import '../../widgets/book_widgets.dart';
import '../../widgets/common.dart';
import '../admin/book_form_page.dart';
import 'reviews_section.dart';
import '../../utils/i18n.dart';

/// Fiche d'un livre : détails, emprunt, réservation, avis.
class BookPage extends StatelessWidget {
  final String bookId;
  const BookPage({super.key, required this.bookId});

  Future<void> _reportDamage(
    BuildContext context,
    Book book,
    Member member,
  ) async {
    final service = context.read<ModerationService>();
    final details = await askText(
      context,
      title: tr('Signaler un livre endommagé'),
      hint: tr('Décris le problème (page déchirée, tache…)'),
    );
    if (details == null) return;
    if (!context.mounted) return;
    await runAction(
      context,
      () => service.report(
        type: 'livre',
        targetPath: 'books/${book.id}',
        subject: book.title,
        details: details,
        reporter: member,
      ),
      success: tr('Merci, l’équipe est prévenue.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final book = context.watch<CatalogueProvider>().byId(bookId);
    final auth = context.watch<AppAuthProvider>();
    final member = auth.member;

    if (book == null) {
      return Scaffold(
        appBar: AppBar(),
        body: CenteredList(
          children: [
            EmptyState(
              icon: Icons.menu_book_rounded,
              title: tr('Livre introuvable'),
              message: tr('Il a peut-être été retiré du catalogue.'),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Fiche livre')),
        actions: [
          if (auth.isStaff) ...[
            IconButton(
              tooltip: tr('QR code du livre'),
              icon: const Icon(Icons.qr_code_2_rounded),
              onPressed: () => showQr(context, book.title, book.qrCode),
            ),
            IconButton(
              tooltip: tr('Modifier'),
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => push<void>(context, BookFormPage(book: book)),
            ),
          ],
          if (auth.isActive && member != null)
            IconButton(
              tooltip: tr('Signaler un livre endommagé'),
              icon: const Icon(Icons.report_outlined),
              onPressed: () => _reportDamage(context, book, member),
            ),
        ],
      ),
      body: CenteredList(
        children: [
          Panel(
            child: Column(
              children: [
                BookCover(title: book.title, url: book.coverUrl, width: 130),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: Text(
                    book.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(book.author, textAlign: TextAlign.center),
                const SizedBox(height: 10),
                AvailabilityBadge(book),
              ],
            ),
          ),
          _BookActions(book: book),
          if (book.summary.isNotEmpty) ...[
            SectionTitle(tr('À propos du livre')),
            Text(book.summary, style: const TextStyle(height: 1.5)),
          ],
          SectionTitle(tr('Informations')),
          Panel(
            child: Column(
              children: [
                _InfoLine(tr('Genre'), tr(book.category)),
                if (book.isbn.isNotEmpty) _InfoLine('ISBN', book.isbn),
                _InfoLine(
                  tr('Exemplaires'),
                  tr('{0} sur {1}', [book.availableCopies, book.totalCopies]),
                ),
                if (book.waitingCount > 0)
                  _InfoLine(tr('File d’attente'),
                      tr('{0} pers.', [book.waitingCount])),
              ],
            ),
          ),
          if (book.tags.isNotEmpty)
            Wrap(
              spacing: 8,
              children: [for (final tag in book.tags) Chip(label: Text(tag))],
            ),
          ReviewsSection(book: book),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;
  const _InfoLine(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(child: Text(value, textAlign: TextAlign.end)),
          ],
        ),
      );
}

/// Bouton principal, selon la disponibilité et la situation du membre.
class _BookActions extends StatefulWidget {
  final Book book;
  const _BookActions({required this.book});

  @override
  State<_BookActions> createState() => _BookActionsState();
}

class _BookActionsState extends State<_BookActions> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String success) async {
    setState(() => _busy = true);
    await runAction(context, action, success: success);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final member = context.watch<AppAuthProvider>().member;
    final loans = context.watch<LoansProvider>();
    final loan = loans.openLoanFor(book.id);
    final reservation = loans.openReservationFor(book.id);

    String? info;
    if (member == null) {
      info = tr('Connecte-toi depuis l’onglet Profil pour emprunter ce livre.');
    } else if (member.isSuspended) {
      info = tr('Ton compte est suspendu. Contacte la bibliothèque.');
    } else if (!member.isActive) {
      info = member.status == 'en_attente'
          ? tr('Ton adhésion est en cours de validation.')
          : tr(
              'Fais ta demande d’adhésion depuis l’onglet Profil pour emprunter.');
    } else if (loan != null) {
      info =
          tr('{0}. Retrouve ce livre dans Mes emprunts.', [loan.statusLabel]);
    } else if (reservation != null) {
      info = reservation.isReady
          ? tr('Ce livre est mis de côté pour toi : passe le chercher.')
          : tr('Réservé. Position estimée : {0}.', [reservation.position]);
    }
    if (info != null || member == null) {
      return Panel(
        color: Theme.of(context).colorScheme.primaryContainer,
        child: Text(
          info ?? '',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
      );
    }

    final available = book.availableCopies > 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _busy
              ? null
              : () => available
                  ? _run(
                      () => loans.borrow(book, member),
                      tr('Demande envoyée. Un bénévole va la valider.'),
                    )
                  : _run(
                      () => loans.reserve(book, member),
                      tr('Réservation enregistrée !'),
                    ),
          icon: Icon(
            available
                ? Icons.bookmark_add_outlined
                : Icons.hourglass_empty_rounded,
          ),
          label: Text(
            available
                ? tr('Emprunter ce livre')
                : tr('Réserver (file d’attente)'),
          ),
        ),
      ),
    );
  }
}

/// Affiche un QR code sur fond blanc, lisible aussi en mode sombre.
void showQr(BuildContext context, String title, String data) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 240,
        height: 240,
        child: QrImageView(data: data, backgroundColor: Colors.white),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(tr('Fermer')),
        ),
      ],
    ),
  );
}
