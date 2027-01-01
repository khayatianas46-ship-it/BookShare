import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:intl/intl.dart';

/// Lit une date Firestore. Renvoie null si le champ est absent.
DateTime? readDate(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

int readInt(Object? value, [int fallback = 0]) =>
    value is num ? value.toInt() : fallback;

String readString(Object? value, [String fallback = '']) =>
    value == null ? fallback : value.toString();

List<String> readStrings(Object? value) =>
    value is Iterable ? value.map((e) => e.toString()).toList() : <String>[];

String formatDate(DateTime? date) =>
    date == null ? '—' : DateFormat('d MMM yyyy', 'fr_FR').format(date);

String formatDateTime(DateTime? date) => date == null
    ? '—'
    : DateFormat("EEE d MMM yyyy 'à' HH:mm", 'fr_FR').format(date);

/// Heure si c'est aujourd'hui, sinon la date courte.
String formatShort(DateTime date, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final sameDay = date.year == today.year &&
      date.month == today.month &&
      date.day == today.day;
  return DateFormat(sameDay ? 'HH:mm' : 'd MMM', 'fr_FR').format(date);
}

String initials(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  final first = parts.first.substring(0, 1);
  final second = parts.length > 1 ? parts.last.substring(0, 1) : '';
  return (first + second).toUpperCase();
}
