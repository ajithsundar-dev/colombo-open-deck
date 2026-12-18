// Layer:   ViewModel
// Purpose: Booking form state and rules (route, date, departure, deck, seats, contact).

import '../core/colombo_time.dart';
import '../core/exceptions.dart';
import '../models/booking.dart';
import '../models/bus_route.dart';
import '../models/schedule.dart';
import '../models/seat_availability.dart';
import '../repositories/booking_repository.dart';
import '../repositories/route_repository.dart';
import 'base_viewmodel.dart';

typedef SubmitResult = ({bool ok, bool queued, Booking? booking, String? error});

/// State and rules for creating or editing a booking.
class BookingFormViewModel extends BaseViewModel {
  BookingFormViewModel(this._routes, this._bookings, {this.editing, String? initialRouteId}) {
    if (editing != null) {
      final b = editing!;
      _routeId = b.routeId;
      _date = ColomboTime.parseDate(b.travelDate);
      _scheduleId = b.scheduleId;
      _deck = b.deck;
      _passengers = b.passengers;
      _seats = {...b.seats};
    } else {
      _routeId = initialRouteId;
    }
  }

  final RouteRepository _routes;
  final BookingRepository _bookings;
  final Booking? editing;

  static const maxPassengers = 8;

  List<BusRoute> _routeList = [];
  List<Schedule> _allSchedules = [];

  String? _routeId;
  DateTime? _date;
  String? _scheduleId;
  String _deck = 'upper';
  int _passengers = 1;
  Set<String> _seats = {};

  SeatAvailability? _availability;
  bool _loadingSeats = false;
  String? _seatsError;
  bool _submitting = false;
  Map<String, String> _fieldErrors = {};

  bool get isEditing => editing != null;
  List<BusRoute> get routes => _routeList;
  String? get routeId => _routeId;
  BusRoute? get route => _routeList.where((r) => r.id == _routeId).firstOrNull;
  DateTime? get date => _date;
  String? get scheduleId => _scheduleId;
  Schedule? get schedule => _allSchedules.where((s) => s.id == _scheduleId).firstOrNull;
  String get deck => _deck;
  int get passengers => _passengers;
  Set<String> get seats => _seats;
  bool get loadingSeats => _loadingSeats;
  String? get seatsError => _seatsError;
  bool get submitting => _submitting;
  Map<String, String> get fieldErrors => _fieldErrors;

  /// Seats booked by others. When editing, our own current seats are not counted as taken.
  Set<String> get takenSeats {
    final taken = {...?_availability?.takenSeats};
    final b = editing;
    if (b != null && b.scheduleId == _scheduleId && _date != null && b.travelDate == ColomboTime.dateKey(_date!)) {
      taken.removeAll(b.seats);
    }
    return taken;
  }

  int get deckCapacity => schedule?.seatsFor(_deck) ?? 0;
  double get unitFare => route?.fareFor(_deck) ?? 0;
  double get totalFare => unitFare * _passengers;

  /// Departures for the chosen route on the chosen date, hiding ones that have already left today.
  List<Schedule> get availableSchedules {
    if (_routeId == null || _date == null) return [];
    final now = ColomboTime.now();
    final dateKey = ColomboTime.dateKey(_date!);
    return _allSchedules
        .where((s) => s.routeId == _routeId && s.runsOn(_date!))
        .where((s) => ColomboTime.combine(dateKey, s.departureTime).isAfter(now))
        .toList()
      ..sort((a, b) => a.departureTime.compareTo(b.departureTime));
  }

  /// Days the chosen route runs, for the date picker.
  bool isSelectableDay(DateTime day) {
    if (_routeId == null) return true;
    return _allSchedules.any((s) => s.routeId == _routeId && s.runsOn(day));
  }

  /// Loads the screen data: from the API when online, from the Hive cache when offline.
  Future<void> load() => guard(() async {
        final routes = await _routes.getRoutes();
        final schedules = await _routes.getAllSchedules();
        _routeList = routes.data;
        _allSchedules = schedules.data;
        setCacheInfo(routes.fromCache || schedules.fromCache, routes.cachedAt);
        if (_scheduleId != null) await _loadAvailability();
      });

  void selectRoute(String? id) {
    if (id == _routeId) return;
    _routeId = id;
    _scheduleId = null;
    _availability = null;
    _seats = {};
    if (_date != null && !isSelectableDay(_date!)) _date = null;
    _fieldErrors = {};
    notifyListeners();
  }

