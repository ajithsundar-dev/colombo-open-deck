// Layer:   View
// Purpose: Book or edit a seat (Create / Update of bookings).

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/colombo_time.dart';
import '../../models/booking.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/booking_form_viewmodel.dart';
import '../../widgets/deck_seat_picker.dart';
import '../../widgets/state_views.dart';
import '../tickets/ticket_detail_screen.dart';

/// Book a new seat, or edit an existing booking when [editing] is given.
class BookingFormScreen extends StatelessWidget {
  const BookingFormScreen({super.key, this.initialRouteId, this.editing});

  final String? initialRouteId;
  final Booking? editing;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (c) => BookingFormViewModel(c.read(), c.read(), editing: editing, initialRouteId: initialRouteId)..load(),
    child: _BookingFormView(editing: editing),
  );
}

class _BookingFormView extends StatefulWidget {
  const _BookingFormView({this.editing});
  final Booking? editing;

  @override
  State<_BookingFormView> createState() => _BookingFormViewState();
}

class _BookingFormViewState extends State<_BookingFormView> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.editing?.contactName ?? context.read<AuthViewModel>().user?.displayName,
  );
  late final _phone = TextEditingController(text: widget.editing?.contactPhone);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _pickDate(BookingFormViewModel vm) async {
    final today = ColomboTime.today();
    var initial = vm.date ?? today;
    // The picker requires the initial date to be selectable.
    for (var i = 0; i < 14 && !vm.isSelectableDay(initial); i++) {
      initial = initial.add(const Duration(days: 1));
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
      selectableDayPredicate: vm.isSelectableDay,
      helpText: 'Travel date',
    );
    if (picked != null) vm.selectDate(picked);
  }

  Future<void> _submit(BookingFormViewModel vm) async {
    final textOk = _formKey.currentState!.validate();
    final selectionsOk = vm.validateSelections().isEmpty;
    if (!textOk || !selectionsOk) {
      showSnack(context, 'Please fix the highlighted fields', error: true);
      return;
    }
    final result = await vm.submit(contactName: _name.text, contactPhone: _phone.text);
    if (!mounted) return;
    if (!result.ok) {
      showSnack(context, result.error ?? 'Booking failed', error: true);
      return;
    }
    showSnack(
      context,
      result.queued
          ? 'Saved offline. Your booking will be confirmed when you are back online.'
          : vm.isEditing
          ? 'Booking updated'
          : 'Booked! Your ticket is ready.',
    );
    if (vm.isEditing) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context)
          .pushReplacement(MaterialPageRoute(builder: (_) => TicketDetailScreen(bookingId: result.booking!.id)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BookingFormViewModel>();
    final theme = Theme.of(context);
    final errors = vm.fieldErrors;

    return Scaffold(
      appBar: AppBar(title: Text(vm.isEditing ? 'Edit booking' : 'Book a seat')),
      body: Builder(
        builder: (context) {
          if (vm.isLoading && vm.routes.isEmpty) return const LoadingView();
          if (vm.hasError && vm.routes.isEmpty) return ErrorView(message: vm.error!, onRetry: vm.load);
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
              children: [
                if (vm.fromCache)
                  const Padding(padding: EdgeInsets.only(bottom: 8), child: CachedDataBanner(visible: true)),
                _StepTitle(number: 1, title: 'Route'),
                DropdownButtonFormField<String>(
                  initialValue: vm.routeId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Choose a route',
                    prefixIcon: const Icon(Icons.alt_route),
                    errorText: errors['route'],
                  ),
                  items: [
                    for (final r in vm.routes)
                      DropdownMenuItem(
                        value: r.id,
                        child: Row(
                          children: [
                            CircleAvatar(radius: 6, backgroundColor: AppTheme.hex(r.colour)),
                            const SizedBox(width: 8),
                            Expanded(child: Text('${r.code} · ${r.name}', overflow: TextOverflow.ellipsis)),
                          ],
                        ),
                      ),
                  ],
                  onChanged: vm.isEditing ? null : vm.selectRoute,
                ),
                const SizedBox(height: 20),
                _StepTitle(number: 2, title: 'Date & departure'),
                InkWell(
                  onTap: vm.routeId == null ? null : () => _pickDate(vm),
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Travel date',
                      prefixIcon: const Icon(Icons.calendar_month),
                      errorText: errors['travelDate'],
                      enabled: vm.routeId != null,
                    ),
                    child: Text(
                      vm.date == null ? 'Select a date' : ColomboTime.prettyDate(ColomboTime.dateKey(vm.date!)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (vm.date != null && vm.availableSchedules.isEmpty)
                  Text(
                    'No more departures on this date. Try another day.',
                    style: TextStyle(color: theme.colorScheme.error),
                  )
                else if (vm.date != null)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in vm.availableSchedules)
                        ChoiceChip(
                          label: Text(ColomboTime.prettyTime(s.departureTime)),
                          selected: vm.scheduleId == s.id,
                          onSelected: (_) => vm.selectSchedule(s.id),
                        ),
                    ],
                  ),
                if (errors['scheduleId'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(errors['scheduleId']!, style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
                  ),
                const SizedBox(height: 20),
                _StepTitle(number: 3, title: 'Deck & passengers'),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'upper', icon: Icon(Icons.wb_sunny_outlined), label: Text('Upper (open)')),
                    ButtonSegment(value: 'lower', icon: Icon(Icons.event_seat), label: Text('Lower (covered)')),
                  ],
                  selected: {vm.deck},
                  onSelectionChanged: (v) => vm.selectDeck(v.first),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.people_alt_outlined),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Passengers', style: theme.textTheme.titleSmall)),
                    IconButton.outlined(
                      tooltip: 'Remove passenger',
                      onPressed: vm.passengers > 1 ? () => vm.setPassengers(vm.passengers - 1) : null,
                      icon: const Icon(Icons.remove),
                    ),
                    SizedBox(
                      width: 40,
                      child: Text('${vm.passengers}', textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
                    ),
                    IconButton.outlined(
                      tooltip: 'Add passenger',
                      onPressed: vm.passengers < BookingFormViewModel.maxPassengers
                          ? () => vm.setPassengers(vm.passengers + 1)
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _StepTitle(number: 4, title: 'Seats'),
                if (vm.schedule == null)
                  const Text('Choose a date and departure to see the seat map.')
                else ...[
                  if (vm.loadingSeats) const LinearProgressIndicator(),
                  if (vm.seatsError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, size: 18, color: theme.colorScheme.tertiary),
                          const SizedBox(width: 6),
                          Expanded(child: Text(vm.seatsError!, style: theme.textTheme.bodySmall)),
                          TextButton(onPressed: vm.refreshSeats, child: const Text('Retry')),
                        ],
                      ),
                    ),
                  DeckSeatPicker(
                    deck: vm.deck,
                    capacity: vm.deckCapacity,
                    selected: vm.seats,
                    taken: vm.takenSeats,
                    onSeatTap: (id) {
                      final message = vm.toggleSeat(id);
                      if (message != null) showSnack(context, message);
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Selected: ${vm.seats.isEmpty ? 'none' : (vm.seats.toList()..sort()).join(', ')} (${vm.seats.length}/${vm.passengers})',
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (errors['seats'] != null)
                    Text(errors['seats']!, style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
                ],
                const SizedBox(height: 20),
                _StepTitle(number: 5, title: 'Lead passenger'),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Full name',
                    prefixIcon: const Icon(Icons.badge_outlined),
                    errorText: errors['contactName'],
                  ),
                  validator: BookingFormViewModel.validateName,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Mobile number',
                    hintText: '+94 77 123 4567',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    errorText: errors['contactPhone'],
                  ),
                  validator: BookingFormViewModel.validatePhone,
                ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: vm.routes.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainer,
                  border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total', style: theme.textTheme.bodySmall),
                          Text(
                            lkr.format(vm.totalFare),
                            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          if (vm.route != null)
                            Text('${vm.passengers} × ${lkr.format(vm.unitFare)}', style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 180,
                      child: FilledButton(
                        onPressed: vm.submitting ? null : () => _submit(vm),
                        child: vm.submitting
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(vm.isEditing ? 'Save changes' : 'Confirm booking'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _StepTitle extends StatelessWidget {
  const _StepTitle({required this.number, required this.title});
  final int number;
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        CircleAvatar(radius: 12, child: Text('$number', style: const TextStyle(fontSize: 12))),
        const SizedBox(width: 8),
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
      ],
    ),
  );
}
