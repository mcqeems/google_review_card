import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/errors/app_error.dart';
import '../../core/network/api_http_helper.dart';
import '../models/card_stats.dart';

@immutable
class KuttLinkResponse {
  const KuttLinkResponse({
    required this.id,
    required this.address,
    required this.target,
    required this.link,
    required this.visitCount,
    required this.createdAt,
    required this.updatedAt,
    this.description,
  });

  final String id;
  final String address;
  final String target;
  final String link;
  final int visitCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? description;

  factory KuttLinkResponse.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return KuttLinkResponse(
      id: (json['id'] as String?)?.trim() ?? '',
      address: (json['address'] as String?)?.trim() ?? '',
      target: (json['target'] as String?)?.trim() ?? '',
      link: (json['link'] as String?)?.trim() ?? '',
      visitCount: (json['visit_count'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal() ??
          now,
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '')?.toLocal() ??
          now,
      description: json['description'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is KuttLinkResponse &&
          id == other.id &&
          address == other.address &&
          target == other.target &&
          link == other.link &&
          visitCount == other.visitCount &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt &&
          description == other.description;

  @override
  int get hashCode => Object.hash(
    id,
    address,
    target,
    link,
    visitCount,
    createdAt,
    updatedAt,
    description,
  );
}

class KuttApiClient {
  KuttApiClient({http.Client? client})
    : _client = client ?? http.Client(),
      _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;

  static const AppException _invalidJsonError = AppException(
    type: AppErrorType.unknown,
    title: 'Format respons Kutt tidak valid',
    message: 'Server Kutt tidak mengembalikan data JSON yang sesuai.',
  );

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'X-API-Key': AppConfig.kuttApiKey,
  };

  Future<KuttLinkResponse> createLink({
    required String target,
    String? customUrl,
    String? description,
  }) async {
    final payload = <String, dynamic>{
      'target': target,
      if (customUrl != null && customUrl.trim().isNotEmpty)
        'customurl': customUrl.trim(),
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim(),
    };

    final response = await _send(
      () => _client.post(
        AppConfig.kuttEndpoint('/api/v2/links'),
        headers: _headers,
        body: jsonEncode(payload),
      ),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final map = ApiHttpHelper.decodeJsonMap(
        response.body,
        onInvalid: _invalidJsonError,
      );
      final parsed = KuttLinkResponse.fromJson(map);
      if (parsed.id.isEmpty || parsed.link.isEmpty) {
        throw const AppException(
          type: AppErrorType.unknown,
          title: 'Respons Kutt tidak lengkap',
          message: 'Server Kutt tidak mengembalikan short link yang valid.',
        );
      }
      return parsed;
    }

    throw _mapKuttError(response);
  }

  Future<KuttLinkResponse> updateLinkTarget({
    required String id,
    required String target,
    required String address,
    String? description,
  }) async {
    final payload = <String, dynamic>{
      'target': target,
      'address': address,
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim(),
    };

    final response = await _send(
      () => _client.patch(
        AppConfig.kuttEndpoint('/api/v2/links/$id'),
        headers: _headers,
        body: jsonEncode(payload),
      ),
    );

    if (response.statusCode == 200) {
      return KuttLinkResponse.fromJson(
        ApiHttpHelper.decodeJsonMap(
          response.body,
          onInvalid: _invalidJsonError,
        ),
      );
    }

    throw _mapKuttError(response);
  }

  Future<void> deleteLink(String id) async {
    final response = await _send(
      () => _client.delete(
        AppConfig.kuttEndpoint('/api/v2/links/$id'),
        headers: _headers,
      ),
    );

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }

    throw _mapKuttError(response);
  }

  /// Fetches a single link by UUID from Kutt v2 (`GET /api/v2/links/:id/stats`),
  /// which returns all sanitized `Link` fields alongside visit statistics.
  Future<KuttLinkResponse> fetchLinkById(String id) async {
    final response = await _send(
      () => _client.get(
        AppConfig.kuttEndpoint('/api/v2/links/$id/stats'),
        headers: _headers,
      ),
    );

    if (response.statusCode == 200) {
      final map = ApiHttpHelper.decodeJsonMap(
        response.body,
        onInvalid: _invalidJsonError,
      );
      final parsed = KuttLinkResponse.fromJson(map);
      if (parsed.id.isEmpty || parsed.link.isEmpty) {
        throw const AppException(
          type: AppErrorType.unknown,
          title: 'Respons Kutt tidak lengkap',
          message: 'Data short link dari Kutt tidak lengkap.',
        );
      }
      return parsed;
    }

    throw _mapKuttError(response);
  }

  Future<CardStats> fetchStats(String id) async {
    final response = await _send(
      () => _client.get(
        AppConfig.kuttEndpoint('/api/v2/links/$id/stats'),
        headers: _headers,
      ),
    );

    if (response.statusCode == 200) {
      final map = ApiHttpHelper.decodeJsonMap(
        response.body,
        onInvalid: _invalidJsonError,
      );
      return CardStats.fromKuttJson(map, id);
    }

    throw _mapKuttError(response);
  }

  Future<http.Response> _send(Future<http.Response> Function() request) {
    return ApiHttpHelper.send(
      request: request,
      onTimeout: () => const AppException(
        type: AppErrorType.timeout,
        title: 'Server Kutt timeout',
        message: 'Server short link Kutt terlalu lama merespons.',
        recoveryHint: 'Periksa koneksi internet atau status server Kutt Anda.',
        statusCode: 504,
      ),
      onTransportError: (_) {
        if (AppConfig.isKuttUsingPlaceholder) {
          return const AppException(
            type: AppErrorType.networkUnavailable,
            title: 'Konfigurasi server Kutt belum diisi',
            message:
                'KUTT_BASE_URL dan KUTT_API_KEY masih menggunakan nilai sementara.',
            recoveryHint:
                'Isi file .env dengan domain & API key Kutt Anda lalu jalankan ulang aplikasi.',
          );
        }
        return const AppException(
          type: AppErrorType.networkUnavailable,
          title: 'Tidak dapat terhubung ke server Kutt',
          message: 'Gagal menghubungi server short link Kutt.',
          recoveryHint:
              'Periksa koneksi internet dan pastikan server Kutt sedang aktif.',
        );
      },
    );
  }

  AppException _mapKuttError(http.Response response) {
    final body = ApiHttpHelper.tryDecodeMap(response.body);
    final rawError = (body?['error'] ?? body?['message'] ?? '')
        .toString()
        .toLowerCase();

    if (response.statusCode == 401 || response.statusCode == 403) {
      return AppException(
        type: AppErrorType.kuttUnauthorized,
        title: 'API key Kutt tidak valid (${response.statusCode})',
        message: 'Server Kutt menolak akses dengan API key yang terpasang.',
        recoveryHint:
            'Periksa kembali KUTT_API_KEY di file .env pada pengaturan akun Kutt Anda.',
        statusCode: response.statusCode,
      );
    }

    if (rawError.contains('already in use') ||
        (rawError.contains('custom url') && rawError.contains('use'))) {
      return AppException(
        type: AppErrorType.customUrlTaken,
        title: 'Nama pendek sudah digunakan',
        message: 'Custom URL tersebut sudah dipakai di server Kutt.',
        recoveryHint:
            'Gunakan nama pendek lain atau kosongkan agar dibuat otomatis.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode == 404 || rawError.contains('could not be found')) {
      return const AppException(
        type: AppErrorType.linkNotFound,
        title: 'Short link tidak ditemukan',
        message: 'Data short link tidak ditemukan di server Kutt.',
        recoveryHint: 'Link mungkin sudah dihapus dari dashboard Kutt.',
        statusCode: 404,
      );
    }

    if (response.statusCode == 429) {
      return const AppException(
        type: AppErrorType.rateLimited,
        title: 'Batas permintaan Kutt terlampaui (429)',
        message: 'Terlalu banyak permintaan ke server Kutt.',
        recoveryHint: 'Tunggu sebentar lalu coba lagi.',
        statusCode: 429,
        retryAfterSeconds: 60,
      );
    }

    if (response.statusCode == 504) {
      return const AppException(
        type: AppErrorType.timeout,
        title: 'Server Kutt timeout (504)',
        message: 'Server Kutt membutuhkan waktu terlalu lama.',
        recoveryHint: 'Silakan coba beberapa saat lagi.',
        statusCode: 504,
      );
    }

    return AppException(
      type: AppErrorType.unknown,
      title: 'Permintaan ke Kutt gagal (${response.statusCode})',
      message: 'Terjadi kesalahan saat memproses short link di server Kutt.',
      recoveryHint: 'Pastikan URL dan konfigurasi server Kutt sudah benar.',
      statusCode: response.statusCode,
    );
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
