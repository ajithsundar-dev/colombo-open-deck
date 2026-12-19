# Colombo Open Deck: Flutter app

MVVM with Provider. See the setup steps in the [main README](../README.md).

```
lib/
  core/          config, theme, Colombo time helpers, typed exceptions, DataResult
  models/        plain Dart models with JSON mapping
  services/
    api/         ApiClient (Dio, auth header, error mapping) and ApiService (one method per endpoint)
    hive/        HiveService (local storage) and SyncQueue (offline write queue)
    auth_service.dart, connectivity_service.dart, sync_service.dart
  repositories/  single source of truth per data type: network first, Hive cache fallback, queue offline writes
  viewmodels/    ChangeNotifiers holding screen state and form rules
  views/         screens (auth, home, routes, stops, booking, tickets, reviews, profile)
  widgets/       BusRouteTimeline, DeckSeatPicker, TicketQRCard, SyncStatusBadge, shared state views
```

Data flow: View → ViewModel → Repository → (ApiService | HiveService). Views never call services directly.

Tests: `flutter test` (unit tests for models, validation, API error mapping and sync; widget tests for custom widgets).
