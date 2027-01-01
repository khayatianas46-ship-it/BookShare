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
      title: 'Signaler un livre endommagé',
      hint: 'Décris le problème (page déchirée, tache…)',
    );
    if (details == null || !context.mounted) return;
    await runAction(
      context,
      () => service.report(
        type: 'livre',
        targetPath: 'books/${book.id}',
        subject: book.title,
        details: details,
        reporter: member,
      ),
      success: 'Merci, l’équipe est prévenue.',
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
        body: const CenteredList(
          children: [
            EmptyState(
              icon: Icons.menu_book_rounded,
              title: 'Livre introuvable',
              message: 'Il a peut-être été retiré du catalogue.',
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fiche livre'),
        actions: [
          if (auth.isStaff) ...[
            IconButton(
              tooltip: 'QR code du livre',
              icon: const Icon(Icons.qr_code_2_rounded),
              onPressed: () => showQr(context, book.title, book.qrCode),
            ),
            IconButton(
              tooltip: 'Modifier',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => push<void>(context, BookFormPage(book: book)),
            ),
          ],
          if (auth.isActive && member != null)
            IconButton(
              tooltip: 'Signaler un livre endommagé',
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
            const SectionTitle('À propos du livre'),
            Text(book.summary, style: const TextStyle(height: 1.5)),
          ],
          const SectionTitle('Informations'),
          Panel(
            child: Column(
              children: [
                _InfoLine('Genre', book.category),
                if (book.isbn.isNotEmpty) _InfoLine('ISBN', book.isbn),
                _InfoLine(
                  'Exemplaires',
                  '${book.availableCopies} sur ${book.totalCopies}',
                ),
                if (book.waitingCount > 0)
                  _InfoLine('File d’attente', '${book.waitingCount} pers.'),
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
      info = 'Connecte-toi depuis l’onglet Profil pour emprunter ce livre.';
    } else if (member.isSuspended) {
      info = 'Ton compte est suspendu. Contacte la bibliothèque.';
    } else if (!member.isActive) {
      info = member.status == 'en_attente'
          ? 'Ton adhésion est en cours de validation.'
          : 'Fais ta demande d’adhésion depuis l’onglet Profil pour emprunter.';
    } else if (loan != null) {
      info = '${loan.statusLabel}. Retrouve ce livre dans Mes emprunts.';
    } else if (reservation != null) {
      info = reservation.isReady
          ? 'Ce livre est mis de côté pour toi : passe le chercher.'
          : 'Réservé. Position estimée : ${reservation.position}.';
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
                      'Demande envoyée. Un bénévole va la valider.',
                    )
                  : _run(
                      () => loans.reserve(book, member),
                      'Réservation enregistrée !',
                    ),
          icon: Icon(
            available
                ? Icons.bookmark_add_outlined
                : Icons.hourglass_empty_rounded,
          ),
          label: Text(
            available ? 'Emprunter ce livre' : 'Réserver (file d’attente)',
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
          child: const Text('Fermer'),
        ),
      ],
    ),
  );
}
