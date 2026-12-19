// Layer:   View
// Purpose: Explore stops grid with search, filters and offline saving.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../viewmodels/stops_viewmodel.dart';
import '../../widgets/state_views.dart';
import '../../widgets/stop_image.dart';
import 'stop_detail_screen.dart';

class StopsScreen extends StatelessWidget {
  const StopsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<StopsViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore stops'),
        actions: [
          IconButton(
            tooltip: vm.savedOnly ? 'Show all stops' : 'Show saved stops only',
            onPressed: vm.toggleSavedOnly,
            icon: Icon(vm.savedOnly ? Icons.bookmark : Icons.bookmark_border),
          ),
        ],
      ),
      body: Column(
        children: [
          CachedDataBanner(visible: vm.fromCache, cachedAt: vm.cachedAt),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: SearchBar(
              hintText: 'Search attractions',
              leading: const Icon(Icons.search),
              onChanged: vm.search,
              elevation: const WidgetStatePropertyAll(0),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: [
                for (final c in vm.categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      avatar: Icon(AppTheme.categoryIcon(c), size: 16),
                      label: Text(c[0].toUpperCase() + c.substring(1)),
                      selected: vm.category == c,
                      onSelected: (_) => vm.selectCategory(c),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Builder(
              builder: (context) {
                if (vm.isLoading) return const LoadingView();
                if (vm.hasError) return ErrorView(message: vm.error!, onRetry: vm.load);
                final stops = vm.stops;
                if (stops.isEmpty) {
                  return EmptyView(
                    icon: vm.savedOnly ? Icons.bookmark_border : Icons.search_off,
                    title: vm.savedOnly ? 'No saved stops yet' : 'No stops found',
                    subtitle: vm.savedOnly ? 'Tap the bookmark on a stop to read it offline.' : null,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => vm.load(silent: true),
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 240,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.8,
                    ),
                    itemCount: stops.length,
                    itemBuilder: (context, i) {
                      final stop = stops[i];
                      final saved = vm.isSaved(stop);
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () =>
                              Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => StopDetailScreen(stop: stop))),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Stack(
                                children: [
                                  StopImage(stop: stop, height: 120, borderRadius: 0),
                                  Positioned(
                                    right: 4,
                                    top: 4,
                                    child: IconButton.filledTonal(
                                      tooltip: saved ? 'Remove from saved' : 'Save for offline',
                                      onPressed: () async {
                                        final nowSaved = await vm.toggleSaved(stop);
                                        if (context.mounted) {
                                          showSnack(
                                            context,
                                            nowSaved ? '${stop.name} saved for offline reading' : 'Removed from saved',
                                          );
                                        }
                                      },
                                      icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border, size: 20),
                                    ),
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      stop.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      stop.entryFee ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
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
