// Layer:   View
// Purpose: Route detail: fares, today's departures and stop timeline.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/colombo_time.dart';
import '../../viewmodels/route_detail_viewmodel.dart';
import '../../widgets/bus_route_timeline.dart';
import '../../widgets/state_views.dart';
import '../booking/booking_form_screen.dart';
import '../stops/stop_detail_screen.dart';

class RouteDetailScreen extends StatelessWidget {
  const RouteDetailScreen({super.key, required this.routeId});
  final String routeId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => RouteDetailViewModel(c.read(), routeId)..load(),
      child: const _RouteDetailView(),
    );
  }
}

class _RouteDetailView extends StatelessWidget {
  const _RouteDetailView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RouteDetailViewModel>();
    final route = vm.route;
    final theme = Theme.of(context);

    if (route == null) {
      return Scaffold(
        appBar: AppBar(),
        body: vm.hasError ? ErrorView(message: vm.error!, onRetry: vm.load) : const LoadingView(),
      );
    }

    final colour = AppTheme.hex(route.colour);
    final next = vm.nextToday;
    final perStop = route.stops.length > 1 ? (route.durationMinutes / (route.stops.length - 1)).round() : null;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: colour,
        foregroundColor: Colors.white,
        title: Text('${route.code} · ${route.name}'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'book-route',
        onPressed: () =>
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookingFormScreen(initialRouteId: route.id))),
        icon: const Icon(Icons.event_seat),
        label: const Text('Book this route'),
      ),
      body: RefreshIndicator(
        onRefresh: vm.load,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            CachedDataBanner(visible: vm.fromCache, cachedAt: vm.cachedAt),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(route.description, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _Stat(icon: Icons.timer_outlined, label: 'Duration', value: '${route.durationMinutes} min'),
                      _Stat(icon: Icons.event_seat, label: 'Lower deck', value: lkr.format(route.fareLower)),
                      _Stat(icon: Icons.wb_sunny_outlined, label: 'Upper deck', value: lkr.format(route.fareUpper)),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                "Today's departures",
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: vm.todaysDepartures.isEmpty
                  ? const Text('No departures today on this route.')
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in vm.todaysDepartures)
                          Chip(
                            avatar: Icon(
                              s.id == next?.id ? Icons.directions_bus : Icons.schedule,
                              size: 16,
                              color: s.id == next?.id ? Colors.white : null,
                            ),
                            backgroundColor: s.id == next?.id ? colour : null,
                            label: Text(
                              '${ColomboTime.prettyTime(s.departureTime)}${s.id == next?.id ? ' · next' : ''}',
                              style: TextStyle(color: s.id == next?.id ? Colors.white : null),
                            ),
                          ),
                      ],
                    ),
            ),
            if (route.schedules.any((s) => s.days.length < 7))
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Some departures run on selected days only: '
                  '${route.schedules.where((s) => s.days.length < 7).map((s) => '${ColomboTime.prettyTime(s.departureTime)} (${s.days.join(', ')})').join('; ')}',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text('Stops', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: BusRouteTimeline(
                stops: route.stops,
                colour: colour,
                minutesBetweenStops: perStop,
                onStopTap: (stop) =>
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => StopDetailScreen(stop: stop))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );
}
