import 'package:devmob_bookshare/models/models.dart';
import 'package:devmob_bookshare/utils/theme.dart';
import 'package:devmob_bookshare/widgets/book_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child, Brightness brightness) => MaterialApp(
        theme: buildTheme(libraryColors.first, brightness),
        home: Scaffold(body: child),
      );

  testWidgets('BookItem affiche le livre et réagit au toucher', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      wrap(
        BookItem(
          book: const Book(title: 'Le Petit Prince', author: 'Saint-Exupéry'),
          onTap: () => tapped = true,
        ),
        Brightness.light,
      ),
    );
    expect(find.text('Le Petit Prince'), findsOneWidget);
    expect(find.text('Disponible'), findsOneWidget);
    await tester.tap(find.byType(BookItem));
    expect(tapped, isTrue);
  });

  testWidgets('un livre sans exemplaire est marqué Prêté', (tester) async {
    await tester.pumpWidget(
      wrap(
        const AvailabilityBadge(
          Book(title: 'A', author: 'B', availableCopies: 0),
        ),
        Brightness.dark,
      ),
    );
    expect(find.text('Prêté'), findsOneWidget);
  });
}
