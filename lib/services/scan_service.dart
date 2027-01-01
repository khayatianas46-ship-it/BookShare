import '../models/models.dart';

enum ScanKind { book, member, isbn, unknown }

class ScanResult {
  final ScanKind kind;
  final String value;
  const ScanResult(this.kind, this.value);
}

/// Interprète un QR code BookShare, un ISBN ou un code-barres interne.
ScanResult parseScan(String raw) {
  final code = raw.trim();
  const bookPrefix = 'bookshare:book:';
  const memberPrefix = 'bookshare:member:';
  if (code.startsWith(bookPrefix)) {
    return ScanResult(ScanKind.book, code.substring(bookPrefix.length));
  }
  if (code.startsWith(memberPrefix)) {
    return ScanResult(ScanKind.member, code.substring(memberPrefix.length));
  }
  final digits = code.replaceAll(RegExp(r'[\s-]'), '');
  if (RegExp(r'^(97[89]\d{10}|\d{9}[\dXx])$').hasMatch(digits)) {
    return ScanResult(ScanKind.isbn, digits.toUpperCase());
  }
  return ScanResult(ScanKind.unknown, code);
}

Book? findScannedBook(String raw, Iterable<Book> books) {
  final result = parseScan(raw);
  if (result.kind == ScanKind.member || result.value.isEmpty) return null;
  for (final book in books) {
    final isbn = book.isbn.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
    final found = result.kind == ScanKind.book
        ? book.id == result.value
        : book.barcode == raw.trim() || (isbn == result.value && isbn != '');
    if (found) return book;
  }
  return null;
}
