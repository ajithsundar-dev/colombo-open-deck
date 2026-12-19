// Layer:   Custom widget
// Purpose: TicketQRCard: boarding pass with an offline QR code.

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/colombo_time.dart';
import '../models/booking.dart';

/// A boarding pass. The QR code is generated on the device from the booking data,
/// so it shows even with no connection. Bookings waiting to sync show a placeholder instead.
class TicketQRCard extends StatelessWidget {
  const TicketQRCard({super.key, required this.booking, this.compact = false, this.onTap});

  final Booking booking;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = booking;
    final qrSize = compact ? 84.0 : 220.0;

    final header = Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Row(
        children: [
          Icon(Icons.directions_bus_filled, color: scheme.onPrimary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${b.routeCode} · ${b.routeName}',
              style: theme.textTheme.titleSmall?.copyWith(color: scheme.onPrimary, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          _StatusChip(booking: b),
        ],
      ),
    );

    final qr = b.ticketCode == null
        ? Container(
            width: qrSize,
            height: qrSize,
            decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  b.syncState == BookingSyncState.failed ? Icons.error_outline : Icons.cloud_upload_outlined,
                  color: scheme.outline,
                  size: compact ? 28 : 48,
                ),
                if (!compact) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      b.syncState == BookingSyncState.failed ? 'Not confirmed' : 'QR appears once this booking syncs',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ],
            ),
          )
        : Container(
            color: Colors.white,
            padding: const EdgeInsets.all(6),
            child: QrImageView(
              data: b.qrPayload,
              size: qrSize - 12,
              padding: EdgeInsets.zero,
              semanticsLabel: 'Ticket QR code ${b.ticketCode}',
            ),
          );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(ColomboTime.prettyDate(b.travelDate), style: theme.textTheme.titleMedium),
        Text(
          'Departs ${ColomboTime.prettyTime(b.departureTime)}${b.busNumber.isEmpty ? '' : ' · Bus ${b.busNumber}'}',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            _pill(
              context,
              b.deck == 'upper' ? Icons.wb_sunny_outlined : Icons.event_seat,
              '${b.deck == 'upper' ? 'Upper' : 'Lower'} deck',
            ),
            _pill(context, Icons.people_alt_outlined, '${b.passengers}'),
            _pill(context, Icons.chair_alt_outlined, b.seats.join(', ')),
          ],
        ),
      ],
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            Padding(
              padding: const EdgeInsets.all(16),
              child: compact
                  ? Row(
                      children: [
                        qr,
                        const SizedBox(width: 16),
                        Expanded(child: details),
                      ],
                    )
                  : Column(
                      children: [
                        Center(child: qr),
                        const SizedBox(height: 12),
                        SelectableText(
                          b.ticketCode ?? 'Pending',
                          style: theme.textTheme.titleLarge?.copyWith(letterSpacing: 2, fontWeight: FontWeight.bold),
                        ),
                        const Divider(height: 28),
                        details,
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(b.contactName, style: theme.textTheme.bodyMedium),
                            Text(
                              lkr.format(b.totalFare),
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        if (b.syncError != null) ...[
                          const SizedBox(height: 12),
                          Text(b.syncError!, style: TextStyle(color: scheme.error)),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(BuildContext context, IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14),
        const SizedBox(width: 4),
        Text(text, style: Theme.of(context).textTheme.labelSmall),
      ],
    ),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final (label, colour) = switch (booking.syncState) {
      BookingSyncState.pending => ('Pending sync', Colors.amber.shade700),
      BookingSyncState.failed => ('Failed', Colors.red.shade900),
      BookingSyncState.synced => (booking.isUpcoming ? 'Confirmed' : 'Used', Colors.green.shade700),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: colour, borderRadius: BorderRadius.circular(10)),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}
