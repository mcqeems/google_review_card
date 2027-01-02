import 'package:flutter/foundation.dart';

import '../errors/app_error.dart';

/// Lightweight command controller that tracks async execution state and maps
/// thrown errors into [AppException] without duplicating try/catch state in UI.
class AsyncCommand extends ChangeNotifier {
  bool _isRunning = false;
  AppException? _error;
  bool _disposed = false;

  bool get isRunning => _isRunning;
  AppException? get error => _error;

  void setError(AppException? error) {
    if (_error == error) return;
    _error = error;
    _safeNotify();
  }

  void clearError() => setError(null);

  Future<T?> run<T>(
    Future<T> Function() action, {
    required AppException fallbackError,
  }) async {
    if (_isRunning) return null;

    _isRunning = true;
    _error = null;
    _safeNotify();

    try {
      final result = await action();
      _isRunning = false;
      _safeNotify();
      return result;
    } on AppException catch (e) {
      _isRunning = false;
      _error = e;
      _safeNotify();
      return null;
    } catch (_) {
      _isRunning = false;
      _error = fallbackError;
      _safeNotify();
      return null;
    }
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
