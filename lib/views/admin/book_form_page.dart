import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/catalogue_provider.dart';
import '../../services/file_service.dart';
import '../../services/scan_service.dart';
import '../../utils/constants.dart';
import '../../utils/library_exception.dart';
import '../../widgets/book_widgets.dart';
import '../../widgets/common.dart';
import '../scan/scan_page.dart';
import '../../utils/i18n.dart';

/// Ajout et modification d'un livre.
class BookFormPage extends StatefulWidget {
  final Book? book;
  const BookFormPage({super.key, this.book});

  @override
  State<BookFormPage> createState() => _BookFormPageState();
}

class _BookFormPageState extends State<BookFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.book?.title);
  late final _author = TextEditingController(text: widget.book?.author);
  late final _isbn = TextEditingController(text: widget.book?.isbn);
  late final _barcode = TextEditingController(text: widget.book?.barcode);
  late final _summary = TextEditingController(text: widget.book?.summary);
  late final _tags = TextEditingController(text: widget.book?.tags.join(', '));
  late final _cover = TextEditingController(text: widget.book?.coverUrl);
  late final _copies =
      TextEditingController(text: '${widget.book?.totalCopies ?? 1}');
  late String _category = widget.book?.category ?? bookCategories.first;
  bool _busy = false;

  @override
  void dispose() {
    for (final controller in [
      _title,
      _author,
      _isbn,
      _barcode,
      _summary,
      _tags,
      _cover,
      _copies,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<bool> _run(Future<void> Function() action, {String? success}) async {
    setState(() => _busy = true);
    final ok = await runAction(context, action, success: success);
    if (mounted) setState(() => _busy = false);
    return ok;
  }

  Future<void> _scan() async {
    final code = await push<String>(
      context,
      ScanPage(title: tr('Scanner l’ISBN')),
    );
    if (code == null) return;
    if (!mounted) return;
    final result = parseScan(code);
    if (result.kind == ScanKind.isbn) {
      _isbn.text = result.value;
      await _lookup();
    } else {
      _barcode.text = code;
    }
  }

  /// Remplit la fiche avec les informations trouvées en ligne.
  Future<void> _lookup() async {
    final service = context.read<CatalogueProvider>().service;
    await _run(() async {
      final found = await service.lookupIsbn(_isbn.text);
      if (found == null) {
        throw LibraryException(
          tr('Livre introuvable en ligne. Complète la fiche à la main.'),
        );
      }
      if (!mounted) return;
      if (found.title.isNotEmpty) _title.text = found.title;
      if (found.author.isNotEmpty) _author.text = found.author;
      if (found.summary.isNotEmpty) _summary.text = found.summary;
      if (found.coverUrl.isNotEmpty) _cover.text = found.coverUrl;
    });
  }

  Future<void> _uploadCover() async {
    final files = context.read<FileService>();
    await _run(() async {
      final file = await files.pick(LibraryConfig.imageExtensions);
      if (file == null) return;
      final (url, _) = await files.upload(file, 'couvertures');
      if (mounted) _cover.text = url;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final service = context.read<CatalogueProvider>().service;
    final book = Book(
      id: widget.book?.id ?? '',
      title: _title.text.trim(),
      author: _author.text.trim(),
      isbn: _isbn.text.replaceAll(RegExp(r'[\s-]'), ''),
      barcode: _barcode.text.trim(),
      category: _category,
      summary: _summary.text.trim(),
      tags: _tags.text
          .split(',')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList(),
      coverUrl: _cover.text.trim(),
      totalCopies: int.parse(_copies.text),
    );
    final ok = await _run(
      () => book.id.isEmpty ? service.addBook(book) : service.updateBook(book),
      success: tr('Livre enregistré.'),
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    final categories = [
      ...bookCategories,
      if (!bookCategories.contains(_category)) _category,
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.book == null
              ? tr('Ajouter un livre')
              : tr('Modifier le livre'),
        ),
        actions: [
          IconButton(
            tooltip: tr('Scanner l’ISBN'),
            onPressed: _busy ? null : _scan,
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: CenteredList(
          children: [
            if (_busy) const LinearProgressIndicator(),
            gap,
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _isbn,
                    decoration: const InputDecoration(
                      labelText: 'ISBN',
                      hintText: '978…',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: _busy ? null : _lookup,
                  child: Text(tr('Remplir')),
                ),
              ],
            ),
            gap,
            TextFormField(
              controller: _title,
              decoration: InputDecoration(labelText: tr('Titre du livre')),
              validator: requiredField,
            ),
            gap,
            TextFormField(
              controller: _author,
              decoration: InputDecoration(labelText: tr('Auteur')),
              validator: requiredField,
            ),
            gap,
            DropdownButtonFormField<String>(
              value: _category,
              decoration: InputDecoration(labelText: tr('Genre')),
              items: [
                for (final category in categories)
                  DropdownMenuItem(value: category, child: Text(tr(category))),
              ],
              onChanged: (value) =>
                  setState(() => _category = value ?? _category),
            ),
            gap,
            TextFormField(
              controller: _copies,
              keyboardType: TextInputType.number,
              decoration:
                  InputDecoration(labelText: tr('Nombre d’exemplaires')),
              validator: (value) => (int.tryParse(value ?? '') ?? 0) < 1
                  ? tr('Saisis un nombre supérieur à zéro.')
                  : null,
            ),
            gap,
            TextFormField(
              controller: _barcode,
              decoration: InputDecoration(
                labelText: tr('Code-barres interne (facultatif)'),
              ),
            ),
            gap,
            TextFormField(
              controller: _summary,
              maxLines: 4,
              decoration: InputDecoration(labelText: tr('Résumé')),
            ),
            gap,
            TextFormField(
              controller: _tags,
              decoration: InputDecoration(
                labelText: tr('Tags, séparés par des virgules'),
              ),
            ),
            SectionTitle(tr('Couverture')),
            ListenableBuilder(
              listenable: Listenable.merge([_cover, _title]),
              builder: (context, _) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BookCover(
                    title: _title.text,
                    url: _cover.text.trim(),
                    width: 80,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextFormField(
                          controller: _cover,
                          decoration: InputDecoration(
                            labelText: tr('Lien de l’image'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: _busy ? null : _uploadCover,
                          icon: const Icon(Icons.image_outlined),
                          label: Text(tr('Importer une image')),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: Text(tr('Enregistrer le livre')),
            ),
          ],
        ),
      ),
    );
  }
}
