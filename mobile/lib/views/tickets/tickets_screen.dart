// Layer:   View
// Purpose: My tickets list (upcoming and past).

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/booking.dart';
import '../../viewmodels/tickets_viewmodel.dart';
import '../../widgets/state_views.dart';
import '../../widgets/sync_status_badge.dart';
import '../../widgets/ticket_qr_card.dart';
import '../booking/booking_form_screen.dart';
import 'ticket_detail_screen.dart';

class TicketsScreen extends StatelessWidget {
  const TicketsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TicketsViewModel>();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My tickets'),
          actions: const [SyncStatusBadge(), SizedBox(width: 12)],
          bottom: TabBar(
            tabs: [
              Tab(text: 'Upcoming (${vm.upcoming.length})'),
              Tab(text: 'Past (${vm.past.length})'),
            ],
          ),
        ),
        body: Column(
          children: [
            CachedDataBanner(visible: vm.fromCache, cachedAt: vm.cachedAt),
            Expanded(
              child: Builder(
                builder: (context) {
                  if (vm.isLoading && vm.upcoming.isEmpty && vm.past.isEmpty) return const LoadingView();
                  if (vm.hasError && vm.upcoming.isEmpty && vm.past.isEmpty) {
                    return ErrorView(message: vm.error!, onRetry: vm.load);
                  }
                  return TabBarView(
                    children: [
                      _TicketList(
                        bookings: vm.upcoming,
                        onRefresh: () => vm.load(silent: true),
                        empty: EmptyView(
                          icon: Icons.confirmation_number_outlined,
                          title: 'No upcoming trips',
                          subtitle: 'Your tickets will appear here and work without internet.',
                          action: FilledButton.icon(
                            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                            onPressed: () =>
                                Navigator.of(context)
                                    .push(MaterialPageRoute(builder: (_) => const BookingFormScreen())),
                            icon: const Icon(Icons.event_seat),
                            label: const Text('Book a seat'),
                          ),
                        ),
                      ),
                      _TicketList(
                        bookings: vm.past,
                        onRefresh: () => vm.load(silent: true),
                        empty: const EmptyView(icon: Icons.history, title: 'No past trips yet'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketList extends StatelessWidget {
  const _TicketList({required this.bookings, required this.onRefresh, required this.empty});
  final List<Booking> bookings;
  final Future<void> Function() onRefresh;
  final Widget empty;

  @override
  Widget build(BuildContext context) {
    if (bookings.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(children: [empty]),
      );
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: bookings.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) => TicketQRCard(
          booking: bookings[i],
          compact: true,
          onTap: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => TicketDetailScreen(bookingId: bookings[i].id))),
        ),
      ),
    );
  }
}
