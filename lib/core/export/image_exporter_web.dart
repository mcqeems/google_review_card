import 'dart:js_interop';
import 'package:share_plus/share_plus.dart';
import 'package:web/web.dart' as web;
import '../errors/app_error.dart';
import 'image_exporter.dart';

Future<String> savePngs(List<ExportedPng> files) async {
  try {
    for (final file in files) {
      final blob = web.Blob(
        <web.BlobPart>[file.bytes.toJS].toJS,
        web.BlobPropertyBag(type: 'image/png'),
      );
      final objectUrl = web.URL.createObjectURL(blob);
      final anchor = web.HTMLAnchorElement()
        ..href = objectUrl
        ..download = file.fileName
        ..style.display = 'none';
      web.document.body?.append(anchor);
      anchor.click();
      anchor.remove();
      web.URL.revokeObjectURL(objectUrl);
    }

    return files.length == 1
        ? 'PNG ${files.first.fileName} berhasil diunduh.'
        : '${files.length} file PNG (${files.map((f) => f.fileName).join(', ')}) berhasil diunduh.';
  } catch (_) {
    throw const AppException(
      type: AppErrorType.exportFailed,
      title: 'Gagal mengunduh PNG',
      message: 'Browser tidak dapat menyimpan file gambar kartu.',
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
    // Fallback to direct download if Web Share API is blocked in browser.
    await savePngs(files);
  }
}
