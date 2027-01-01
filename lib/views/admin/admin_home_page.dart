import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/admin_provider.dart';
import '../../widgets/common.dart';
import 'books_admin_page.dart';
import 'desk_page.dart';
import 'loans_admin_page.dart';
import 'members_admin_page.dart';
import 'moderation_page.dart';
import 'reports_page.dart';

class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final returns =
        admin.outLoans.where((l) => l.status == 'retour_demande').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Espace bibliothécaire')),
      body: CenteredList(
        children: [
          if (admin.error != null) Panel(child: Text(admin.error!)),
          _Entry(
            icon: Icons.qr_code_scanner_rounded,
            title: 'Comptoir : prêt et retour',
            subtitle: 'Scanner un livre et une carte de membre',
            page: const DeskPage(),
          ),
          _Entry(
            icon: Icons.swap_horiz_rounded,
            title: 'Emprunts et réservations',
            subtitle: '${admin.requests.length} demande(s), $returns retour(s) '
                'à valider',
            count: admin.requests.length + returns,
            page: const LoansAdminPage(),
          ),
          _Entry(
            icon: Icons.library_books_outlined,
            title: 'Catalogue',
            subtitle: 'Ajouter, modifier ou supprimer des livres',
            page: const BooksAdminPage(),
          ),
          _Entry(
            icon: Icons.groups_outlined,
            title: 'Membres',
            subtitle: '${admin.pendingMembers.length} adhésion(s) à valider',
            count: admin.pendingMembers.length,
            page: const MembersAdminPage(),
          ),
          _Entry(
            icon: Icons.flag_outlined,
            title: 'Signalements',
            subtitle: 'Livres endommagés, messages et avis',
            count: admin.reports.length,
            page: const ModerationPage(),
          ),
          _Entry(
            icon: Icons.insights_rounded,
            title: 'Rapports',
            subtitle: 'Livres populaires, rotation, membres actifs',
            page: const ReportsPage(),
          ),
        ],
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final int count;
  final Widget page;

  const _Entry({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.page,
    this.count = 0,
  });

  @override
  Widget build(BuildContext context) => Panel(
        padding: EdgeInsets.zero,
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: Badge(
            isLabelVisible: count > 0,
            label: Text('$count'),
            child: Icon(icon, size: 28),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => push<void>(context, page),
        ),
      );
}
