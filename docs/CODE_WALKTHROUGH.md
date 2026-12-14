# Code walkthrough

A map of how the code fits together, for the presentation's code walkthrough and for viva questions.
Read it with the code open beside it.

## 1. Layers

| Layer | Folder | Rule |
| --- | --- | --- |
| View | `mobile/lib/views/`, `mobile/lib/widgets/` | Draws state, forwards taps. No HTTP, no Hive. |
| ViewModel | `mobile/lib/viewmodels/` | Holds screen state (`ChangeNotifier`), form rules, calls repositories. |
| Repository | `mobile/lib/repositories/` | Decides *where* data comes from: API, Hive cache, or the offline queue. |
| Service | `mobile/lib/services/` | Talks to one thing: Dio (`api/`), Hive (`hive/`), Firebase Auth, connectivity. |
| Model | `mobile/lib/models/` | Plain classes with `fromJson` / `toJson`. |

Wiring happens once in `main.dart`: services are created, then repositories, then `SyncService`.
`app.dart` puts repositories and app-wide notifiers into `MultiProvider`. Each tab's ViewModel is created in
`views/home/home_shell.dart`; detail screens create their own ViewModel with `ChangeNotifierProvider(create: ...)`.

Why Provider: it is the approach the Flutter team documents for simple app state, it needs no code generation,
and `context.watch` / `context.read` make the data flow easy to follow and explain.

## 2. Flow: opening the Routes tab (online and offline)

1. `RoutesScreen` watches `RoutesViewModel`.
2. `RoutesViewModel.load()` runs inside `guard()` (`base_viewmodel.dart`), which sets `loading`, then `ready` or `error`.
3. It calls `RouteRepository.getRoutes()`:
   - **Online:** `ApiService.getRoutes()` → `ApiClient.get('/routes')` → JSON → `BusRoute.fromJson`. The list is saved to Hive with `putCache('routes', ...)`.
   - **Offline:** Dio throws, `ApiClient.mapDioError` turns it into `NetworkException`, the repository catches it and
     returns the cached list as `DataResult(fromCache: true, cachedAt: ...)`.
4. The screen shows `CachedDataBanner` when `vm.fromCache` is true; if there is no cache at all, `ErrorView` with *Try again*.

## 3. Flow: booking a seat online

