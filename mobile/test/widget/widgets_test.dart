import 'package:colombo_open_deck/core/app_theme.dart';
import 'package:colombo_open_deck/models/booking.dart';
import 'package:colombo_open_deck/models/stop.dart';
import 'package:colombo_open_deck/widgets/bus_route_timeline.dart';
import 'package:colombo_open_deck/widgets/deck_seat_picker.dart';
import 'package:colombo_open_deck/widgets/ticket_qr_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

Widget wrap(Widget child) => MaterialApp(theme: AppTheme.light(), home: Scaffold(body: SingleChildScrollView(child: child)));

Booking booking({String? ticket = 'COD-ABCD1234'}) => Booking(
      id: ticket == null ? 'local-1' : 'b1',
      scheduleId: 'hl-0830',
      routeId: 'heritage-loop',
      routeName: 'Heritage Loop',
      routeCode: 'HL',
      travelDate: '2099-12-20',
      departureTime: '08:30',
      deck: 'upper',
      passengers: 2,
      seats: const ['U1', 'U2'],
      contactName: 'Ajith',
      contactPhone: '+94771234567',
      totalFare: 5000,
      ticketCode: ticket,
      syncState: ticket == null ? BookingSyncState.pending : BookingSyncState.synced,
    );

void main() {
  testWidgets('DeckSeatPicker lets you pick free seats but not taken ones', (tester) async {
    final tapped = <String>[];
    await tester.pumpWidget(wrap(DeckSeatPicker(
      deck: 'upper',
      capacity: 8,
      selected: const {'U1'},
      taken: const {'U2'},
      onSeatTap: tapped.add,
    )));

    expect(find.text('U1'), findsOneWidget);
    expect(find.text('U2'), findsNothing); // taken seats show an X instead of a label
    expect(find.text('U8'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('seat-U3')));
    expect(tapped, ['U3']);
  });

  testWidgets('TicketQRCard shows a QR code for a confirmed booking', (tester) async {
    await tester.pumpWidget(wrap(TicketQRCard(booking: booking())));
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('COD-ABCD1234'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
  });

  testWidgets('TicketQRCard shows a pending placeholder before sync', (tester) async {
    await tester.pumpWidget(wrap(TicketQRCard(booking: booking(ticket: null))));
    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('Pending sync'), findsOneWidget);
  });

  testWidgets('BusRouteTimeline lists stops and reports taps', (tester) async {
    Stop? tapped;
    const stops = [
      Stop(id: 'a', name: 'Galle Face Green', category: 'beach', story: '', lat: 0, lng: 0),
      Stop(id: 'b', name: 'Lotus Tower', category: 'landmark', story: '', lat: 0, lng: 0),
    ];
    await tester.pumpWidget(wrap(BusRouteTimeline(
      stops: stops,
      colour: Colors.red,
      minutesBetweenStops: 15,
      onStopTap: (s) => tapped = s,
    )));
    expect(find.text('Departure'), findsOneWidget);
    expect(find.text('≈ +15 min'), findsOneWidget);
    await tester.tap(find.text('Lotus Tower'));
    expect(tapped?.id, 'b');
  });
}
