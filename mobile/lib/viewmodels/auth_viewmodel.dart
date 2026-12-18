// Layer:   ViewModel
// Purpose: Login/register state and form validators.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/exceptions.dart';
import '../models/app_user.dart';
import '../repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repo) {
    _user = _repo.currentUser;
    _sub = _repo.userChanges.listen((user) {
      _user = user;
      _initialised = true;
      notifyListeners();
    });
  }

  final AuthRepository _repo;
  late final StreamSubscription<AppUser?> _sub;

  AppUser? _user;
  bool _initialised = false;
  bool _busy = false;
  String? _error;

  AppUser? get user => _user;
  bool get isSignedIn => _user != null;
  bool get initialised => _initialised || _user != null;
  bool get busy => _busy;
  String? get error => _error;

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AppException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> signIn(String email, String password) => _run(() => _repo.signIn(email, password));

  Future<bool> register(String name, String email, String password) =>
      _run(() => _repo.register(name, email, password));

  Future<bool> sendPasswordReset(String email) => _run(() => _repo.sendPasswordReset(email));

  Future<void> signOut() => _repo.signOut();

  // Form validators, kept here so the rules are testable and shared by both forms.
  static String? validateEmail(String? v) {
    if (v == null || v.trim().isEmpty) return 'Enter your email';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) return 'Enter a valid email';
    return null;
  }

  static String? validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Enter your password';
    if (v.length < 6) return 'At least 6 characters';
    return null;
  }

  static String? validateName(String? v) {
    if (v == null || v.trim().length < 2) return 'Enter your name';
    return null;
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
