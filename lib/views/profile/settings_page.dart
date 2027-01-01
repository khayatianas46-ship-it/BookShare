import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/settings_provider.dart';
import '../../utils/theme.dart';
import '../../widgets/common.dart';
import '../../utils/i18n.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(tr('Apparence et langue'))),
      body: CenteredList(
        children: [
          SectionTitle(tr('Langue')),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'fr', label: Text('Français')),
              ButtonSegment(value: 'en', label: Text('English')),
            ],
            selected: {settings.language},
            onSelectionChanged: (value) => settings.setLanguage(value.first),
          ),
          SectionTitle(tr('Mode')),
          SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(value: ThemeMode.system, label: Text(tr('Auto'))),
              ButtonSegment(value: ThemeMode.light, label: Text(tr('Clair'))),
              ButtonSegment(value: ThemeMode.dark, label: Text(tr('Sombre'))),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (value) => settings.setThemeMode(value.first),
          ),
          SectionTitle(tr('Couleur de la bibliothèque')),
          Wrap(
            spacing: 14,
            children: [
              for (var i = 0; i < libraryColors.length; i++)
                IconButton(
                  tooltip: tr('Couleur {0}', [i + 1]),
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
