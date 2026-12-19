// Layer:   View
// Purpose: Stop guide: story, hours, fee, tips and notes/reviews.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/review.dart';
import '../../models/stop.dart';
import '../../repositories/stop_repository.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/reviews_viewmodel.dart';
import '../../widgets/rating_stars.dart';
import '../../widgets/state_views.dart';
import '../../widgets/stop_image.dart';
import '../reviews/review_form_screen.dart';
import '../reviews/review_tile.dart';

class StopDetailScreen extends StatelessWidget {
  const StopDetailScreen({super.key, required this.stop});
  final Stop stop;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => ReviewsViewModel(c.read(), c.read(), stopId: stop.id)..load(),
      child: _StopDetailView(stop: stop),
    );
  }
}

class _StopDetailView extends StatefulWidget {
  const _StopDetailView({required this.stop});
  final Stop stop;

  @override
  State<_StopDetailView> createState() => _StopDetailViewState();
}

class _StopDetailViewState extends State<_StopDetailView> {
  late bool _saved = context.read<StopRepository>().isSaved(widget.stop.id);

  Future<void> _toggleSaved() async {
    final saved = await context.read<StopRepository>().toggleSaved(widget.stop);
    setState(() => _saved = saved);
    if (mounted) showSnack(context, saved ? 'Saved: readable offline' : 'Removed from saved');
  }

  Future<void> _openForm({Review? existing}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<ReviewsViewModel>(),
          child: ReviewFormScreen(stopId: widget.stop.id, stopName: widget.stop.name, existing: existing),
        ),
      ),
    );
  }

  Future<void> _delete(Review review) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this note?'),
        content: Text('"${review.title}" will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final vm = context.read<ReviewsViewModel>();
    final ok = await vm.delete(review);
    if (mounted) showSnack(context, ok ? 'Note deleted' : vm.actionError!, error: !ok);
  }

  @override
  Widget build(BuildContext context) {
    final stop = widget.stop;
    final vm = context.watch<ReviewsViewModel>();
    final uid = context.watch<AuthViewModel>().user?.uid;
    final theme = Theme.of(context);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-note',
        onPressed: () => _openForm(),
        icon: const Icon(Icons.rate_review_outlined),
        label: const Text('Add note'),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            actions: [
              IconButton(
                tooltip: _saved ? 'Remove from saved' : 'Save for offline',
                onPressed: _toggleSaved,
                icon: Icon(_saved ? Icons.bookmark : Icons.bookmark_border),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(stop.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              background: StopImage(stop: stop, height: 300, borderRadius: 0),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Chip(
                        avatar: Icon(AppTheme.categoryIcon(stop.category), size: 16),
                        label: Text(stop.category[0].toUpperCase() + stop.category.substring(1)),
                      ),
                      const Spacer(),
                      if (vm.averageRating != null) ...[
                        RatingStars(rating: vm.averageRating!, size: 18),
                        const SizedBox(width: 4),
                        Text(vm.averageRating!.toStringAsFixed(1), style: theme.textTheme.titleSmall),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(stop.story, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)),
                  const SizedBox(height: 16),
                  Card(
                    child: Column(
                      children: [
                        if (stop.openingHours != null)
                          ListTile(
                            leading: const Icon(Icons.access_time),
                            title: const Text('Opening hours'),
                            subtitle: Text(stop.openingHours!),
                          ),
                        if (stop.entryFee != null)
                          ListTile(
                            leading: const Icon(Icons.payments_outlined),
                            title: const Text('Entry fee'),
                            subtitle: Text(stop.entryFee!),
                          ),
                        ListTile(
                          leading: const Icon(Icons.location_on_outlined),
                          title: const Text('Location'),
                          subtitle: Text('${stop.lat.toStringAsFixed(4)}, ${stop.lng.toStringAsFixed(4)}'),
                        ),
                      ],
                    ),
                  ),
                  if (stop.tips.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text('Tips', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    for (final tip in stop.tips)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.lightbulb_outline, size: 18, color: theme.colorScheme.primary),
                            const SizedBox(width: 8),
                            Expanded(child: Text(tip)),
                          ],
                        ),
                      ),
                  ],
                  const SizedBox(height: 24),
                  Text('Notes & reviews', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  if (vm.fromCache) Text('Offline: showing saved notes', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
          if (vm.isLoading && vm.reviews.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(padding: EdgeInsets.all(24), child: LoadingView()),
            )
          else if (vm.hasError && vm.reviews.isEmpty)
            SliverToBoxAdapter(
              child: ErrorView(message: vm.error!, onRetry: vm.load),
            )
          else if (vm.reviews.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No notes yet. Be the first to share a tip about this stop!'),
              ),
            )
          else
            SliverList.builder(
              itemCount: vm.reviews.length,
              itemBuilder: (context, i) {
                final r = vm.reviews[i];
                final mine = r.userId == uid;
                return ReviewTile(
                  review: r,
                  onEdit: mine ? () => _openForm(existing: r) : null,
                  onDelete: mine ? () => _delete(r) : null,
                );
              },
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 96)),
        ],
      ),
    );
  }
}
