import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/activity_providers.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/common.dart';
import '../admin/admin_home_page.dart';
import '../chat/conversations_page.dart';
import '../events/events_page.dart';
import '../home/home_page.dart';
import '../loans/loans_page.dart';
import '../notifications/notifications_page.dart';
import '../profile/profile_page.dart';
import '../../utils/i18n.dart';

class _Tab {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  const _Tab(this.label, this.icon, this.activeIcon);
}

/// Structure principale : barre du bas sur téléphone, rail sur tablette et en
/// mode paysage.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const List<_Tab> _tabs = [
    _Tab('Catalogue', Icons.auto_stories_outlined, Icons.auto_stories_rounded),
    _Tab('Emprunts', Icons.bookmark_border_rounded, Icons.bookmark_rounded),
    _Tab('Événements', Icons.event_outlined, Icons.event_rounded),
    _Tab(
      'Messages',
      Icons.chat_bubble_outline_rounded,
      Icons.chat_bubble_rounded,
    ),
    _Tab('Profil', Icons.person_outline_rounded, Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final notifications = context.watch<NotificationsProvider>().unreadCount;
    final messages = context.watch<ChatProvider>().unreadCount;
    final wide = MediaQuery.of(context).size.width >= 720;

    Widget icon(int i, {required bool active}) {
      final widget = Icon(active ? _tabs[i].activeIcon : _tabs[i].icon);
      return i == 3 && messages > 0
          ? Badge(label: Text('$messages'), child: widget)
          : widget;
    }

    void select(int i) => setState(() => _index = i);

    // La clé redessine les onglets quand la langue change.
    final body = IndexedStack(
      key: ValueKey(context.watch<SettingsProvider>().language),
      index: _index,
      children: [
        const HomePage(),
        LoansPage(onLogin: () => select(4)),
        EventsPage(onLogin: () => select(4)),
        ConversationsPage(onLogin: () => select(4)),
        const ProfilePage(),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'BOOK SHARE',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          if (auth.isStaff)
            IconButton(
              tooltip: tr('Espace bibliothécaire'),
              onPressed: () => push<void>(context, const AdminHomePage()),
              icon: Badge(
                isLabelVisible: context.watch<AdminProvider>().todoCount > 0,
                label: Text('${context.watch<AdminProvider>().todoCount}'),
                child: const Icon(Icons.admin_panel_settings_outlined),
              ),
            ),
          if (auth.member != null)
            IconButton(
              tooltip: tr('Notifications'),
              onPressed: () => push<void>(context, const NotificationsPage()),
              icon: Badge(
                isLabelVisible: notifications > 0,
                label: Text('$notifications'),
                child: const Icon(Icons.notifications_none_rounded),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: wide
          ? Row(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: constraints.maxHeight),
                      child: IntrinsicHeight(
                        child: NavigationRail(
                          selectedIndex: _index,
                          onDestinationSelected: select,
                          labelType: NavigationRailLabelType.all,
                          backgroundColor: Colors.transparent,
                          destinations: [
                            for (var i = 0; i < _tabs.length; i++)
                              NavigationRailDestination(
                                icon: icon(i, active: false),
                                selectedIcon: icon(i, active: true),
                                label: Text(tr(_tabs[i].label)),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: wide
          ? null
          : BottomNavigationBar(
              currentIndex: _index,
              onTap: select,
              type: BottomNavigationBarType.fixed,
              backgroundColor: Theme.of(context).colorScheme.surface,
              selectedItemColor: Theme.of(context).colorScheme.primary,
              selectedFontSize: 12,
              unselectedFontSize: 11,
              items: [
                for (var i = 0; i < _tabs.length; i++)
                  BottomNavigationBarItem(
                    icon: icon(i, active: false),
                    activeIcon: icon(i, active: true),
                    label: tr(_tabs[i].label),
                  ),
              ],
            ),
    );
  }
}

/// Affiché dans les onglets réservés aux personnes connectées.
class LoginRequired extends StatelessWidget {
  final String message;
  final VoidCallback onLogin;
  const LoginRequired({
    super.key,
    required this.message,
    required this.onLogin,
  });

  @override
  Widget build(BuildContext context) => CenteredList(
        children: [
          EmptyState(
            icon: Icons.lock_outline_rounded,
            title: tr('Connexion nécessaire'),
            message: message,
            action: FilledButton(
              onPressed: onLogin,
              child: Text(tr('Se connecter')),
            ),
          ),
        ],
      );
}
