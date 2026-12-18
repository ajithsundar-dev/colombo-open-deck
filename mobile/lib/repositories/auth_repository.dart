// Layer:   Repository
// Purpose: Sign in, register and sign out (clears the user's offline data).

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/hive/hive_service.dart';

/// Authentication plus clean-up of the signed-in user's cached data on sign out.
class AuthRepository {
  AuthRepository(this._auth, this._hive);

  final AuthService _auth;
  final HiveService _hive;

  Stream<AppUser?> get userChanges => _auth.userChanges;
  AppUser? get currentUser => _auth.currentUser;

  Future<void> signIn(String email, String password) => _auth.signIn(email, password);
  Future<void> register(String name, String email, String password) => _auth.register(name, email, password);
  Future<void> sendPasswordReset(String email) => _auth.sendPasswordReset(email);

  Future<void> signOut() async {
    await _hive.clearUserData();
    await _auth.signOut();
  }
}
