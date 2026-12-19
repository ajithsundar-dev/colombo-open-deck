// Layer:   ViewModel
// Purpose: Profile settings such as the server address.

import 'package:flutter/foundation.dart';

import '../services/api/api_client.dart';
import '../services/hive/hive_service.dart';

/// Settings shown on the profile screen: the API server address.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel(this._client, this._hive);

  final ApiClient _client;
  final HiveService _hive;
  static const apiUrlKey = 'apiBaseUrl';

  String get apiBaseUrl => _client.baseUrl;

  static String? validateUrl(String? v) {
    final value = (v ?? '').trim();
    final uri = Uri.tryParse(value);
    if (value.isEmpty ||
        uri == null ||
        !uri.hasScheme ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      return 'Enter a full URL, e.g. https://colombo-open-deck.vercel.app/api/v1';
    }
    return null;
  }

  Future<void> setApiBaseUrl(String url) async {
    final clean = url.trim().replaceAll(RegExp(r'/+$'), '');
    _client.baseUrl = clean;
    await _hive.setSetting(apiUrlKey, clean);
    notifyListeners();
  }
}
