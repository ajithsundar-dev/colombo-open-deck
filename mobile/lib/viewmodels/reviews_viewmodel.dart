// Layer:   ViewModel
// Purpose: Reviews/notes list and create, edit, delete for a stop or for "my notes".

import 'dart:async';

import '../core/exceptions.dart';
import '../models/app_user.dart';
import '../models/review.dart';
import '../repositories/review_repository.dart';
import '../services/sync_service.dart';
import 'base_viewmodel.dart';

/// Reviews/notes for one stop, or the signed-in user's own notes when [stopId] is null.
class ReviewsViewModel extends BaseViewModel {
  ReviewsViewModel(this._repo, SyncService sync, {this.stopId}) {
    _syncSub = sync.onSynced.listen((_) => load(silent: true));
    _changeSub = _repo.changes.listen((_) => load(silent: true));
  }

  final ReviewRepository _repo;
  final String? stopId;
  late final StreamSubscription<void> _syncSub;
  late final StreamSubscription<void> _changeSub;

  List<Review> _reviews = [];
  double? _average;
  String? _actionError;

  List<Review> get reviews => _reviews;
  double? get averageRating => _average;
  String? get actionError => _actionError;

  /// Loads the screen data: from the API when online, from the Hive cache when offline.
  Future<void> load({bool silent = false}) => guard(() async {
        if (stopId != null) {
          final result = await _repo.getForStop(stopId!);
          final (reviews, average) = result.data;
          _reviews = reviews;
          _average = average;
          setCacheInfo(result.fromCache, result.cachedAt);
        } else {
          final result = await _repo.getMine();
          _reviews = result.data;
          setCacheInfo(result.fromCache, result.cachedAt);
        }
      }, silent: silent);

  /// Returns null on success (with [queued] telling if it waits for sync), or an error message.
  Future<({bool ok, bool queued, String? error, Map<String, String> fieldErrors})> save(
    Review review,
    AppUser user, {
    required bool isNew,
  }) async {
    try {
      final result = isNew ? await _repo.create(review, user) : await _repo.update(review);
      await load(silent: true);
      return (ok: true, queued: result.queued, error: null, fieldErrors: const <String, String>{});
    } on ApiException catch (e) {
      return (ok: false, queued: false, error: e.message, fieldErrors: e.fieldErrors);
    } on AppException catch (e) {
      return (ok: false, queued: false, error: e.message, fieldErrors: const <String, String>{});
    }
  }

  Future<bool> delete(Review review) async {
    _actionError = null;
    try {
      await _repo.delete(review);
      _reviews = _reviews.where((r) => r.id != review.id).toList();
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _actionError = e.message;
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _syncSub.cancel();
    _changeSub.cancel();
    super.dispose();
  }
}
