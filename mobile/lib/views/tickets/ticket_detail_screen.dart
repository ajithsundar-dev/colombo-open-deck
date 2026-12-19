// Layer:   View
// Purpose: Full ticket with QR code, edit and cancel (works offline).

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/booking.dart';
import '../../repositories/booking_repository.dart';
import '../../widgets/state_views.dart';
import '../../widgets/ticket_qr_card.dart';
import '../booking/booking_form_screen.dart';

/// Full-size ticket with QR code, plus edit and cancel. Reads from the local cache so it works offline.
class TicketDetailScreen extends StatefulWidget {
  const TicketDetailScreen({super.key, required this.bookingId});
  final String bookingId;

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  late String _id = widget.bookingId;

  Booking? _find(BookingRepository repo) {
    final all = repo.cached;
    final exact = all.where((b) => b.id == _id).firstOrNull;
    return exact;
  }

  Future<void> _cancel(Booking booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.cancel_outlined),
        title: const Text('Cancel this booking?'),
        content: Text('Seats ${booking.seats.join(', ')} will be released. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep booking')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Cancel booking')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final repo = context.read<BookingRepository>();
    try {
      var queued = false;
      if (booking.syncState == BookingSyncState.failed && booking.isLocal) {
        await repo.discardFailed(booking);
      } else {
        queued = await repo.delete(booking);
      }
      if (!mounted) return;
      showSnack(
        context,
        queued ? 'Cancelled offline. The server will be updated when you are online.' : 'Booking cancelled',
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<BookingRepository>();
    return StreamBuilder<void>(
      stream: repo.changes,
      builder: (context, _) {
        var booking = _find(repo);
        // A booking made offline gets a new id once it syncs; follow it by ticket details.
        if (booking == null && _id.startsWith('local-')) {
          final synced = repo.cached.where((b) => !b.isLocal).toList()
            ..sort((a, b) => (b.createdAt ?? '').compareTo(a.createdAt ?? ''));
          if (synced.isNotEmpty) {
            booking = synced.first;
            _id = booking.id;
          }
        }
        if (booking == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyView(icon: Icons.confirmation_number_outlined, title: 'This booking no longer exists'),
          );
        }
        final b = booking;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Ticket'),
            actions: [
              if (b.isUpcoming)
                IconButton(
                  tooltip: 'Edit booking',
                  onPressed: b.syncState == BookingSyncState.failed
                      ? null
                      : () =>
                            Navigator.of(context)
                                .push(MaterialPageRoute(builder: (_) => BookingFormScreen(editing: b))),
                  icon: const Icon(Icons.edit_outlined),
                ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TicketQRCard(booking: b),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.offline_bolt_outlined, size: 18, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 6),
                  const Expanded(child: Text('This ticket is stored on your phone and works without internet.')),
                ],
              ),
              const SizedBox(height: 24),
              if (b.isUpcoming || b.syncState == BookingSyncState.failed)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: () => _cancel(b),
                  icon: const Icon(Icons.cancel_outlined),
                  label: Text(b.syncState == BookingSyncState.failed ? 'Remove failed booking' : 'Cancel booking'),
                ),
            ],
          ),
        );
      },
    );
  }
}
