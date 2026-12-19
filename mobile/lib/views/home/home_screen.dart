// Layer:   View
// Purpose: Home dashboard screen.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/colombo_time.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/home_viewmodel.dart';
import '../../widgets/state_views.dart';
import '../../widgets/stop_image.dart';
import '../../widgets/sync_status_badge.dart';
import '../../widgets/ticket_qr_card.dart';
import '../booking/booking_form_screen.dart';
import '../routes/route_detail_screen.dart';
import '../stops/stop_detail_screen.dart';
import '../tickets/ticket_detail_screen.dart';
import 'home_shell.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final user = context.watch<AuthViewModel>().user;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ayubowan, ${user?.firstName ?? 'traveller'}', style: theme.textTheme.titleLarge),
            Text('Where to today?', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
          ],
        ),
        actions: const [SyncStatusBadge(), SizedBox(width: 12)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'book-home',
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BookingFormScreen())),
        icon: const Icon(Icons.event_seat),
        label: const Text('Book a seat'),
      ),
      body: Builder(
        builder: (context) {
          if (vm.isLoading && vm.routes.isEmpty) return const LoadingView(message: 'Loading timetable…');
          if (vm.hasError && vm.routes.isEmpty) return ErrorView(message: vm.error!, onRetry: vm.load);
          return RefreshIndicator(
            onRefresh: vm.load,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                CachedDataBanner(visible: vm.fromCache, cachedAt: vm.cachedAt),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: _NextDepartureCard(vm: vm),
                ),
                _SectionHeader(
                  title: 'Upcoming trips',
                  action: vm.upcomingBookings.isEmpty ? null : 'See all',
                  onAction: () => HomeShell.of(context)?.goTo(3),
                ),
                if (vm.upcomingBookings.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Card(
                      child: ListTile(
                        leading: Icon(Icons.confirmation_number_outlined),
                        title: Text('No trips booked yet'),
                        subtitle: Text('Book a seat on the open top deck to see the city.'),
                      ),
                    ),
                  )
                else
                  for (final b in vm.upcomingBookings)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: TicketQRCard(
                        booking: b,
                        compact: true,
                        onTap: () =>
                            Navigator.of(context)
                                .push(MaterialPageRoute(builder: (_) => TicketDetailScreen(bookingId: b.id))),
                      ),
                    ),
                _SectionHeader(
                  title: 'Featured stops',
                  action: 'Explore',
                  onAction: () => HomeShell.of(context)?.goTo(2),
                ),
                SizedBox(
                  height: 190,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: vm.featuredStops.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final stop = vm.featuredStops[i];
                      return SizedBox(
                        width: 170,
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () =>
                                Navigator.of(context)
                                    .push(MaterialPageRoute(builder: (_) => StopDetailScreen(stop: stop))),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                StopImage(stop: stop, height: 110, borderRadius: 0),
                                Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Text(
                                    stop.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                _SectionHeader(
                  title: 'Our routes',
                  action: 'All routes',
                  onAction: () => HomeShell.of(context)?.goTo(1),
                ),
                for (final r in vm.routes)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.hex(r.colour),
                      child: Text(
                        r.code,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                    title: Text(r.name),
                    subtitle: Text('${r.durationMinutes} min · from ${lkr.format(r.fareLower)}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => RouteDetailScreen(routeId: r.id))),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NextDepartureCard extends StatelessWidget {
  const _NextDepartureCard({required this.vm});
  final HomeViewModel vm;

  @override
  Widget build(BuildContext context) {
    final next = vm.nextDeparture;
    final theme = Theme.of(context);
    final colour = next == null ? AppTheme.busRed : AppTheme.hex(next.route.colour);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(colors: [colour, Color.lerp(colour, Colors.black, 0.35)!]),
      ),
      child: next == null
          ? const Text('No departures in the next week', style: TextStyle(color: Colors.white))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.schedule, color: Colors.white70, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      'NEXT DEPARTURE',
                      style: theme.textTheme.labelMedium?.copyWith(color: Colors.white70, letterSpacing: 1.2),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  ColomboTime.countdown(vm.countdown ?? Duration.zero),
                  style: theme.textTheme.displaySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  '${next.route.name}\n${ColomboTime.prettyTime(next.schedule.departureTime)}'
                  '${ColomboTime.dateKey(next.departsAt) == ColomboTime.dateKey(ColomboTime.now()) ? ' today' : ', ${ColomboTime.prettyDate(ColomboTime.dateKey(next.departsAt))}'}'
                  ' · Bus ${next.schedule.busNumber}',
                  style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                  onPressed: () =>
                      Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => BookingFormScreen(initialRouteId: next.route.id))),
                  icon: const Icon(Icons.event_seat, size: 18),
                  label: const Text('Book this route'),
                ),
              ],
            ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 8, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        ),
        if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
      ],
    ),
  );
}
