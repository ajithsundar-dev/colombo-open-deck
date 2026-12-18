// Layer:   View
// Purpose: Shown instead of crashing when Firebase is not configured.

import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

/// Shown when Firebase has not been configured yet, instead of a crash.
class SetupErrorApp extends StatelessWidget {
  const SetupErrorApp({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.build_circle_outlined, size: 56, color: AppTheme.busRed),
                  const SizedBox(height: 16),
                  Text('Firebase setup needed', style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 12),
                  const Text('Run "flutterfire configure" in the mobile folder, then restart the app. '
                      'Step-by-step instructions are in docs/SETUP.md.'),
                  const SizedBox(height: 16),
                  Text(message, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      );
}
