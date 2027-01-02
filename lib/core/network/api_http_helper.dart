import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../errors/app_error.dart';

final class ApiHttpHelper {
  const ApiHttpHelper._();

  static const Duration defaultTimeout = Duration(seconds: 20);

  static Future<http.Response> send({
    required Future<http.Response> Function() request,
    required AppException Function() onTimeout,
    required AppException Function(Object error) onTransportError,
    Duration timeout = defaultTimeout,
  }) async {
    try {
      return await request().timeout(timeout);
    } on TimeoutException {
      throw onTimeout();
    } catch (error) {
      throw onTransportError(error);
    }
  }

  static Map<String, dynamic>? tryDecodeMap(String raw) {
    try {
      final Object? decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic> decodeJsonMap(
    String raw, {
    required AppException onInvalid,
  }) {
    final map = tryDecodeMap(raw);
    if (map == null) {
      throw onInvalid;
    }
    return map;
  }
}
