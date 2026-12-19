// Layer:   View
// Purpose: Routes and timetable list with search.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/colombo_time.dart';
import '../../viewmodels/routes_viewmodel.dart';
import '../../widgets/state_views.dart';
import 'route_detail_screen.dart';

class RoutesScreen extends StatelessWidget {
  const RoutesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RoutesViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Routes & timetable')),
      body: Column(
        children: [
          CachedDataBanner(visible: vm.fromCache, cachedAt: vm.cachedAt),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SearchBar(
              hintText: 'Search routes or stops, e.g. Gangaramaya',
              leading: const Icon(Icons.search),
              onChanged: vm.search,
              elevation: const WidgetStatePropertyAll(0),
            ),
          ),
          Expanded(
            child: Builder(
              builder: (context) {
                if (vm.isLoading) return const LoadingView();
                if (vm.hasError) return ErrorView(message: vm.error!, onRetry: vm.load);
                final routes = vm.routes;
                if (routes.isEmpty) {
                  return EmptyView(
                    icon: Icons.search_off,
                    title: 'No routes match "${vm.query}"',
                    subtitle: 'Try a stop name like Galle Face or Fort.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => vm.load(silent: true),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: routes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final r = routes[i];
                      final colour = AppTheme.hex(r.colour);
                      final stops = vm.stopsFor(r);
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () =>
                              Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => RouteDetailScreen(routeId: r.id))),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(height: 6, color: colour),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: colour,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            r.code,
                                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(child: Text(r.name, style: Theme.of(context).textTheme.titleMedium)),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(r.description, style: Theme.of(context).textTheme.bodyMedium),
                                    const SizedBox(height: 8),
                                    Text(
                                      stops.map((s) => s.name.split(' (').first).join('  ›  '),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colour),
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      children: [
                                        Chip(
                                          avatar: const Icon(Icons.timer_outlined, size: 16),
                                          label: Text('${r.durationMinutes} min'),
                                        ),
                                        Chip(
                                          avatar: const Icon(Icons.place_outlined, size: 16),
                                          label: Text('${r.stopIds.length} stops'),
                                        ),
                                        Chip(
                                          avatar: const Icon(Icons.payments_outlined, size: 16),
                                          label: Text('${lkr.format(r.fareLower)} – ${lkr.format(r.fareUpper)}'),
                                        ),
                                      ],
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
