import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalogue_provider.dart';
import '../../providers/loans_provider.dart';
import '../../services/scan_service.dart';
import '../../services/stats_service.dart';
import '../../utils/constants.dart';
import '../../widgets/book_widgets.dart';
import '../../widgets/common.dart';
import '../catalogue/book_page.dart';
import '../scan/scan_page.dart';

/// Accueil : recherche, recommandations, nouveautés et catalogue complet.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  Future<void> _scan(BuildContext context) async {
    final code = await push<String>(context, const ScanPage());
    if (code == null || !context.mounted) return;
    final book =
        findScannedBook(code, context.read<CatalogueProvider>().books);
    if (book == null) {
      showMessage(context, 'Ce livre n’est pas dans le catalogue.');
    } else {
      push<void>(context, BookPage(bookId: book.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalogue = context.watch<CatalogueProvider>();
    final member = context.watch<AppAuthProvider>().member;
    final loans = context.watch<LoansProvider>().loans;
    final books = catalogue.filtered;
    final recommended = member == null
        ? <Book>[]
        : recommendBooks(
            books: catalogue.books,
            favoriteGenres: member.favoriteGenres,
            loans: loans,
          );

    void open(Book book) => push<void>(context, BookPage(bookId: book.id));

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.maxWidth > 1040
            ? (constraints.maxWidth - 1000) / 2
            : 20.0;
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(side, 8, side, 0),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  PageHeader(
                    title: member == null
                        ? 'Bienvenue !'
                        : 'Bonjour, ${member.name.split(' ').first} 👋',
                    subtitle: 'Prêt à découvrir ta prochaine lecture ?',
                  ),
                  TextField(
                    onChanged: catalogue.setQuery,
                    decoration: InputDecoration(
                      hintText: 'Titre, auteur, genre, ISBN…',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: IconButton(
                        tooltip: 'Scanner un livre',
                        onPressed: () => _scan(context),
                        icon: const Icon(Icons.qr_code_scanner_rounded),
                      ),
                    ),
                  ),
                  const SectionTitle('Explorer par catégorie'),
                  _CategoryBar(catalogue),
                  if (catalogue.limited && catalogue.books.isNotEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 14),
                      child: Panel(
                        child: Row(
                          children: [
                            Icon(Icons.info_outline_rounded),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Aperçu du catalogue. Crée un compte pour '
                                'tout voir et emprunter.',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (!catalogue.isFiltering) ...[
                    if (recommended.isNotEmpty) ...[
                      const SectionTitle('Recommandé pour toi'),
                      _BookStrip(books: recommended, onOpen: open),
                    ],
                    if (catalogue.books.isNotEmpty) ...[
                      const SectionTitle('Nouveautés'),
                      _BookStrip(books: catalogue.newest, onOpen: open),
                    ],
                  ],
                  Row(
                    children: [
                      const Expanded(child: SectionTitle('Tous les livres')),
                      Text('${books.length} livre(s)'),
                    ],
                  ),
                  if (catalogue.error != null)
                    EmptyState(
                      icon: Icons.cloud_off_rounded,
                      title: 'Catalogue indisponible',
                      message: catalogue.error!,
                    )
                  else if (catalogue.loading)
                    const Padding(
                      padding: EdgeInsets.all(30),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (books.isEmpty)
                    EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'Aucun livre trouvé',
                      message: catalogue.books.isEmpty
                          ? 'Le catalogue est encore vide.'
                          : 'Essaie un autre titre ou une autre catégorie.',
                    ),
                ]),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(side, 0, side, 24),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 520,
                  mainAxisExtent: 134,
                  crossAxisSpacing: 12,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) =>
                      BookItem(book: books[i], onTap: () => open(books[i])),
                  childCount: books.length,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CategoryBar extends StatelessWidget {
  final CatalogueProvider catalogue;
  const _CategoryBar(this.catalogue);

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: const Text('Disponibles'),
                selected: catalogue.onlyAvailable,
                onSelected: (_) => catalogue.toggleAvailable(),
              ),
            ),
            for (final category in <String?>[null, ...bookCategories])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(category ?? 'Tous'),
                  selected: catalogue.category == category,
                  onSelected: (_) => catalogue.setCategory(category),
                ),
              ),
          ],
        ),
      );
}

class _BookStrip extends StatelessWidget {
  final List<Book> books;
  final void Function(Book book) onOpen;
  const _BookStrip({required this.books, required this.onOpen});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final book in books)
              BookTile(book: book, onTap: () => onOpen(book)),
          ],
        ),
      );
}
