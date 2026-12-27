import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import '../errors/app_error.dart';
import 'image_exporter.dart';

Future<String> savePngs(List<ExportedPng> files) async {
  try {
    final hasPermission = await Gal.hasPermission(toAlbum: true);
    if (!hasPermission) {
      final granted = await Gal.requestPermission(toAlbum: true);
      if (!granted) {
        throw const AppException(
          type: AppErrorType.exportFailed,
          title: 'Izin galeri ditolak',
          message: 'Aplikasi memerlukan izin penyimpanan untuk menyimpan PNG.',
          recoveryHint:
              'Aktifkan izin Foto/Penyimpanan di pengaturan Android lalu coba lagi.',
        );
      }
    }

    for (final file in files) {
      await Gal.putImageBytes(
        file.bytes,
        album: 'ReviewCard',
        name: file.baseName,
      );
    }

    return files.length == 1
        ? 'Gambar ${files.first.fileName} disimpan ke Galeri (album ReviewCard).'
        : '${files.length} gambar PNG (Depan & Belakang) disimpan ke Galeri (album ReviewCard).';
  } on AppException {
    rethrow;
  } on GalException catch (e) {
    if (e.type == GalExceptionType.permissionDenied) {
      throw const AppException(
        type: AppErrorType.exportFailed,
        title: 'Izin galeri ditolak',
        message: 'Gagal menyimpan kartu ke Galeri karena izin tidak diberikan.',
        recoveryHint: 'Izinkan akses Galeri di pengaturan perangkat Anda.',
      );
    }
    throw const AppException(
      type: AppErrorType.exportFailed,
      title: 'Gagal menyimpan PNG ke Galeri',
      message: 'Terjadi kesalahan saat menulis gambar kartu ke penyimpanan.',
      recoveryHint: 'Pastikan ruang penyimpanan mencukupi lalu coba lagi.',
    );
  }
}

Future<void> sharePngs(
  List<ExportedPng> files, {
  required String shareText,
}) async {
  try {
    await SharePlus.instance.share(
      ShareParams(
        files: files
            .map((f) => XFile.fromData(f.bytes, mimeType: 'image/png'))
            .toList(),
        fileNameOverrides: files.map((f) => f.fileName).toList(),
        text: shareText,
        downloadFallbackEnabled: true,
      ),
    );
  } catch (_) {
    throw const AppException(
      type: AppErrorType.exportFailed,
      title: 'Gagal membagikan gambar',
      message: 'Tidak dapat membuka menu berbagi sistem.',
    );
  }
}
