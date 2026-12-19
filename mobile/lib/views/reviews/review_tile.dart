// Layer:   View (part)
// Purpose: One review in a list, with edit/delete menu for the owner.

import 'package:material_ui/material_ui.dart';

import '../../core/colombo_time.dart';
import '../../models/review.dart';
import '../../widgets/rating_stars.dart';

class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.review, this.onEdit, this.onDelete, this.subtitle});

  final Review review;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  RatingStars(rating: review.rating.toDouble(), size: 16),
                  const SizedBox(width: 8),
                  if (review.isPrivate)
                    const Tooltip(
                      message: 'Private note: only you can see it',
                      child: Icon(Icons.lock_outline, size: 16),
                    ),
                  if (review.pendingSync)
                    const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: Tooltip(message: 'Waiting to sync', child: Icon(Icons.cloud_upload_outlined, size: 16)),
                    ),
                  const Spacer(),
                  if (onEdit != null || onDelete != null)
                    PopupMenuButton<String>(
                      tooltip: 'Note actions',
                      onSelected: (v) => v == 'edit' ? onEdit?.call() : onDelete?.call(),
                      itemBuilder: (_) => [
                        if (onEdit != null)
                          const PopupMenuItem(
                            value: 'edit',
                            child: ListTile(leading: Icon(Icons.edit), title: Text('Edit')),
                          ),
                        if (onDelete != null)
                          const PopupMenuItem(
                            value: 'delete',
                            child: ListTile(leading: Icon(Icons.delete_outline), title: Text('Delete')),
                          ),
                      ],
                    ),
                ],
              ),
              Text(review.title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
              if (review.note.isNotEmpty) ...[
                const SizedBox(height: 4),
                Padding(padding: const EdgeInsets.only(right: 12), child: Text(review.note)),
              ],
              const SizedBox(height: 6),
              Text(
                [
                  subtitle ?? review.userName,
                  if (review.visitedOn != null) 'visited ${ColomboTime.prettyDate(review.visitedOn!)}',
                ].join(' · '),
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
