// Layer:   View
// Purpose: Bottom navigation with the five main tabs; creates the tab ViewModels.

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/sync_service.dart';
import '../../viewmodels/home_viewmodel.dart';
import '../../viewmodels/routes_viewmodel.dart';
import '../../viewmodels/stops_viewmodel.dart';
import '../../viewmodels/tickets_viewmodel.dart';
import '../../widgets/state_views.dart';
import '../profile/profile_screen.dart';
import '../routes/routes_screen.dart';
import '../stops/stops_screen.dart';
import '../tickets/tickets_screen.dart';
import 'home_screen.dart';

/// Bottom navigation with five tabs. Tab viewmodels live here so they keep state between tabs.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => HomeShellState();

  /// Lets child screens switch tab, e.g. "See all tickets" on the dashboard.
  static HomeShellState? of(BuildContext context) => context.findAncestorStateOfType<HomeShellState>();
}

class HomeShellState extends State<HomeShell> {
  int _index = 0;
  StreamSubscription<void>? _syncSub;

  void goTo(int index) => setState(() => _index = index);

  @override
  void initState() {
    super.initState();
    // Tell the user if the server refused something that was queued offline.
    final sync = context.read<SyncService>();
    _syncSub = sync.onSynced.listen((_) {
      final rejections = sync.takeRejections();
      if (rejections.isNotEmpty && mounted) showSnack(context, rejections.join('\n'), error: true);
    });
  }

  @override
  void dispose() {
    _syncSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (c) => HomeViewModel(c.read(), c.read(), c.read())..load()),
        ChangeNotifierProvider(create: (c) => RoutesViewModel(c.read(), c.read())..load()),
        ChangeNotifierProvider(create: (c) => StopsViewModel(c.read())..load()),
        ChangeNotifierProvider(create: (c) => TicketsViewModel(c.read(), c.read())..load()),
      ],
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: const [HomeScreen(), RoutesScreen(), StopsScreen(), TicketsScreen(), ProfileScreen()],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: goTo,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(
              icon: Icon(Icons.alt_route_outlined),
              selectedIcon: Icon(Icons.alt_route),
              label: 'Routes',
            ),
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: Icon(Icons.confirmation_number_outlined),
              selectedIcon: Icon(Icons.confirmation_number),
              label: 'Tickets',
            ),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}
