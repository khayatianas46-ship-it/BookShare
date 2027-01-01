import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/settings_provider.dart';
import '../../utils/theme.dart';
import '../../widgets/common.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Apparence')),
      body: CenteredList(
        children: [
          const SectionTitle('Mode'),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('Auto')),
              ButtonSegment(value: ThemeMode.light, label: Text('Clair')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Sombre')),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (value) => settings.setThemeMode(value.first),
          ),
          const SectionTitle('Couleur de la bibliothèque'),
          Wrap(
            spacing: 14,
            children: [
              for (var i = 0; i < libraryColors.length; i++)
                IconButton(
                  tooltip: 'Couleur ${i + 1}',
                  onPressed: () => settings.setColorIndex(i),
                  icon: CircleAvatar(
                    backgroundColor: libraryColors[i],
                    child: settings.colorIndex == i
                        ? const Icon(Icons.check_rounded, color: Colors.white)
                        : null,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
