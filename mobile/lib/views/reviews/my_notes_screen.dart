// Layer:   View
// Purpose: All of the user's notes and reviews.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/review.dart';
import '../../viewmodels/reviews_viewmodel.dart';
import '../../viewmodels/stops_viewmodel.dart';
import '../../widgets/state_views.dart';
import 'review_form_screen.dart';
import 'review_tile.dart';

/// All of the signed-in user's notes and reviews across stops.
class MyNotesScreen extends StatelessWidget {
  const MyNotesScreen({super.key, required this.stops});

  /// Passed in because this screen is pushed above the tab providers.
  final StopsViewModel stops;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (c) => ReviewsViewModel(c.read(), c.read())..load(),
    child: _MyNotesView(stops: stops),
  );
}

class _MyNotesView extends StatelessWidget {
  const _MyNotesView({required this.stops});
  final StopsViewModel stops;

  Future<void> _delete(BuildContext context, Review r) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this note?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final vm = context.read<ReviewsViewModel>();
    final ok = await vm.delete(r);
    if (context.mounted) showSnack(context, ok ? 'Note deleted' : vm.actionError!, error: !ok);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReviewsViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('My notes & reviews')),
      body: Column(
        children: [
          CachedDataBanner(visible: vm.fromCache, cachedAt: vm.cachedAt),
          Expanded(
            child: Builder(
              builder: (context) {
                if (vm.isLoading && vm.reviews.isEmpty) return const LoadingView();
                if (vm.hasError && vm.reviews.isEmpty) return ErrorView(message: vm.error!, onRetry: vm.load);
                if (vm.reviews.isEmpty) {
                  return const EmptyView(
                    icon: Icons.edit_note,
                    title: 'No notes yet',
                    subtitle: 'Open a stop in Explore and tap "Add note".',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => vm.load(silent: true),
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: vm.reviews.length,
                    itemBuilder: (context, i) {
                      final r = vm.reviews[i];
                      final stopName = stops.byId(r.stopId)?.name ?? r.stopId;
                      return ReviewTile(
                        review: r,
                        subtitle: stopName,
                        onEdit: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ChangeNotifierProvider.value(
                              value: vm,
                              child: ReviewFormScreen(stopId: r.stopId, stopName: stopName, existing: r),
                            ),
                          ),
                        ),
                        onDelete: () => _delete(context, r),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
