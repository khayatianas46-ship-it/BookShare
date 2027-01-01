import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/activity_providers.dart';
import '../../providers/auth_provider.dart';
import '../../services/chat_service.dart';
import '../../services/moderation_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import '../../utils/i18n.dart';

class ChatPage extends StatefulWidget {
  final Conversation conversation;
  const ChatPage({super.key, required this.conversation});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late final ChatService _service = context.read<ChatProvider>().service;
  late final Stream<List<Message>> _messages =
      _service.watchMessages(widget.conversation.id);
  final _input = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send(Member member) async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final ok = await runAction(
      context,
      () => _service.send(widget.conversation, member, text),
    );
    if (!mounted) return;
    if (ok) _input.clear();
    setState(() => _sending = false);
  }

  /// Marque la conversation comme lue quand un message arrive.
  void _markRead(String uid) {
    for (final c in context.read<ChatProvider>().conversations) {
      if (c.id == widget.conversation.id && c.isUnread(uid)) {
        _service.markRead(c, uid).catchError(
              (Object e) => debugPrint('Lecture : $e'),
            );
      }
    }
  }

  void _messageMenu(Message message, Member member) {
    final mine = message.senderId == member.id;
    final moderation = context.read<ModerationService>();
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (mine || member.isStaff)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: Text(tr('Supprimer ce message')),
                onTap: () {
                  Navigator.pop(sheetContext);
                  runAction(
                    context,
                    () => _service.deleteMessage(
                      widget.conversation.id,
                      message.id,
                    ),
                    success: tr('Message supprimé.'),
                  );
                },
              ),
            if (!mine)
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: Text(tr('Signaler ce message')),
                onTap: () {
                  Navigator.pop(sheetContext);
                  runAction(
                    context,
                    () => moderation.report(
                      type: 'message',
                      targetPath: 'conversations/${widget.conversation.id}'
                          '/messages/${message.id}',
                      subject: 'Message de ${message.senderName}',
                      details: message.text,
                      reporter: member,
                    ),
                    success: tr('Message signalé à l’équipe.'),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final member = context.watch<AppAuthProvider>().member;
    // Reconstruit la page quand la conversation devient « non lue ».
    context.watch<ChatProvider>();
    if (member == null) return const Scaffold();
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(widget.conversation.titleFor(member.id))),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Message>>(
              stream: _messages,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(tr('Impossible de charger les messages.')),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data!;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _markRead(member.id);
                });
                if (messages.isEmpty) {
                  return Center(
                    child: Text(tr('Écris le premier message 👋')),
                  );
                }
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, i) {
                    final message = messages[i];
                    final mine = message.senderId == member.id;
                    final textColor =
                        mine ? colors.onPrimary : colors.onSurface;
                    return Align(
                      alignment:
                          mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.75,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: mine ? colors.primary : colors.surface,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onLongPress: () => _messageMenu(message, member),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (!mine)
                                      Text(
                                        message.senderName,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: colors.primary,
                                        ),
                                      ),
                                    Text(
                                      message.text,
                                      style: TextStyle(color: textColor),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      formatShort(
                                        message.createdAt ?? DateTime.now(),
                                      ),
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: textColor.withOpacity(0.75),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 8, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 1000,
                      decoration: InputDecoration(
                        hintText: tr('Ton message'),
                        counterText: '',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: tr('Envoyer'),
                    onPressed: _sending ? null : () => _send(member),
                    icon: Icon(Icons.send_rounded, color: colors.primary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
