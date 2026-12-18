// Layer:   Service
// Purpose: Firebase Authentication wrapper with friendly error messages.

import 'package:firebase_auth/firebase_auth.dart';

import '../core/exceptions.dart';
import '../models/app_user.dart';

/// Wraps Firebase Authentication (email and password) and turns its errors into friendly messages.
class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  Stream<AppUser?> get userChanges => _auth.userChanges().map(_toAppUser);
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  Future<String?> idToken() async => _auth.currentUser?.getIdToken();

  Future<void> signIn(String email, String password) =>
      _guard(() => _auth.signInWithEmailAndPassword(email: email.trim(), password: password));

  Future<void> register(String name, String email, String password) => _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
        await cred.user?.updateDisplayName(name.trim());
        await cred.user?.reload();
        // Force a fresh token so the backend sees the display name.
        await cred.user?.getIdToken(true);
      });

  Future<void> sendPasswordReset(String email) => _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  Future<void> signOut() => _auth.signOut();

  AppUser? _toAppUser(User? user) {
    if (user == null) return null;
    final email = user.email ?? '';
    return AppUser(
      uid: user.uid,
      email: email,
      displayName: (user.displayName?.isNotEmpty ?? false) ? user.displayName! : email.split('@').first,
    );
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthException(messageFor(e.code));
    }
  }

  static String messageFor(String code) => switch (code) {
        'invalid-email' => 'That email address does not look right.',
        'user-disabled' => 'This account has been disabled.',
        'user-not-found' || 'wrong-password' || 'invalid-credential' => 'Email or password is incorrect.',
        'email-already-in-use' => 'An account already exists for that email.',
        'weak-password' => 'Choose a stronger password (at least 6 characters).',
        'too-many-requests' => 'Too many attempts. Please wait a moment and try again.',
        'network-request-failed' => 'No internet connection. Please try again when you are online.',
        _ => 'Sign in failed ($code).',
      };
}