1. `BookingFormScreen` → `BookingFormViewModel`. Choosing a route/date/departure filters `availableSchedules`
   (only days the bus runs, only departures that haven't left; Colombo time from `core/colombo_time.dart`).
2. Choosing a departure calls `getAvailability` → `GET /schedules/:id/availability?date=` → taken seats are greyed out in `DeckSeatPicker`.
3. **Validation, two levels:** the form's validators (`validateName`, `validatePhone`) plus `validateSelections()`
   (one seat per passenger, etc.). The server validates again (`backend/src/validators/`) and returns 422 with per-field `details`,
   which the app shows under the matching field (`fieldErrors`).
4. `BookingRepository.create()` → `POST /bookings`. The backend (`bookingsController.checkBooking`) checks the date isn't past,
   the bus runs that weekday, seats are on the chosen deck, and **no clash** with other bookings (409 if taken).
   It computes the fare and issues `ticketCode`.
5. The saved booking goes into the Hive cache; the app opens `TicketDetailScreen`. The QR is drawn on the phone from
   `Booking.qrPayload`, so it never needs the internet again.

## 4. Flow: booking offline, then syncing

1. `BookingRepository.create()` sees `isOnline() == false` (or gets `NetworkException`).
2. It saves the booking locally with id `local-<uuid>`, `syncState: pending`, no ticket code, and calls
   `SyncQueue.enqueueCreate(...)`, which stores the operation in the Hive box `syncQueue` with `clientRef = local id`.
3. The ticket shows "Pending sync"; `SyncStatusBadge` shows "Offline · 1 queued".
4. Connectivity returns → `ConnectivityService.onStatusChange` → `SyncService.sync()` replays the queue oldest first
   by calling `BookingRepository.push(op)`. On success the local booking is replaced by the server one (real id + QR).
5. **Duplicates:** if the phone sent the POST but lost the response, the retry carries the same `clientRef`;
   the backend finds the existing booking and returns it (200) instead of creating a second one.
6. **Conflict:** if someone else took the seat meanwhile, the server answers 409. `ApiException.isPermanent` is true,
   so the operation is dropped, the booking is marked `failed` with the message, and the user gets a snackbar.
   Network errors, 5xx and 401 keep the operation for the next retry (every 30 s and on reconnect).
7. **Collapsing:** editing a booking that is still queued just updates the queued create; deleting it removes the
   queued work so the server never sees it (`SyncQueue.enqueueUpdate` / `enqueueDelete`).

### Sync queue record (Hive box `syncQueue`)

| Field | Meaning |
| --- | --- |
| `id` | uuid of the operation |
| `entity` | `booking` or `review` |
| `action` | `create`, `update` or `delete` |
| `entityId` | local id for creates, server id otherwise |
| `payload` | JSON body to send (creates include `clientRef`) |
| `createdAt` | used to replay in order |
| `attempts` | incremented on retryable server errors |

Other Hive boxes: `cache` (API responses, keys like `routes`, `user:bookings`, `user:reviews:<stopId>`),
`savedStops` (bookmarked stops, kept even if the cache is cleared), `settings` (server address).

## 5. Error handling summary

| Where | What happens |
| --- | --- |
| `ApiClient.mapDioError` | Timeouts/no connection → `NetworkException`; HTTP errors → `ApiException(statusCode, code, fieldErrors)`; 5xx text hidden |
| Repositories | Catch `NetworkException` → cache or queue |
| `BaseViewModel.guard` | Any `AppException` → `state = error`, message for the UI |
| Views | `ErrorView` + retry, `CachedDataBanner`, snackbars, field errors |
| `AuthService` | Firebase error codes → friendly text (`messageFor`) |
| Backend `errorHandler.js` | Every error → `{ error: { code, message, details } }`, 500s logged, bad JSON → 400 |
| `main.dart` | Missing Firebase config → setup screen instead of a crash |

## 6. Backend request lifecycle

`app.js` (helmet, cors, JSON body) → `routes/index.js` → `requireAuth` (verifies the Firebase ID token with
firebase-admin) → `requireAdmin` for routes/stops/schedules writes → controller → `validate(schema, body)` →
repository (`FirestoreRepository`, or `MemoryRepository` in tests) → JSON. Thrown `ApiError`s become JSON in `errorHandler`.

Users only see their own bookings (`userId` filter); other people's bookings return 404, not 403, so ids can't be probed.
Private notes are visible only to their author.

## 7. Custom widgets

| Widget | Used on | Notes |
| --- | --- | --- |
| `BusRouteTimeline` | Route detail | `CustomPainter` draws the line and stop markers in the route colour; tappable stops |
| `DeckSeatPicker` | Booking form | 2 + aisle + 2 layout per deck, available/selected/taken states, accessibility labels |
| `TicketQRCard` | Home, Tickets, Ticket detail | Compact and full modes; QR from `qr_flutter`; pending/failed placeholders |
| `SyncStatusBadge` | Home, Tickets, Profile | Watches `SyncService`; tap to sync now |

## 8. Tests

- Backend: `backend/tests/api.test.js` (13): CRUD, auth/admin rules, validation, seat clash, running days, duplicate `clientRef`, private notes, bad JSON.
- App: `mobile/test/unit/` (models, validators, API error mapping, sync queue and SyncService) and `mobile/test/widget/` (custom widgets).

## 9. Questions to be ready for

- Why MVVM, and what would break if a View called `ApiService` directly?
- What happens if two people book the same seat, one of them offline?
- Why does the QR work offline? What is inside it?
- Why is 401 retried but 409 dropped?
- How does the backend know who the user is? What stops someone reading another user's bookings?
- Why Hive instead of SQLite or shared_preferences?
- What would you add next (e.g. Firestore transactions for seat booking, push notifications, payments)?
