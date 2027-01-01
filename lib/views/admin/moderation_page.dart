import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/admin_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import '../../utils/i18n.dart';

class ModerationPage extends StatelessWidget {
  const ModerationPage({super.key});

  static const Map<String, String> _labels = {
    'livre': 'Livre endommagé',
    'message': 'Message',
    'avis': 'Avis',
  };

  Future<void> _delete(BuildContext context, ModerationReport report) async {
    final service = context.read<AdminProvider>().moderationService;
    final ok = await confirm(
      context,
      tr('Supprimer ce contenu ?'),
      message: tr('Il disparaîtra pour tout le monde.'),
      action: tr('Supprimer'),
    );
    if (!ok) return;
    if (!context.mounted) return;
    await runAction(
      context,
      () => service.close(report, deleteTarget: true),
      success: tr('Contenu supprimé.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(tr('Signalements'))),
      body: CenteredList(
        children: [
          if (admin.reports.isEmpty)
            EmptyState(
              icon: Icons.verified_outlined,
              title: tr('Rien à traiter'),
              message: tr('Les signalements des membres apparaîtront ici.'),
            ),
          for (final report in admin.reports)
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusBadge(
                    tr(_labels[report.type] ?? report.type),
                    const Color(0xFFB26A00),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    report.subject,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (report.details.isNotEmpty) Text(report.details),
                  const SizedBox(height: 6),
                  Text(
                    tr('Signalé par {0}, {1}',
                        [report.reporterName, formatDate(report.createdAt)]),
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (report.canDeleteTarget)
                        FilledButton(
                          onPressed: () => _delete(context, report),
                          child: Text(tr('Supprimer le contenu')),
                        ),
                      OutlinedButton(
                        onPressed: () => runAction(
                          context,
                          () => admin.moderationService.close(report),
                          success: tr('Signalement classé.'),
                        ),
                        child: Text(
                          report.canDeleteTarget ? tr('Ignorer') : tr('Traité'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
