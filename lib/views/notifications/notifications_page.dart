import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/activity_providers.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import '../../utils/i18n.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  static const Map<String, IconData> _icons = {
    'pret': Icons.bookmark_rounded,
    'reservation': Icons.menu_book_rounded,
    'rappel': Icons.alarm_rounded,
    'evenement': Icons.event_rounded,
    'adhesion': Icons.badge_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationsProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Notifications')),
        actions: [
          if (provider.unreadCount > 0)
            TextButton(
              onPressed: () => runAction(context, provider.markAllRead),
              child: Text(tr('Tout lire')),
            ),
        ],
      ),
      body: CenteredList(
        children: [
          if (provider.items.isEmpty)
            EmptyState(
              icon: Icons.notifications_none_rounded,
              title: tr('Tu es à jour !'),
              message: tr(
                  'Rappels, livres disponibles et invitations apparaîtront ici.'),
            ),
          for (final item in provider.items)
            Dismissible(
              key: ValueKey(item.id),
              onDismissed: (_) =>
                  runAction(context, () => provider.delete(item.id)),
              child: Panel(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading:
                      Icon(_icons[item.type] ?? Icons.info_outline_rounded),
                  title: Text(
                    tr(item.title),
                    style: TextStyle(
                      fontWeight:
                          item.read ? FontWeight.normal : FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    '${tr(item.body)}\n'
                    '${formatShort(item.createdAt ?? DateTime.now())}',
                  ),
                  isThreeLine: true,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
