enum DataOrigin { remote, cache, none }

enum TelaStatus { loading, success, empty, error }

class GaragemUiState<T> {
  final TelaStatus status;
  final T? data;
  final String? errorMessage;
  final DataOrigin origin;
  final DateTime? lastSyncedAt;
  final bool isOfflineFallback;

  const GaragemUiState({
    required this.status,
    this.data,
    this.errorMessage,
    this.origin = DataOrigin.none,
    this.lastSyncedAt,
    this.isOfflineFallback = false,
  });

  factory GaragemUiState.loading(
      {T? previousData, DataOrigin origin = DataOrigin.none}) {
    return GaragemUiState(
      status: TelaStatus.loading,
      data: previousData,
      origin: origin,
    );
  }

  factory GaragemUiState.success(
    T data, {
    DataOrigin origin = DataOrigin.remote,
    DateTime? lastSyncedAt,
    bool isOfflineFallback = false,
  }) {
    return GaragemUiState(
      status: TelaStatus.success,
      data: data,
      origin: origin,
      lastSyncedAt: lastSyncedAt,
      isOfflineFallback: isOfflineFallback,
    );
  }

  factory GaragemUiState.empty(
      {DataOrigin origin = DataOrigin.remote, DateTime? lastSyncedAt}) {
    return GaragemUiState(
      status: TelaStatus.empty,
      origin: origin,
      lastSyncedAt: lastSyncedAt,
    );
  }

  factory GaragemUiState.error(
    String message, {
    T? fallbackData,
    DataOrigin origin = DataOrigin.none,
    DateTime? lastSyncedAt,
    bool isOfflineFallback = false,
  }) {
    return GaragemUiState(
      status: TelaStatus.error,
      data: fallbackData,
      errorMessage: message,
      origin: origin,
      lastSyncedAt: lastSyncedAt,
      isOfflineFallback: isOfflineFallback,
    );
  }
}
