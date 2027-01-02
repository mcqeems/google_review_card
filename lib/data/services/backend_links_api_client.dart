import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/errors/app_error.dart';
import '../../core/network/api_http_helper.dart';
import '../models/backend_link_record.dart';

class BackendLinksApiClient {
  BackendLinksApiClient({http.Client? client})
    : _client = client ?? http.Client(),
      _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;

  Map<String, String> _headers(String token) => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
  };

  Future<List<BackendLinkRecord>> listLinks(String token) async {
    final response = await _send(
      () => _client.get(
        AppConfig.backendEndpoint('/api/links'),
        headers: _headers(token),
      ),
    );

    if (response.statusCode == 200) {
      final map = ApiHttpHelper.tryDecodeMap(response.body);
      final rawList = map?['data'];
      if (rawList is List<dynamic>) {
        return rawList
            .whereType<Map<String, dynamic>>()
            .map(BackendLinkRecord.fromJson)
            .where((row) => row.kuttLinkId.isNotEmpty)
            .toList();
      }
      return const [];
    }

    throw _mapError(response);
  }

  Future<BackendLinkRecord> createLink({
    required String token,
    required String kuttLinkId,
    required String businessName,
    String businessAddress = '',
    String placeId = '',
  }) async {
    final response = await _send(
      () => _client.post(
        AppConfig.backendEndpoint('/api/links'),
        headers: _headers(token),
        body: jsonEncode({
          'kuttLinkId': kuttLinkId.trim(),
          'businessName': businessName.trim(),
          'businessAddress': businessAddress.trim(),
          'placeId': placeId.trim(),
        }),
      ),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final map = ApiHttpHelper.tryDecodeMap(response.body);
      final data = map?['data'];
      if (data is Map<String, dynamic>) {
        return BackendLinkRecord.fromJson(data);
      }
      throw const AppException(
        type: AppErrorType.unknown,
        title: 'Respons backend tidak lengkap',
        message: 'Server gagal mengembalikan data link yang tersimpan.',
      );
    }

    throw _mapError(response);
  }

  Future<BackendLinkRecord?> updateLink({
    required String token,
    required String kuttLinkId,
    String? businessName,
    String? businessAddress,
    String? placeId,
  }) async {
    final payload = <String, dynamic>{
      if (businessName != null) 'businessName': businessName.trim(),
      if (businessAddress != null) 'businessAddress': businessAddress.trim(),
      if (placeId != null) 'placeId': placeId.trim(),
    };

    final response = await _send(
      () => _client.patch(
        AppConfig.backendEndpoint('/api/links/$kuttLinkId'),
        headers: _headers(token),
        body: jsonEncode(payload),
      ),
    );

    if (response.statusCode == 200) {
      final map = ApiHttpHelper.tryDecodeMap(response.body);
      final data = map?['data'];
      if (data is Map<String, dynamic>) {
        return BackendLinkRecord.fromJson(data);
      }
      return null;
    }

    if (response.statusCode == 404) {
      return null;
    }

    throw _mapError(response);
  }

  Future<void> deleteLink({
    required String token,
    required String kuttLinkId,
  }) async {
    final response = await _send(
      () => _client.delete(
        AppConfig.backendEndpoint('/api/links/$kuttLinkId'),
        headers: _headers(token),
      ),
    );

    if (response.statusCode == 200 ||
        response.statusCode == 204 ||
        response.statusCode == 404) {
      return;
    }

    throw _mapError(response);
  }

  Future<http.Response> _send(Future<http.Response> Function() request) {
    return ApiHttpHelper.send(
      request: request,
      onTimeout: () => const AppException(
        type: AppErrorType.timeout,
        title: 'Server backend timeout',
        message: 'Server database terlalu lama merespons.',
        recoveryHint: 'Periksa koneksi internet dan coba lagi.',
        statusCode: 504,
      ),
      onTransportError: (_) {
        if (AppConfig.isBackendUsingPlaceholder) {
          return const AppException(
            type: AppErrorType.backendUnavailable,
            title: 'Konfigurasi server backend belum diisi',
            message: 'BACKEND_BASE_URL masih menggunakan nilai sementara.',
            recoveryHint:
                'Isi BACKEND_BASE_URL di file .env dengan URL server Elysia Anda.',
          );
        }
        return const AppException(
          type: AppErrorType.backendUnavailable,
          title: 'Tidak dapat terhubung ke server backend',
          message: 'Gagal menghubungi API database ReviewCard.',
          recoveryHint: 'Pastikan server ElysiaJS sedang aktif.',
        );
      },
    );
  }

  AppException _mapError(http.Response response) {
    if (response.statusCode == 401 || response.statusCode == 403) {
      return AppException(
        type: AppErrorType.authUnauthorized,
        title: 'Sesi berakhir (${response.statusCode})',
        message: 'Sesi login Anda tidak lagi valid.',
        recoveryHint: 'Silakan masuk kembali ke akun Anda.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode == 404) {
      return const AppException(
        type: AppErrorType.linkNotFound,
        title: 'Link tidak ditemukan di database',
        message: 'Data kartu tidak ditemukan pada akun Anda.',
        statusCode: 404,
      );
    }

    return AppException(
      type: AppErrorType.unknown,
      title: 'Permintaan ke backend gagal (${response.statusCode})',
      message: 'Terjadi kesalahan saat menyinkronkan data kartu.',
      recoveryHint: 'Silakan coba lagi beberapa saat lagi.',
      statusCode: response.statusCode,
    );
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
