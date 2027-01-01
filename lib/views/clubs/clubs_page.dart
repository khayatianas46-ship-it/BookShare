import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/clubs_provider.dart';
import '../../utils/i18n.dart';
import '../../widgets/common.dart';
import 'club_page.dart';

/// Liste des clubs de lecture.
class ClubsPage extends StatelessWidget {
  const ClubsPage({super.key});

  Future<void> _create(BuildContext context, Member member) async {
    final service = context.read<ClubsProvider>().service;
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (_) => const _ClubDialog(),
    );
    if (result == null) return;
    if (!context.mounted) return;
    await runAction(
      context,
      () => service.create(result.$1, result.$2, member),
      success: tr('Club créé.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final member = auth.member;
    final provider = context.watch<ClubsProvider>();
    final uid = member?.id ?? '';
    final mine = provider.clubs.where((c) => c.hasMember(uid)).toList();
    final others = provider.clubs.where((c) => !c.hasMember(uid)).toList();

    return Scaffold(
      appBar: AppBar(title: Text(tr('Clubs de lecture'))),
      body: CenteredList(
        children: [
          Text(tr('Crée un groupe et partage une liste de lecture.')),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: member != null && auth.isActive
                ? () => _create(context, member)
                : null,
            icon: const Icon(Icons.group_add_outlined),
            label: Text(
              tr(auth.isActive
                  ? 'Créer un club'
                  : 'Réservé aux membres actifs'),
            ),
          ),
          const SizedBox(height: 14),
          if (provider.error != null)
            Text(provider.error!)
          else if (provider.loading)
            const Center(child: CircularProgressIndicator())
          else if (provider.clubs.isEmpty)
            EmptyState(
              icon: Icons.groups_2_outlined,
              title: tr('Aucun club'),
              message: tr('Crée le premier club de lecture.'),
            ),
          if (mine.isNotEmpty) SectionTitle(tr('Mes clubs')),
          for (final club in mine) _ClubCard(club),
          if (others.isNotEmpty) SectionTitle(tr('Autres clubs')),
          for (final club in others) _ClubCard(club),
        ],
      ),
    );
  }
}

class _ClubCard extends StatelessWidget {
  final ReadingClub club;
  const _ClubCard(this.club);

  @override
  Widget build(BuildContext context) => Panel(
        padding: EdgeInsets.zero,
        child: ListTile(
          leading: const Icon(Icons.groups_2_outlined),
          title: Text(
            club.name,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            tr(
              '{0} membre(s) · {1} livre(s)',
              [club.memberIds.length, club.bookIds.length],
            ),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => push<void>(context, ClubPage(clubId: club.id)),
        ),
      );
}

class _ClubDialog extends StatefulWidget {
  const _ClubDialog();

  @override
  State<_ClubDialog> createState() => _ClubDialogState();
}

class _ClubDialogState extends State<_ClubDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, (_name.text.trim(), _description.text.trim()));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(tr('Créer un club')),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  autofocus: true,
                  maxLength: 60,
                  decoration: InputDecoration(labelText: tr('Nom du club')),
                  validator: requiredField,
                ),
                TextFormField(
                  controller: _description,
                  maxLength: 300,
                  maxLines: 3,
                  minLines: 1,
                  decoration: InputDecoration(labelText: tr('Description')),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Annuler')),
          ),
          FilledButton(
            onPressed: _submit,
            child: Text(tr('Enregistrer')),
          ),
        ],
      );
}
