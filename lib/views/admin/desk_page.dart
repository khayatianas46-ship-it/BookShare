import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/admin_provider.dart';
import '../../providers/catalogue_provider.dart';
import '../../services/scan_service.dart';
import '../../widgets/book_widgets.dart';
import '../../widgets/common.dart';
import '../loans/loans_page.dart' show LoanCard;
import '../scan/scan_page.dart';
import 'loans_admin_page.dart' show validateReturn;

/// Comptoir : on scanne un livre, puis on valide un retour ou un prêt.
class DeskPage extends StatefulWidget {
  const DeskPage({super.key});

  @override
  State<DeskPage> createState() => _DeskPageState();
}

class _DeskPageState extends State<DeskPage> {
  String? _bookId;
  String? _memberId;

  Future<void> _scanBook() async {
    final code = await push<String>(context, const ScanPage());
    if (code == null || !mounted) return;
    final book =
        findScannedBook(code, context.read<CatalogueProvider>().books);
    if (book == null) {
      showMessage(context, 'Ce livre n’est pas dans le catalogue.');
      return;
    }
    setState(() => _bookId = book.id);
  }

  Future<void> _scanMember() async {
    final code = await push<String>(
      context,
      const ScanPage(title: 'Scanner une carte de membre'),
    );
    if (code == null || !mounted) return;
    final result = parseScan(code);
    final member = result.kind == ScanKind.member
        ? context.read<AdminProvider>().memberById(result.value)
        : null;
    if (member == null) {
      showMessage(context, 'Carte de membre non reconnue.');
      return;
    }
    setState(() => _memberId = member.id);
  }

  Future<void> _lend(Book book, Member member) async {
    final admin = context.read<AdminProvider>();
    // Si le membre avait déjà fait une demande, on la valide.
    String? requestId;
    for (final loan in admin.requests) {
      if (loan.bookId == book.id && loan.userId == member.id) {
        requestId = loan.id;
      }
    }
    final ok = await runAction(
      context,
      () => admin.loanService.issueLoan(
        bookId: book.id,
        userId: member.id,
        userName: member.name,
        loanId: requestId,
      ),
      success: 'Prêt enregistré pour ${member.name}.',
    );
    if (ok && mounted) {
      setState(() {
        _bookId = null;
        _memberId = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final catalogue = context.watch<CatalogueProvider>();
    final bookId = _bookId;
    final memberId = _memberId;
    final book = bookId == null ? null : catalogue.byId(bookId);
    final member = memberId == null ? null : admin.memberById(memberId);
    final activeMembers = admin.members.where((m) => m.isActive).toList();
    final loans = admin.outLoans.where((l) => l.bookId == book?.id).toList();
    final alreadyHas = loans.any((l) => l.userId == member?.id);
    final hasReady = admin.reservations.any(
      (r) => r.isReady && r.bookId == book?.id && r.userId == member?.id,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Comptoir')),
      body: CenteredList(
        children: [
          const SectionTitle('1. Le livre'),
          if (book != null)
            BookItem(
              book: book,
              onTap: _scanBook,
              trailing: const Icon(Icons.refresh_rounded),
            )
          else
            FilledButton.icon(
              onPressed: _scanBook,
              icon: const Icon(Icons.qr_code_scanner_rounded),
              label: const Text('Scanner le livre'),
            ),
          if (book != null) ...[
            if (loans.isNotEmpty) const SectionTitle('Retour'),
            for (final loan in loans)
              LoanCard(
                loan: loan,
                showMember: true,
                actions: [
                  FilledButton(
                    onPressed: () =>
                        validateReturn(context, admin.loanService, loan),
                    child: const Text('Valider le retour'),
                  ),
                ],
              ),
            const SectionTitle('2. Le membre'),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey(memberId),
                    value: activeMembers.any((m) => m.id == memberId)
                        ? memberId
                        : null,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Choisir un membre'),
                    items: [
                      for (final m in activeMembers)
                        DropdownMenuItem(value: m.id, child: Text(m.name)),
                    ],
                    onChanged: (value) => setState(() => _memberId = value),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  tooltip: 'Scanner la carte',
                  onPressed: _scanMember,
                  icon: const Icon(Icons.badge_outlined),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (member != null && !member.isActive)
              const Text('Ce membre n’est pas actif : prêt impossible.')
            else if (alreadyHas)
              const Text('Ce membre a déjà ce livre.')
            else if (book.availableCopies <= 0 && !hasReady)
              const Text('Aucun exemplaire disponible pour un prêt.')
            else
              FilledButton(
                onPressed: member == null ? null : () => _lend(book, member),
                child: const Text('Enregistrer le prêt'),
              ),
          ],
        ],
      ),
    );
  }
}
