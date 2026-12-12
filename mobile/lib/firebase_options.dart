// PLACEHOLDER: replace this file by running `flutterfire configure` in the mobile/ folder.
// See docs/SETUP.md, step 2. Until then the app shows a setup screen instead of crashing.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    throw UnsupportedError(
      'Firebase is not configured yet for $defaultTargetPlatform. '
      'Run "flutterfire configure" in the mobile folder (docs/SETUP.md).',
    );
  }

  // Keeps the TargetPlatform import used, matching the generated file's shape.
  static const supported = [TargetPlatform.android, TargetPlatform.iOS];
}
