// Layer:   App shell
// Purpose: MaterialApp, Provider registrations and the AuthGate that picks login or home.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/app_config.dart';
import 'core/app_theme.dart';
import 'repositories/auth_repository.dart';
import 'repositories/booking_repository.dart';
import 'repositories/review_repository.dart';
import 'repositories/route_repository.dart';
import 'repositories/stop_repository.dart';
import 'services/api/api_client.dart';
import 'services/hive/hive_service.dart';
import 'services/sync_service.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/profile_viewmodel.dart';
import 'views/auth/login_screen.dart';
import 'views/home/home_shell.dart';

/// Everything the views need, built once in main().
class AppDependencies {
  const AppDependencies({
    required this.hive,
    required this.apiClient,
    required this.auth,
    required this.routes,
    required this.stops,
    required this.bookings,
    required this.reviews,
  });

  final HiveService hive;
  final ApiClient apiClient;
  final AuthRepository auth;
  final RouteRepository routes;
  final StopRepository stops;
  final BookingRepository bookings;
  final ReviewRepository reviews;
}

class ColomboOpenDeckApp extends StatelessWidget {
  const ColomboOpenDeckApp({super.key, required this.deps, required this.sync});

  final AppDependencies deps;
  final SyncService sync;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: deps.routes),
        Provider.value(value: deps.stops),
        Provider.value(value: deps.bookings),
        Provider.value(value: deps.reviews),
        ChangeNotifierProvider.value(value: sync),
        ChangeNotifierProvider(create: (_) => AuthViewModel(deps.auth)),
        ChangeNotifierProvider(create: (_) => ProfileViewModel(deps.apiClient, deps.hive)),
      ],
      child: MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: const AuthGate(),
      ),
    );
  }
}

/// Shows the login screen or the main app depending on Firebase auth state.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    if (!auth.initialised) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    // Keyed by uid so a different user gets fresh screens and viewmodels.
    return auth.isSignedIn ? HomeShell(key: ValueKey(auth.user!.uid)) : const LoginScreen();
  }
}
