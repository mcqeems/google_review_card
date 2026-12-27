import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/config/app_config.dart';
import '../../core/errors/app_error.dart';
import '../../core/utils/maps_url_parser.dart';
import '../models/place_conversion_result.dart';

class ProductmateApiClient {
  ProductmateApiClient({http.Client? client})
      : _client = client ?? http.Client();

  static const Duration _timeout = Duration(seconds: 20);

  final http.Client _client;

  Future<PlaceConversionResult> convertMapsLink(String rawInput) async {
    final normalizedUrl = MapsUrlParser.extractUrl(rawInput);
    if (!MapsUrlParser.isValidHttpUrl(normalizedUrl)) {
      throw const AppException(
        type: AppErrorType.invalidMapsUrl,
        title: 'Link Google Maps tidak valid',
        message: 'Masukkan link Google Maps yang diawali https://.',
        recoveryHint:
            'Buka bisnis Anda di Google Maps → ketuk Bagikan → pilih Salin link.',
        statusCode: 422,
      );
    }

    late final http.Response response;
    try {
      response = await _client
          .post(
            AppConfig.productmateEndpoint(),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'maps_url': normalizedUrl}),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const AppException(
        type: AppErrorType.timeout,
        title: 'Waktu permintaan habis',
        message: 'Server Productmate terlalu lama merespons (timeout).',
        recoveryHint: 'Periksa koneksi internet Anda lalu coba lagi.',
        statusCode: 504,
      );
    } on http.ClientException {
      throw const AppException(
        type: AppErrorType.networkUnavailable,
        title: 'Gagal terhubung ke layanan konversi',
        message: 'Tidak dapat menjangkau layanan Productmate.',
        recoveryHint: 'Pastikan koneksi internet aktif lalu coba kembali.',
      );
    } catch (_) {
      throw const AppException(
        type: AppErrorType.networkUnavailable,
        title: 'Koneksi bermasalah',
        message: 'Terjadi gangguan jaringan saat mengonversi link Maps.',
        recoveryHint: 'Periksa koneksi internet Anda lalu coba lagi.',
      );
    }

    final body = _tryDecodeMap(response.body);

    if (response.statusCode == 200) {
      final placeId = (body?['place_id'] as String?)?.trim() ?? '';
      final reviewUrl = (body?['review_url'] as String?)?.trim() ?? '';
      final verification =
          (body?['verification'] as String?)?.trim() ?? 'not_verified';

      if (placeId.isEmpty || reviewUrl.isEmpty) {
        throw const AppException(
          type: AppErrorType.unknown,
          title: 'Respons tidak lengkap',
          message: 'Layanan tidak mengembalikan link ulasan yang valid.',
          recoveryHint: 'Coba salin ulang link bisnis dari Google Maps.',
        );
      }

      return PlaceConversionResult(
        placeId: placeId,
        reviewUrl: reviewUrl,
        verification: verification,
        originalMapsUrl: normalizedUrl,
        inferredBusinessName: MapsUrlParser.inferBusinessName(rawInput),
      );
    }

    switch (response.statusCode) {
      case 422:
        throw const AppException(
          type: AppErrorType.invalidMapsUrl,
          title: 'Link Google Maps tidak valid (422)',
          message:
              'Link tidak mengarah ke profil bisnis spesifik di Google Maps.',
          recoveryHint:
              'Buka profil bisnis yang tepat di Google Maps, pilih Bagikan, lalu salin link-nya.',
          statusCode: 422,
        );
      case 429:
        final retryAfterHeader = int.tryParse(
          response.headers['retry-after']?.trim() ?? '',
        );
        final waitSeconds =
            (retryAfterHeader != null && retryAfterHeader >= 60)
                ? retryAfterHeader
                : 60;
        throw AppException(
          type: AppErrorType.rateLimited,
          title: 'Batas permintaan terlampaui (429)',
          message:
              'Terlalu banyak permintaan konversi ke Productmate dalam 1 menit.',
          recoveryHint: 'Tunggu minimal $waitSeconds detik lalu coba lagi.',
          statusCode: 429,
          retryAfterSeconds: waitSeconds,
        );
      case 502:
        throw const AppException(
          type: AppErrorType.shortUrlUnresolvable,
          title: 'Short URL Maps tidak dapat diurai (502)',
          message: 'Link pendek Google Maps gagal diurai oleh server.',
          recoveryHint:
              'Coba lagi atau buka link di browser lalu tempel URL Google Maps lengkap.',
          statusCode: 502,
        );
      case 504:
        throw const AppException(
          type: AppErrorType.timeout,
          title: 'Server konversi timeout (504)',
          message: 'Layanan Productmate membutuhkan waktu terlalu lama.',
          recoveryHint:
              'Coba lagi beberapa saat lagi atau gunakan URL Google Maps lengkap.',
          statusCode: 504,
        );
      default:
        throw AppException(
          type: AppErrorType.unknown,
          title: 'Konversi link gagal (${response.statusCode})',
          message: 'Layanan konversi sedang mengalami gangguan sementara.',
          recoveryHint: 'Silakan coba lagi beberapa saat lagi.',
          statusCode: response.statusCode,
        );
    }
  }

  Map<String, dynamic>? _tryDecodeMap(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  void dispose() => _client.close();
}
