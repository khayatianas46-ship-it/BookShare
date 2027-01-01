import '../models/models.dart';
import '../services/book_service.dart';
import 'bound_provider.dart';

class CatalogueProvider extends BoundProvider {
  final BookService service;
  CatalogueProvider(this.service);

  List<Book> books = [];
  bool loading = true;
  bool limited = true;
  String query = '';
  String? category;
  bool onlyAvailable = false;

  void bind(Member? member) {
    limited = member == null;
    rebind('${member?.id}', () {
      listen(service.watchBooks(limited: limited), (List<Book> data) {
        books = data;
        loading = false;
      });
    });
  }

  @override
  void reset() {
    books = [];
    loading = true;
  }

  bool get isFiltering =>
      query.trim().isNotEmpty || category != null || onlyAvailable;

  List<Book> get filtered => books
      .where(
        (b) =>
            b.matches(query) &&
            (category == null || b.category == category) &&
            (!onlyAvailable || b.availableCopies > 0),
      )
      .toList();

  /// Derniers livres ajoutés.
  List<Book> get newest {
    final now = DateTime.now();
    final sorted = [...books]..sort(
        (a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now),
      );
    return sorted.take(8).toList();
  }

  Book? byId(String id) {
    for (final book in books) {
      if (book.id == id) return book;
    }
    return null;
  }

  void setQuery(String value) {
    query = value;
    refresh();
  }

  void setCategory(String? value) {
    category = value;
    refresh();
  }

  void toggleAvailable() {
    onlyAvailable = !onlyAvailable;
    refresh();
  }
}
