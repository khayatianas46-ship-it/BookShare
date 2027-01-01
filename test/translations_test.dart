import 'dart:io';

import 'package:devmob_bookshare/l10n/en.dart';
import 'package:devmob_bookshare/services/library_forms.dart';
import 'package:devmob_bookshare/services/pdf_service.dart';
import 'package:devmob_bookshare/utils/constants.dart';
import 'package:devmob_bookshare/utils/i18n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => setAppLanguage('fr'));

  test('tr remplace les valeurs et traduit', () {
    expect(tr('{0} livre(s)', [3]), '3 livre(s)');
    setAppLanguage('en');
    expect(tr('{0} livre(s)', [3]), '3 book(s)');
    expect(tr('Texte inconnu'), 'Texte inconnu');
  });

  test('chaque texte de l’application a une traduction anglaise', () {
    final missing = <String>{};
    final call = RegExp(r"\btr\(\s*'((?:[^'\\]|\\.)*)'");
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      for (final match in call.allMatches(file.readAsStringSync())) {
        final text = match[1]!.replaceAll(r'\n', '\n');
        if (!english.containsKey(text)) missing.add(text);
      }
    }
    missing.addAll(
      [...bookCategories, for (final f in libraryForms) f.title]
          .where((text) => !english.containsKey(text)),
    );
    expect(missing, isEmpty);
  });

  test('les traductions gardent les mêmes valeurs', () {
    Set<String?> values(String s) =>
        RegExp(r'\{\d\}').allMatches(s).map((m) => m[0]).toSet();
    for (final entry in english.entries) {
      expect(values(entry.value), values(entry.key), reason: entry.key);
    }
  });

  test('les documents types donnent un PDF', () async {
    for (final form in libraryForms) {
      final bytes = await PdfService().buildForm(form);
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    }
  });
}
