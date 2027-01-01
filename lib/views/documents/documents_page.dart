import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../services/file_service.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';
import '../../utils/library_exception.dart';
import '../../widgets/common.dart';

Future<void> openLink(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
    throw const LibraryException('Ce lien n’est pas valide.');
  }
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    throw const LibraryException('Impossible d’ouvrir ce lien.');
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
        if (file == null || !mounted) return;
        final title = await askText(
          context,
          title: 'Titre du document',
          hint: 'Ex. Règlement intérieur',
          action: 'Ajouter',
        );
        if (title == null) return;
        final (url, path) = await _service.upload(file, 'documents');
        await _service.addDocument(title, url, path: path);
      });

  Future<void> _addLink() => runAction(context, () async {
        final title = await askText(
          context,
          title: 'Titre du document',
          hint: 'Ex. Règlement intérieur',
          action: 'Suivant',
        );
        if (title == null || !mounted) return;
        final url = await askText(
          context,
          title: 'Lien du document',
          hint: 'https://…',
          action: 'Ajouter',
        );
        if (url == null) return;
        if (!url.startsWith('https://')) {
          throw const LibraryException('Le lien doit commencer par https://');
        }
        await _service.addDocument(title, url);
      });

  Future<void> _delete(LibraryDocument document) async {
    final ok = await confirm(
      context,
      'Supprimer « ${document.title} » ?',
      action: 'Supprimer',
    );
    if (!ok || !mounted) return;
    await runAction(
      context,
      () => _service.deleteDocument(document),
      success: 'Document supprimé.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final staff = context.watch<AppAuthProvider>().isStaff;
    return Scaffold(
      appBar: AppBar(title: const Text('Documents')),
      body: StreamBuilder<List<LibraryDocument>>(
        stream: _documents,
        builder: (context, snapshot) {
          final documents = snapshot.data ?? const <LibraryDocument>[];
          return CenteredList(
            children: [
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
                        label: const Text('Envoyer un fichier'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _addLink,
                        icon: const Icon(Icons.link_rounded),
                        label: const Text('Ajouter un lien'),
                      ),
                    ],
                  ),
                ),
              if (snapshot.hasError)
                Text(errorMessage(snapshot.error!))
              else if (snapshot.hasData && documents.isEmpty)
                const EmptyState(
                  icon: Icons.folder_open_rounded,
                  title: 'Aucun document',
                  message: 'Le règlement et les formulaires seront ici.',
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
                            tooltip: 'Supprimer',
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
