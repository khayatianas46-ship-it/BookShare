import 'package:flutter/material.dart';

import '../utils/library_exception.dart';
import '../utils/i18n.dart';

/// Bloc blanc arrondi, utilisé partout dans les maquettes.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;

  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: color ?? Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      );
}

/// Titre et sous-titre en haut d'un onglet.
class PageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  const PageHeader({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 10),
        child: Text(
          text,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
      );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Panel(
      padding: const EdgeInsets.all(26),
      child: Column(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: colors.primaryContainer,
            child: Icon(icon, size: 32, color: colors.onPrimaryContainer),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant, height: 1.4),
            ),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

/// Étiquette de couleur pour un statut.
class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  const StatusBadge(this.label, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(dark ? 0.28 : 0.13),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: dark ? Colors.white : color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Centre le contenu et limite sa largeur sur tablette et sur le web.
class CenteredList extends StatelessWidget {
  final List<Widget> children;
  final double maxWidth;
  const CenteredList({super.key, required this.children, this.maxWidth = 760});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.maxWidth > maxWidth + 40
              ? (constraints.maxWidth - maxWidth) / 2
              : 20.0;
          return ListView(
            padding: EdgeInsets.fromLTRB(side, 12, side, 28),
            children: children,
          );
        },
      );
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Lance une action, affiche le succès ou l'erreur. Renvoie true si tout va
/// bien.
Future<bool> runAction(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  void show(String text) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
  try {
    await action();
    if (success != null) show(success);
    return true;
  } catch (e) {
    show(errorMessage(e));
    return false;
  }
}

Future<bool> confirm(
  BuildContext context,
  String title, {
  String message = '',
  String action = 'Confirmer',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: message.isEmpty ? null : Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(tr('Annuler')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(tr(action)),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Demande un texte. Renvoie null si la personne annule.
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String hint,
  String action = 'Envoyer',
}) async {
  var value = '';
  final result = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: TextField(
        autofocus: true,
        maxLines: 3,
        minLines: 1,
        maxLength: 300,
        decoration: InputDecoration(hintText: hint),
        onChanged: (text) => value = text,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(tr('Annuler')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, value.trim()),
          child: Text(tr(action)),
        ),
      ],
    ),
  );
  return result == null || result.isEmpty ? null : result;
}

Future<T?> push<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: (_) => page));

String? requiredField(String? value) => value == null || value.trim().isEmpty
    ? tr('Ce champ est obligatoire.')
    : null;

/// Choix de plusieurs genres.
class GenrePicker extends StatelessWidget {
  final List<String> genres;
  final Set<String> selected;
  final void Function(String genre, bool selected) onChanged;

  const GenrePicker({
    super.key,
    required this.genres,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        children: [
          for (final genre in genres)
            FilterChip(
              label: Text(tr(genre)),
              selected: selected.contains(genre),
              onSelected: (value) => onChanged(genre, value),
            ),
        ],
      );
}
