import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../services/file_service.dart';
import '../../services/library_forms.dart';
import '../../services/pdf_service.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';
import '../../utils/library_exception.dart';
import '../../widgets/common.dart';
import '../../utils/i18n.dart';

Future<void> openLink(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
    throw LibraryException(tr('Ce lien n’est pas valide.'));
  }
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    throw LibraryException(tr('Impossible d’ouvrir ce lien.'));
  }
}

/// Règlement, formulaires et fiches de prêt.
class DocumentsPage extends StatefulWidget {
  const DocumentsPage({super.key});

  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  late final FileService _service = context.read<FileService>();
  late final Stream<List<LibraryDocument>> _documents =
      _service.watchDocuments();

  Future<void> _addFile() => runAction(context, () async {
        final file = await _service.pick(LibraryConfig.documentExtensions);
        if (file == null) return;
        if (!mounted) return;
        final title = await askText(
          context,
          title: tr('Titre du document'),
          hint: tr('Ex. Règlement intérieur'),
          action: tr('Ajouter'),
        );
        if (title == null) return;
        final (url, path) = await _service.upload(file, 'documents');
        await _service.addDocument(title, url, path: path);
      });

  Future<void> _addLink() => runAction(context, () async {
        final title = await askText(
          context,
          title: tr('Titre du document'),
          hint: tr('Ex. Règlement intérieur'),
          action: tr('Suivant'),
        );
        if (title == null) return;
        if (!mounted) return;
        final url = await askText(
          context,
          title: tr('Lien du document'),
          hint: 'https://…',
          action: tr('Ajouter'),
        );
        if (url == null) return;
        if (!url.startsWith('https://')) {
          throw LibraryException(tr('Le lien doit commencer par https://'));
        }
        await _service.addDocument(title, url);
      });

  Future<void> _delete(LibraryDocument document) async {
    final ok = await confirm(
      context,
      tr('Supprimer « {0} » ?', [document.title]),
      action: tr('Supprimer'),
    );
    if (!ok) return;
    if (!mounted) return;
    await runAction(
      context,
      () => _service.deleteDocument(document),
      success: tr('Document supprimé.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final staff = context.watch<AppAuthProvider>().isStaff;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Documents'))),
      body: StreamBuilder<List<LibraryDocument>>(
        stream: _documents,
        builder: (context, snapshot) {
          final documents = snapshot.data ?? <LibraryDocument>[];
          return CenteredList(
            children: [
              SectionTitle(tr('Documents de la bibliothèque')),
              for (final form in libraryForms)
                Panel(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    leading: const Icon(Icons.picture_as_pdf_outlined),
                    title: Text(tr(form.title)),
                    subtitle: Text(tr('PDF à lire ou à imprimer')),
                    trailing: const Icon(Icons.download_rounded),
                    onTap: () => runAction(
                      context,
                      () => context.read<PdfService>().shareForm(form),
                    ),
                  ),
                ),
              SectionTitle(tr('Ajoutés par l’équipe')),
              if (staff)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: _addFile,
                        icon: const Icon(Icons.upload_file_rounded),
                        label: Text(tr('Envoyer un fichier')),
                      ),
                      OutlinedButton.icon(
                        onPressed: _addLink,
                        icon: const Icon(Icons.link_rounded),
                        label: Text(tr('Ajouter un lien')),
                      ),
                    ],
                  ),
                ),
              if (snapshot.hasError)
                Text(errorMessage(snapshot.error!))
              else if (snapshot.hasData && documents.isEmpty)
                EmptyState(
                  icon: Icons.folder_open_rounded,
                  title: tr('Aucun document'),
                  message: tr('Le règlement et les formulaires seront ici.'),
                ),
              for (final document in documents)
                Panel(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: Text(document.title),
                    subtitle: Text(formatDate(document.createdAt)),
                    onTap: () =>
                        runAction(context, () => openLink(document.url)),
                    trailing: staff
                        ? IconButton(
                            tooltip: tr('Supprimer'),
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () => _delete(document),
                          )
                        : const Icon(Icons.open_in_new_rounded),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
