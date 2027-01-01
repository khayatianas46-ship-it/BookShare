import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/activity_providers.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/notification_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import '../chat/chat_page.dart';
import '../documents/documents_page.dart' show openLink;
import '../../utils/i18n.dart';

class MembersAdminPage extends StatefulWidget {
  const MembersAdminPage({super.key});

  @override
  State<MembersAdminPage> createState() => _MembersAdminPageState();
}

class _MembersAdminPageState extends State<MembersAdminPage> {
  String _query = '';

  Future<void> _setStatus(Member member, String status) async {
    final service = context.read<AdminProvider>().authService;
    final notifications = context.read<NotificationService>();
    const texts = {
      'actif': 'Ton adhésion est active. Bonne lecture !',
      'refuse': 'Ta demande d’adhésion a été refusée.',
      'suspendu': 'Ton compte est suspendu. Contacte la bibliothèque.',
    };
    await runAction(
      context,
      () async {
        await service.setStatus(member.id, status);
        await notifications.notify(
          member.id,
          title: 'Adhésion',
          body: texts[status] ?? '',
          type: 'adhesion',
        );
      },
      success: tr('Membre mis à jour.'),
    );
  }

  Future<void> _write(Member member) async {
    final service = context.read<ChatProvider>().service;
    await runAction(context, () async {
      final conversation = await service.openSupport(member.id, member.name);
      if (mounted) {
        push<void>(context, ChatPage(conversation: conversation));
      }
    });
  }

  Future<void> _chooseRole(Member member) async {
    final service = context.read<AdminProvider>().authService;
    final role = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(tr('Droits de {0}', [member.name])),
        children: [
          for (final entry in const {
            'membre': 'Membre',
            'benevole': 'Bénévole',
            'admin': 'Bibliothécaire (admin)',
          }.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, entry.key),
              child: Text(
                entry.key == member.role
                    ? '${tr(entry.value)} ✓'
                    : tr(entry.value),
              ),
            ),
        ],
      ),
    );
    if (role == null || role == member.role) return;
    if (!mounted) return;
    await runAction(
      context,
      () => service.setRole(member.id, role),
      success: tr('Droits mis à jour.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final auth = context.watch<AppAuthProvider>();
    final query = _query.trim().toLowerCase();
    final found = admin.members
        .where(
          (m) =>
              m.name.toLowerCase().contains(query) ||
              m.email.toLowerCase().contains(query),
        )
        .toList();
    final members = [
      ...found.where((m) => m.status == 'en_attente'),
      ...found.where((m) => m.status != 'en_attente'),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(tr('Membres'))),
      body: CenteredList(
        children: [
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: tr('Nom ou e-mail'),
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 14),
          for (final member in members)
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(child: Text(initials(member.name))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              member.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '${member.email}\n'
                              '${member.roleLabel} · ${member.statusLabel}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: tr('Écrire'),
                        onPressed: () => _write(member),
                        icon: const Icon(Icons.chat_bubble_outline_rounded),
                      ),
                    ],
                  ),
                  if (member.status == 'en_attente')
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        tr('Téléphone : {0}\nAdresse : {1}',
                            [member.phone, member.address]),
                      ),
                    ),
                  if (member.id != auth.member?.id) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (member.proofUrl.isNotEmpty)
                          OutlinedButton(
                            onPressed: () => runAction(
                              context,
                              () => openLink(member.proofUrl),
                            ),
                            child: Text(tr('Justificatif')),
                          ),
                        if (member.status == 'en_attente') ...[
                          FilledButton(
                            onPressed: () => _setStatus(member, 'actif'),
                            child: Text(tr('Valider')),
                          ),
                          OutlinedButton(
                            onPressed: () => _setStatus(member, 'refuse'),
                            child: Text(tr('Refuser')),
                          ),
                        ] else if (member.isSuspended)
                          OutlinedButton(
                            onPressed: () => _setStatus(member, 'actif'),
                            child: Text(tr('Réactiver')),
                          )
                        else if (member.role == 'membre' && member.isActive)
                          OutlinedButton(
                            onPressed: () => _setStatus(member, 'suspendu'),
                            child: Text(tr('Suspendre')),
                          ),
                        if (auth.isAdmin)
                          TextButton(
                            onPressed: () => _chooseRole(member),
                            child: Text(tr('Droits')),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
