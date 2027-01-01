import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/activity_providers.dart';
import '../../providers/auth_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import '../shell/main_shell.dart';
import 'chat_page.dart';
import '../../utils/i18n.dart';

class ConversationsPage extends StatefulWidget {
  final VoidCallback onLogin;
  const ConversationsPage({super.key, required this.onLogin});

  @override
  State<ConversationsPage> createState() => _ConversationsPageState();
}

class _ConversationsPageState extends State<ConversationsPage> {
  String _query = '';

  Future<void> _openSupport(Member member) async {
    final service = context.read<ChatProvider>().service;
    await runAction(context, () async {
      final conversation = await service.openSupport(member.id, member.name);
      if (mounted) {
        push<void>(context, ChatPage(conversation: conversation));
      }
    });
  }

  Future<void> _newMessage(Member member) async {
    final service = context.read<ChatProvider>().service;
    await runAction(context, () async {
      final contacts = await service.contacts(member.id);
      if (!mounted) return;
      final contact = await push<Contact>(context, ContactsPage(contacts));
      if (contact == null) return;
      final conversation = await service.openDirect(member, contact);
      if (mounted) {
        push<void>(context, ChatPage(conversation: conversation));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final member = auth.member;
    if (member == null) {
      return LoginRequired(
        message: tr('Connecte-toi pour écrire à la bibliothèque.'),
        onLogin: widget.onLogin,
      );
    }
    final provider = context.watch<ChatProvider>();
    final colors = Theme.of(context).colorScheme;
    final conversations = provider.conversations
        .where(
          (c) => c
              .titleFor(member.id)
              .toLowerCase()
              .contains(_query.trim().toLowerCase()),
        )
        .toList();

    return CenteredList(
      children: [
        PageHeader(
          title: tr('Messages'),
          subtitle: tr('Échange avec les membres et les bénévoles.'),
        ),
        TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            hintText: tr('Rechercher une conversation'),
            prefixIcon: const Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 14),
        if (auth.isActive)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: OutlinedButton.icon(
              onPressed: () => _newMessage(member),
              icon: const Icon(Icons.edit_outlined),
              label: Text(tr('Écrire à un membre')),
            ),
          ),
        if (provider.error != null)
          Text(provider.error!)
        else if (conversations.isEmpty)
          EmptyState(
            icon: Icons.forum_outlined,
            title: tr('Aucune conversation'),
            message: tr('Tes échanges apparaîtront ici.'),
          ),
        for (final conversation in conversations)
          Panel(
            onTap: () => push<void>(
              context,
              ChatPage(conversation: conversation),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  child: Text(initials(conversation.titleFor(member.id))),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        conversation.titleFor(member.id),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        conversation.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: conversation.isUnread(member.id)
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  children: [
                    Text(
                      formatShort(conversation.updatedAt ?? DateTime.now()),
                      style: const TextStyle(fontSize: 11),
                    ),
                    const SizedBox(height: 6),
                    if (conversation.isUnread(member.id))
                      Icon(Icons.circle, size: 10, color: colors.primary),
                  ],
                ),
              ],
            ),
          ),
        if (!auth.isStaff && !member.isSuspended)
          Panel(
            color: colors.primaryContainer,
            onTap: () => _openSupport(member),
            child: Row(
              children: [
                Icon(
                  Icons.support_agent_rounded,
                  color: colors.onPrimaryContainer,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    tr('Besoin d’aide ? Contacte l’équipe de la bibliothèque.'),
                    style: TextStyle(color: colors.onPrimaryContainer),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Annuaire des membres, pour démarrer une conversation.
class ContactsPage extends StatefulWidget {
  final List<Contact> contacts;
  const ContactsPage(this.contacts, {super.key});

  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final contacts = widget.contacts
        .where((c) => c.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(tr('Choisir un membre'))),
      body: CenteredList(
        children: [
          TextField(
            onChanged: (value) => setState(() => _query = value.trim()),
            decoration: InputDecoration(
              hintText: tr('Rechercher un nom'),
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 12),
          if (contacts.isEmpty)
            EmptyState(
              icon: Icons.person_search_rounded,
              title: tr('Aucun membre trouvé'),
              message: tr('Vérifie le nom recherché.'),
            ),
          for (final contact in contacts)
            ListTile(
              leading: CircleAvatar(child: Text(initials(contact.name))),
              title: Text(contact.name),
              onTap: () => Navigator.pop(context, contact),
            ),
        ],
      ),
    );
  }
}
