enum AppErrorType {
  invalidMapsUrl,
  shortUrlUnresolvable,
  timeout,
  rateLimited,
  kuttUnauthorized,
  customUrlTaken,
  linkNotFound,
  networkUnavailable,
  exportFailed,
  authInvalidCredentials,
  authEmailTaken,
  authUnauthorized,
  backendUnavailable,
  unknown,
}

class AppException implements Exception {
  const AppException({
    required this.type,
    required this.title,
    required this.message,
    this.recoveryHint,
    this.statusCode,
    this.retryAfterSeconds,
  });

  final AppErrorType type;
  final String title;
  final String message;
  final String? recoveryHint;
  final int? statusCode;
  final int? retryAfterSeconds;

  bool get canRetry =>
      type == AppErrorType.timeout ||
      type == AppErrorType.shortUrlUnresolvable ||
      type == AppErrorType.networkUnavailable ||
      type == AppErrorType.backendUnavailable ||
      type == AppErrorType.unknown;

  String get fullMessage =>
      recoveryHint == null || recoveryHint!.isEmpty
          ? message
          : '$message $recoveryHint';

  @override
  String toString() => 'AppException($type, $statusCode): $title — $message';
}
