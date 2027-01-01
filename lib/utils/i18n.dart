import '../l10n/en.dart';

/// Langues proposées. Le français est la langue d'origine des textes.
const List<String> appLanguages = ['fr', 'en'];

String _language = 'fr';

String get appLanguage => _language;

/// Changée par SettingsProvider, qui redessine ensuite l'application.
void setAppLanguage(String code) =>
    _language = appLanguages.contains(code) ? code : 'fr';

/// Code utilisé pour les dates.
String get dateLocale => _language == 'en' ? 'en_US' : 'fr_FR';

/// Traduit un texte français. Les valeurs remplacent {0}, {1}… Un texte sans
/// traduction reste en français.
String tr(String text, [List<Object?> values = const []]) {
  final template = _language == 'en' ? (english[text] ?? text) : text;
  if (values.isEmpty) return template;
  return template.replaceAllMapped(RegExp(r'\{(\d+)\}'), (match) {
    final index = int.parse(match[1]!);
    return index < values.length ? '${values[index]}' : match[0]!;
  });
}