  void selectDate(DateTime d) {
    _date = DateTime(d.year, d.month, d.day);
    if (!availableSchedules.any((s) => s.id == _scheduleId)) {
      _scheduleId = null;
      _availability = null;
      _seats = {};
    } else {
      _loadAvailability();
    }
    notifyListeners();
  }

  void selectSchedule(String? id) {
    _scheduleId = id;
    _seats = {};
    notifyListeners();
    _loadAvailability();
  }

  void selectDeck(String deck) {
    if (deck == _deck) return;
    _deck = deck;
    _seats = {};
    notifyListeners();
  }

  void setPassengers(int value) {
    _passengers = value.clamp(1, maxPassengers);
    if (_seats.length > _passengers) _seats = _seats.take(_passengers).toSet();
    notifyListeners();
  }

  /// Returns a message to show if the seat cannot be picked.
  String? toggleSeat(String seatId) {
    if (takenSeats.contains(seatId)) return 'Seat $seatId is already booked';
    if (_seats.contains(seatId)) {
      _seats = {..._seats}..remove(seatId);
    } else if (_seats.length >= _passengers) {
      return 'You have picked $_passengers seat${_passengers == 1 ? '' : 's'}. Add a passenger or unpick one.';
    } else {
      _seats = {..._seats, seatId};
    }
    _fieldErrors.remove('seats');
    notifyListeners();
    return null;
  }

  Future<void> _loadAvailability() async {
    if (_scheduleId == null || _date == null) return;
    _loadingSeats = true;
    _seatsError = null;
    notifyListeners();
    try {
      _availability = await _routes.getAvailability(_scheduleId!, ColomboTime.dateKey(_date!));
    } on NetworkException {
      _availability = null;
      _seatsError = 'Offline: seat availability unknown. Your booking will be confirmed when you are back online.';
    } on AppException catch (e) {
      _availability = null;
      _seatsError = e.message;
    } finally {
      _loadingSeats = false;
      notifyListeners();
    }
  }

  Future<void> refreshSeats() => _loadAvailability();

  /// Checks the parts of the form that are not plain text fields.
  Map<String, String> validateSelections() {
    final errors = <String, String>{};
    if (_routeId == null) errors['route'] = 'Choose a route';
    if (_date == null) errors['travelDate'] = 'Choose a travel date';
    if (_scheduleId == null) errors['scheduleId'] = 'Choose a departure time';
    if (_seats.length != _passengers) {
      errors['seats'] = 'Pick $_passengers seat${_passengers == 1 ? '' : 's'} (${_seats.length} picked)';
    }
    _fieldErrors = errors;
    notifyListeners();
    return errors;
  }

  static String? validateName(String? v) =>
      (v == null || v.trim().length < 2) ? 'Enter the lead passenger\'s name' : null;

  static String? validatePhone(String? v) {
    final value = (v ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (value.isEmpty) return 'Enter a phone number';
    if (!RegExp(r'^\+?\d{9,15}$').hasMatch(value)) return 'Use 9 to 15 digits, e.g. +94771234567';
    return null;
  }

  Future<SubmitResult> submit({required String contactName, required String contactPhone}) async {
    if (validateSelections().isNotEmpty) {
      return (ok: false, queued: false, booking: null, error: 'Please complete the highlighted fields');
    }
    final r = route!;
    final s = schedule!;
    final draft = Booking(
      id: editing?.id ?? '',
      scheduleId: s.id,
      routeId: r.id,
      routeName: r.name,
      routeCode: r.code,
      travelDate: ColomboTime.dateKey(_date!),
      departureTime: s.departureTime,
      deck: _deck,
      passengers: _passengers,
      seats: (_seats.toList()..sort(_seatOrder)),
      contactName: contactName.trim(),
      contactPhone: contactPhone.replaceAll(RegExp(r'[\s-]'), ''),
      totalFare: totalFare,
      busNumber: s.busNumber,
      ticketCode: editing?.ticketCode,
      createdAt: editing?.createdAt,
    );

    _submitting = true;
    notifyListeners();
    try {
      final result = isEditing ? await _bookings.update(draft) : await _bookings.create(draft);
      return (ok: true, queued: result.queued, booking: result.item, error: null);
    } on ApiException catch (e) {
      _fieldErrors = e.fieldErrors;
      if (e.isConflict) {
        await _loadAvailability();
        _seats = _seats.difference(takenSeats);
      }
      return (ok: false, queued: false, booking: null, error: e.message);
    } on AppException catch (e) {
      return (ok: false, queued: false, booking: null, error: e.message);
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }

  static int _seatOrder(String a, String b) => int.parse(a.substring(1)).compareTo(int.parse(b.substring(1)));
}
