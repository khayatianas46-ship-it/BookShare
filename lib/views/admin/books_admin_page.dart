import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/catalogue_provider.dart';
import '../../widgets/book_widgets.dart';
import '../../widgets/common.dart';
import 'book_form_page.dart';
import '../../utils/i18n.dart';

class BooksAdminPage extends StatefulWidget {
  const BooksAdminPage({super.key});

  @override
  State<BooksAdminPage> createState() => _BooksAdminPageState();
}

class _BooksAdminPageState extends State<BooksAdminPage> {
  String _query = '';
  bool _importing = false;

  Future<void> _import() async {
    final service = context.read<CatalogueProvider>().service;
    setState(() => _importing = true);
    await runAction(
      context,
      service.importSamples,
      success: tr('Livres d’exemple ajoutés.'),
    );
    if (mounted) setState(() => _importing = false);
  }

  Future<void> _delete(Book book) async {
    final service = context.read<CatalogueProvider>().service;
    final ok = await confirm(
      context,
      tr('Supprimer « {0} » ?', [book.title]),
      message: tr('Cette action est définitive.'),
      action: tr('Supprimer'),
    );
    if (!ok) return;
    if (!mounted) return;
    await runAction(
      context,
      () => service.deleteBook(book),
      success: tr('Livre supprimé.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalogue = context.watch<CatalogueProvider>();
    final books = catalogue.books.where((b) => b.matches(_query)).toList();
    return Scaffold(
      appBar: AppBar(title: Text(tr('Catalogue'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => push<void>(context, const BookFormPage()),
        icon: const Icon(Icons.add_rounded),
        label: Text(tr('Ajouter un livre')),
      ),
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
          if (!catalogue.loading && catalogue.books.isEmpty)
            EmptyState(
              icon: Icons.library_add_rounded,
              title: tr('Catalogue vide'),
              message: tr(
                  'Ajoute un livre, ou importe une dizaine d’exemples pour commencer.'),
              action: OutlinedButton(
                onPressed: _importing ? null : _import,
                child: Text(tr('Importer les exemples')),
              ),
            ),
          for (final book in books)
            BookItem(
              book: book,
              onTap: () => push<void>(context, BookFormPage(book: book)),
              trailing: IconButton(
                tooltip: tr('Supprimer'),
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => _delete(book),
              ),
            ),
          const SizedBox(height: 70),
        ],
      ),
    );
  }
}
