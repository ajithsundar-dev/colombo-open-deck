// Layer:   Entry point
// Purpose: Starts Firebase, builds services and repositories (dependency wiring) and runs the app.

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/app_config.dart';
import 'firebase_options.dart';
import 'models/sync_operation.dart';
import 'repositories/auth_repository.dart';
import 'repositories/booking_repository.dart';
import 'repositories/review_repository.dart';
import 'repositories/route_repository.dart';
import 'repositories/stop_repository.dart';
import 'services/api/api_client.dart';
import 'services/api/api_service.dart';
import 'services/auth_service.dart';
import 'services/connectivity_service.dart';
import 'services/hive/hive_service.dart';
import 'services/hive/sync_queue.dart';
import 'services/sync_service.dart';
import 'viewmodels/profile_viewmodel.dart';
import 'views/setup_error_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    runApp(SetupErrorApp(message: e.toString()));
    return;
  }

  // Services (data sources)
  final hive = HiveService();
  await hive.init();
  final connectivity = ConnectivityService();
  await connectivity.init();
  final authService = AuthService();
  final client = ApiClient(
    baseUrl: hive.getSetting(ProfileViewModel.apiUrlKey) ?? AppConfig.defaultApiBaseUrl,
    tokenProvider: authService.idToken,
  );
  final api = ApiService(client);
  final queue = SyncQueue(hive);

  // Repositories (single source of truth for each kind of data)
  bool isOnline() => connectivity.isOnline;
  final deps = AppDependencies(
    hive: hive,
    apiClient: client,
    auth: AuthRepository(authService, hive),
    routes: RouteRepository(api, hive),
    stops: StopRepository(api, hive),
    bookings: BookingRepository(api, hive, queue, isOnline: isOnline),
    reviews: ReviewRepository(api, hive, queue, isOnline: isOnline),
  );

  final sync = SyncService(
    queue: queue,
    connectivity: connectivity,
    handlers: {SyncEntity.booking: deps.bookings, SyncEntity.review: deps.reviews},
  )..start();

  runApp(ColomboOpenDeckApp(deps: deps, sync: sync));
}
