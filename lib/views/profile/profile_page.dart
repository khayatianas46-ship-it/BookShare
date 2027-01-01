import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/activity_providers.dart';
import '../../providers/auth_provider.dart';
import '../../providers/loans_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import '../auth/auth_form.dart';
import '../catalogue/book_page.dart' show showQr;
import '../documents/documents_page.dart';
import 'edit_profile_page.dart';
import 'settings_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    if (auth.loading) return const Center(child: CircularProgressIndicator());
    if (!auth.signedIn) return const AuthForm();

    final member = auth.member;
    if (member == null) {
      return CenteredList(
        children: [
          EmptyState(
            icon: Icons.person_off_outlined,
            title: 'Profil indisponible',
            message: 'Déconnecte-toi puis reconnecte-toi pour le recréer.',
            action: OutlinedButton(
              onPressed: auth.service.signOut,
              child: const Text('Se déconnecter'),
            ),
          ),
        ],
      );
    }

    final loans = context.watch<LoansProvider>();
    final events = context.watch<EventsProvider>().registeredIds.length;
    final colors = Theme.of(context).colorScheme;

    return CenteredList(
      children: [
        Panel(
          color: colors.primary,
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              CircleAvatar(
                radius: 38,
                child: Text(
                  initials(member.name),
                  style: const TextStyle(fontSize: 24),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: Text(
                  member.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.onPrimary,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(member.email, style: TextStyle(color: colors.onPrimary)),
              const SizedBox(height: 4),
              Text(
                '${member.roleLabel} · ${member.statusLabel}',
                style: TextStyle(color: colors.onPrimary),
              ),
            ],
          ),
        ),
        _MembershipPanel(member),
        Row(
          children: [
            _Stat('Prêts en cours', loans.open.length),
            const SizedBox(width: 10),
            _Stat('Livres lus', loans.loans.where((l) => l.isReturned).length),
            const SizedBox(width: 10),
            _Stat('Événements', events),
          ],
        ),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              if (member.isActive)
                _Action(
                  Icons.qr_code_rounded,
                  'Ma carte de membre',
                  () => showQr(context, member.name, member.qrCode),
                ),
              _Action(
                Icons.edit_outlined,
                'Modifier mon profil',
                () => push<void>(context, EditProfilePage(member: member)),
              ),
              _Action(
                Icons.folder_outlined,
                'Documents',
                () => push<void>(context, const DocumentsPage()),
              ),
              _Action(
                Icons.palette_outlined,
                'Apparence',
                () => push<void>(context, const SettingsPage()),
              ),
              _Action(
                Icons.logout_rounded,
                'Se déconnecter',
                () => runAction(context, auth.service.signOut),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MembershipPanel extends StatelessWidget {
  final Member member;
  const _MembershipPanel(this.member);

  @override
  Widget build(BuildContext context) {
    if (member.isActive) return const SizedBox.shrink();
    if (member.canApply) {
      return Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              member.status == 'refuse'
                  ? 'Ta demande d’adhésion a été refusée. Tu peux en envoyer '
                      'une nouvelle.'
                  : 'Deviens membre pour emprunter des livres et participer '
                      'aux événements.',
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => push<void>(
                context,
                EditProfilePage(member: member, applying: true),
              ),
              child: const Text('Demander mon adhésion'),
            ),
          ],
        ),
      );
    }
    return Panel(
      child: Text(
        member.isSuspended
            ? 'Ton compte est suspendu. Contacte la bibliothèque.'
            : 'Ta demande d’adhésion est en cours de validation.',
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final int value;
  const _Stat(this.label, this.value);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Panel(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                Text(
                  '$value',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      );
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Action(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon),
        title: Text(label),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      );
}
