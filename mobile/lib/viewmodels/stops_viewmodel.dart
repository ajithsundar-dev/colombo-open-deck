// Layer:   ViewModel
// Purpose: Stops list with search, category filter and saved-for-offline toggle.

import '../models/stop.dart';
import '../repositories/stop_repository.dart';
import 'base_viewmodel.dart';

class StopsViewModel extends BaseViewModel {
  StopsViewModel(this._repo);

  final StopRepository _repo;
  List<Stop> _all = [];
  String _query = '';
  String? _category;
  bool _savedOnly = false;

  String? get category => _category;
  bool get savedOnly => _savedOnly;

  List<String> get categories => (_all.map((s) => s.category).toSet().toList()..sort());

  List<Stop> get stops {
    final q = _query.trim().toLowerCase();
    final source = _savedOnly ? _repo.savedStops : _all;
    return source
        .where((s) => _category == null || s.category == _category)
        .where((s) => q.isEmpty || s.name.toLowerCase().contains(q) || s.story.toLowerCase().contains(q))
        .toList();
  }

  bool isSaved(Stop s) => _repo.isSaved(s.id);

  Future<bool> toggleSaved(Stop stop) async {
    final saved = await _repo.toggleSaved(stop);
    notifyListeners();
    return saved;
  }

  void search(String value) {
    _query = value;
    notifyListeners();
  }

  void selectCategory(String? value) {
    _category = value == _category ? null : value;
    notifyListeners();
  }

  void toggleSavedOnly() {
    _savedOnly = !_savedOnly;
    notifyListeners();
  }

  Stop? byId(String id) => _all.where((s) => s.id == id).firstOrNull ??
      _repo.savedStops.where((s) => s.id == id).firstOrNull;

  /// Loads the screen data: from the API when online, from the Hive cache when offline.
  Future<void> load({bool silent = false}) => guard(() async {
        final result = await _repo.getStops();
        _all = result.data..sort((a, b) => a.name.compareTo(b.name));
        setCacheInfo(result.fromCache, result.cachedAt);
      }, silent: silent);
}
