import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../services/book_service.dart';
import '../../services/moderation_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';

class ReviewsSection extends StatefulWidget {
  final Book book;
  const ReviewsSection({super.key, required this.book});

  @override
  State<ReviewsSection> createState() => _ReviewsSectionState();
}

class _ReviewsSectionState extends State<ReviewsSection> {
  late final Stream<List<Review>> _reviews =
      context.read<BookService>().watchReviews(widget.book.id);

  Future<void> _edit(Member member, Review? mine) async {
    final service = context.read<BookService>();
    final result = await showDialog<(int, String)>(
      context: context,
      builder: (_) => _ReviewDialog(initial: mine),
    );
    if (result == null || !mounted) return;
    await runAction(
      context,
      () => service.saveReview(widget.book.id, member, result.$1, result.$2),
      success: 'Merci pour ton avis !',
    );
  }

  Future<void> _delete(Review review) async {
    final service = context.read<BookService>();
    if (!await confirm(context, 'Supprimer cet avis ?', action: 'Supprimer')) {
      return;
    }
    if (!mounted) return;
    await runAction(
      context,
      () => service.deleteReview(widget.book.id, review.userId),
      success: 'Avis supprimé.',
    );
  }

  Future<void> _report(Review review, Member member) => runAction(
        context,
        () => context.read<ModerationService>().report(
              type: 'avis',
              targetPath: 'books/${widget.book.id}/reviews/${review.userId}',
              subject: 'Avis de ${review.userName} sur ${widget.book.title}',
              details: review.comment,
              reporter: member,
            ),
        success: 'Avis signalé à l’équipe.',
      );

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final member = auth.member;
    return StreamBuilder<List<Review>>(
      stream: _reviews,
      builder: (context, snapshot) {
        final reviews = snapshot.data ?? const <Review>[];
        Review? mine;
        for (final review in reviews) {
          if (review.userId == member?.id) mine = review;
        }
        final current = mine;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: SectionTitle(
                    reviews.isEmpty
                        ? 'Avis'
                        : 'Avis · ★ ${averageRating(reviews).toStringAsFixed(1)}'
                            ' (${reviews.length})',
                  ),
                ),
                if (member != null && auth.isActive)
                  TextButton(
                    onPressed: () => _edit(member, current),
                    child: Text(
                      current == null ? 'Donner mon avis' : 'Modifier mon avis',
                    ),
                  ),
              ],
            ),
            if (reviews.isEmpty)
              const Text('Aucun avis pour le moment.')
            else
              for (final review in reviews)
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              review.userName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          if (auth.isStaff || review.userId == member?.id)
                            IconButton(
                              tooltip: 'Supprimer',
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () => _delete(review),
                            )
                          else if (member != null && auth.isActive)
                            IconButton(
                              tooltip: 'Signaler',
                              icon: const Icon(Icons.flag_outlined),
                              onPressed: () => _report(review, member),
                            ),
                        ],
                      ),
                      Text(
                        '${'★' * review.rating}${'☆' * (5 - review.rating)}'
                        ' · ${formatDate(review.createdAt)}',
                      ),
                      if (review.comment.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(review.comment),
                      ],
                    ],
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _ReviewDialog extends StatefulWidget {
  final Review? initial;
  const _ReviewDialog({this.initial});

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  late int _rating = widget.initial?.rating ?? 5;
  late final _comment = TextEditingController(text: widget.initial?.comment);

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Mon avis'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 42, minHeight: 42),
                      tooltip: '$i sur 5',
                      onPressed: () => setState(() => _rating = i),
                      icon: Icon(
                        i <= _rating
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: Colors.amber.shade700,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _comment,
                maxLength: 300,
                maxLines: 3,
                decoration:
                    const InputDecoration(hintText: 'Un court commentaire'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, (_rating, _comment.text.trim())),
            child: const Text('Publier'),
          ),
        ],
      );
}
