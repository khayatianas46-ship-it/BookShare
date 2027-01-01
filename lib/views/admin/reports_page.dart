import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../providers/admin_provider.dart';
import '../../providers/catalogue_provider.dart';
import '../../services/pdf_service.dart';
import '../../services/stats_service.dart';
import '../../utils/constants.dart';
import '../../widgets/common.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final stats = LibraryStats.compute(
      loans: context.watch<AdminProvider>().loans,
      books: context.watch<CatalogueProvider>().books,
      days: _days,
      now: DateTime.now(),
    );
    final pdf = context.read<PdfService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Rapports')),
      body: CenteredList(
        children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 30, label: Text('30 jours')),
              ButtonSegment(value: 90, label: Text('3 mois')),
              ButtonSegment(value: 365, label: Text('1 an')),
            ],
            selected: {_days},
            onSelectionChanged: (value) => setState(() => _days = value.first),
          ),
          const SizedBox(height: 14),
          Panel(
            child: Column(
              children: [
                _Line('Prêts sur la période', '${stats.loanCount}'),
                _Line('Prêts en cours', '${stats.currentLoans}'),
                _Line('En retard', '${stats.lateLoans}'),
                _Line(
                  'Taux de rotation (prêts par exemplaire)',
                  stats.turnover.toStringAsFixed(2),
                ),
                _Line(
                  'Pénalités',
                  '${stats.penalties.toStringAsFixed(2)} '
                      '${LibraryConfig.currency}',
                ),
              ],
            ),
          ),
          const SectionTitle('Livres populaires'),
          _Ranking(stats.popularBooks),
          const SectionTitle('Membres actifs'),
          _Ranking(stats.activeMembers),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: () =>
                    runAction(context, () => pdf.shareReport(stats, _days)),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('Exporter en PDF'),
              ),
              OutlinedButton.icon(
                onPressed: () => runAction(
                  context,
                  () => Clipboard.setData(ClipboardData(text: stats.toCsv())),
                  success: 'CSV copié : colle-le dans un tableur.',
                ),
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Copier en CSV'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  final String label;
  final String value;
  const _Line(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      );
}

/// Classement avec une barre proportionnelle au nombre de prêts.
class _Ranking extends StatelessWidget {
  final List<MapEntry<String, int>> rows;
  const _Ranking(this.rows);

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const Text('Aucun prêt sur la période.');
    final best = rows.first.value;
    return Panel(
      child: Column(
        children: [
          for (final row in rows) ...[
            _Line(row.key, '${row.value}'),
            LinearProgressIndicator(value: row.value / best),
            const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}
