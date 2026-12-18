// Layer:   Core
// Purpose: Wraps data with "came from cache" information for offline banners.

/// Data plus where it came from, so screens can say "Showing saved data" when offline.
class DataResult<T> {
  const DataResult(this.data, {this.fromCache = false, this.cachedAt});

  final T data;
  final bool fromCache;
  final DateTime? cachedAt;
}
