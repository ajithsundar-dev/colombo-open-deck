// Layer:   ViewModel (base)
// Purpose: Shared loading, error and cache-banner state for all ViewModels.

import 'package:flutter/foundation.dart';

import '../core/exceptions.dart';

enum ViewState { idle, loading, ready, error }

/// Shared loading/error handling for every ViewModel.
abstract class BaseViewModel extends ChangeNotifier {
  ViewState _state = ViewState.idle;
  String? _error;
  bool _fromCache = false;
  DateTime? _cachedAt;
  bool _disposed = false;

  ViewState get state => _state;
  String? get error => _error;
  bool get isLoading => _state == ViewState.loading;
  bool get hasError => _state == ViewState.error;

  /// True when the data on screen came from the offline cache.
  bool get fromCache => _fromCache;
  DateTime? get cachedAt => _cachedAt;

  @protected
  void setCacheInfo(bool fromCache, DateTime? cachedAt) {
    _fromCache = fromCache;
    _cachedAt = cachedAt;
  }

  @protected
  void setState(ViewState state, {String? error}) {
    _state = state;
    _error = error;
    notifyListeners();
  }

  /// Runs [task], showing a loader unless [silent], and converts exceptions to a message.
  @protected
  Future<bool> guard(Future<void> Function() task, {bool silent = false}) async {
    if (!silent) setState(ViewState.loading);
    try {
      await task();
      setState(ViewState.ready);
      return true;
    } on AppException catch (e) {
      setState(ViewState.error, error: e.message);
      return false;
    } catch (e, st) {
      debugPrint('Unexpected error: $e\n$st');
      setState(ViewState.error, error: const UnknownException().message);
      return false;
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
