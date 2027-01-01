import 'package:flutter/material.dart';

import '../models/book.dart';
import 'common.dart';
import '../utils/i18n.dart';

/// Couverture du livre, avec un dessin de secours si l'image manque.
class BookCover extends StatelessWidget {
  final String title;
  final String url;
  final double width;

  const BookCover({
    super.key,
    required this.title,
    required this.url,
    this.width = 64,
  });

  static const List<Color> _palette = [
    Color(0xFFD9C08F),
    Color(0xFFA5C8B1),
    Color(0xFFC9B3DB),
    Color(0xFFE8B9A0),
    Color(0xFFA9C4E4),
  ];

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: width,
          height: width * 1.42,
          child: url.isEmpty
              ? _fallback()
              : Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _fallback(),
                ),
        ),
      );

  Widget _fallback() {
    final color = _palette[
        title.codeUnits.fold<int>(0, (a, b) => a + b) % _palette.length];
    return Container(
      color: color,
      padding: EdgeInsets.all(width * 0.1),
      alignment: Alignment.bottomLeft,
      child: Text(
        title.toUpperCase(),
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: const Color(0xFF142D4E),
          fontSize: width * 0.125,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class AvailabilityBadge extends StatelessWidget {
  final Book book;
  const AvailabilityBadge(this.book, {super.key});

  @override
  Widget build(BuildContext context) {
    switch (book.availability) {
      case BookAvailability.disponible:
        return StatusBadge(tr('Disponible'), const Color(0xFF2E7D5B));
      case BookAvailability.reserve:
        return StatusBadge(tr('Réservé'), const Color(0xFFB26A00));
      case BookAvailability.prete:
        return StatusBadge(tr('Prêté'), const Color(0xFFB3403A));
    }
  }
}

/// Ligne du catalogue.
class BookItem extends StatelessWidget {
  final Book book;
  final VoidCallback onTap;
  final Widget? trailing;

  const BookItem({
    super.key,
    required this.book,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) => Panel(
        onTap: onTap,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            BookCover(title: book.title, url: book.coverUrl),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${book.author} · ${tr(book.category)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AvailabilityBadge(book),
                ],
              ),
            ),
            trailing ?? const Icon(Icons.chevron_right_rounded),
          ],
        ),
      );
}

/// Petite carte verticale pour les listes horizontales de l'accueil.
class BookTile extends StatelessWidget {
  final Book book;
  final VoidCallback onTap;
  const BookTile({super.key, required this.book, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 12),
        child: SizedBox(
          width: 112,
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BookCover(title: book.title, url: book.coverUrl, width: 112),
                const SizedBox(height: 6),
                Text(
                  book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  book.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
