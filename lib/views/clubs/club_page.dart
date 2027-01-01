import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalogue_provider.dart';
import '../../providers/clubs_provider.dart';
import '../../utils/i18n.dart';
import '../../widgets/book_widgets.dart';
import '../../widgets/common.dart';
import '../catalogue/book_page.dart';

/// Un club : ses membres et sa liste de lecture partagée.
class ClubPage extends StatelessWidget {
  final String clubId;
  const ClubPage({super.key, required this.clubId});

  Future<void> _addBook(BuildContext context, ReadingClub club) async {
    final service = context.read<ClubsProvider>().service;
    if (club.isFull) {
      showMessage(
        context,
        tr('La liste est complète ({0} livres maximum).', [
          ReadingClub.maxBooks,
        ]),
      );
      return;
    }
    final books = context
        .read<CatalogueProvider>()
        .books
        .where((b) => !club.bookIds.contains(b.id))
        .toList();
    final book = await push<Book>(context, _BookPicker(books));
    if (book == null) return;
    if (!context.mounted) return;
    await runAction(
      context,
      () => service.addBook(club.id, book.id),
      success: tr('Livre ajouté à la liste.'),
    );
  }

  Future<void> _delete(BuildContext context, ReadingClub club) async {
    final service = context.read<ClubsProvider>().service;
    final ok = await confirm(
      context,
      tr('Supprimer « {0} » ?', [club.name]),
      message: tr('Cette action est définitive.'),
      action: tr('Supprimer'),
    );
    if (!ok) return;
    if (!context.mounted) return;
    final done = await runAction(
      context,
      () => service.delete(club.id),
      success: tr('Club supprimé.'),
    );
    if (done && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final uid = auth.member?.id ?? '';
    final provider = context.watch<ClubsProvider>();
    final catalogue = context.watch<CatalogueProvider>();
    final club = provider.byId(clubId);

    if (club == null) {
      return Scaffold(
        appBar: AppBar(),
        body: CenteredList(
          children: [
            EmptyState(
              icon: Icons.groups_2_outlined,
              title: tr('Club introuvable'),
              message: tr('Il a peut-être été supprimé.'),
            ),
          ],
        ),
      );
    }

    final joined = club.hasMember(uid) && auth.isActive;
    // Un livre retiré du catalogue n'est plus affiché.
    final books = club.bookIds.map(catalogue.byId).whereType<Book>().toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(club.name),
        actions: [
          if (club.isOwner(uid) || auth.isStaff)
            IconButton(
              tooltip: tr('Supprimer le club'),
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _delete(context, club),
            ),
        ],
      ),
      body: CenteredList(
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (club.description.isNotEmpty) ...[
                  Text(club.description, style: const TextStyle(height: 1.4)),
                  const SizedBox(height: 10),
                ],
                Text(tr('Créé par {0}', [club.ownerName])),
                Text(
                  tr('{0} membre(s) · {1} livre(s)', [
                    club.memberIds.length,
                    books.length,
                  ]),
                ),
                const SizedBox(height: 12),
                if (!club.hasMember(uid))
                  FilledButton(
                    onPressed: auth.isActive
                        ? () => runAction(
                              context,
                              () => provider.service.join(club.id, uid),
                              success: tr('Tu as rejoint le club.'),
                            )
                        : null,
                    child: Text(
                      tr(
                        auth.isActive
                            ? 'Rejoindre'
                            : 'Réservé aux membres actifs',
                      ),
                    ),
                  )
                else if (!club.isOwner(uid))
                  OutlinedButton(
                    onPressed: () => runAction(
                      context,
                      () => provider.service.leave(club.id, uid),
                      success: tr('Tu as quitté le club.'),
                    ),
                    child: Text(tr('Quitter')),
                  ),
              ],
            ),
          ),
          SectionTitle(tr('Liste de lecture')),
          if (joined)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: OutlinedButton.icon(
                onPressed: () => _addBook(context, club),
                icon: const Icon(Icons.add_rounded),
                label: Text(tr('Ajouter un livre')),
              ),
            ),
          if (books.isEmpty) Text(tr('La liste est vide.')),
          for (final book in books)
            BookItem(
              book: book,
              onTap: () => push<void>(context, BookPage(bookId: book.id)),
              trailing: joined
                  ? IconButton(
                      tooltip: tr('Retirer de la liste'),
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => runAction(
                        context,
                        () => provider.service.removeBook(club.id, book.id),
                        success: tr('Livre retiré de la liste.'),
                      ),
                    )
                  : null,
            ),
        ],
      ),
    );
  }
}

class _BookPicker extends StatefulWidget {
  final List<Book> books;
  const _BookPicker(this.books);

  @override
  State<_BookPicker> createState() => _BookPickerState();
}

class _BookPickerState extends State<_BookPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Ajouter un livre'))),
        body: CenteredList(
          children: [
            TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: tr('Rechercher un livre'),
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 14),
            for (final book in widget.books.where((b) => b.matches(_query)))
              BookItem(book: book, onTap: () => Navigator.pop(context, book)),
          ],
        ),
      );
}
