import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../errors/app_error.dart';
import 'image_exporter_io.dart'
    if (dart.library.js_interop) 'image_exporter_web.dart'
    as platform_exporter;

class ExportedPng {
  const ExportedPng({required this.baseName, required this.bytes});

  /// File name without `.png` extension.
  final String baseName;
  final Uint8List bytes;

  String get fileName => '$baseName.png';
}

final class CardImageExporter {
  const CardImageExporter._();

  static Future<Uint8List> captureBoundaryPng(
    GlobalKey boundaryKey, {
    double pixelRatio = 3.0,
  }) async {
    final renderObject = boundaryKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      throw const AppException(
        type: AppErrorType.exportFailed,
        title: 'Gagal merender gambar kartu',
        message: 'Area pratinjau kartu belum siap diekspor.',
        recoveryHint: 'Tunggu sejenak lalu tekan Simpan Gambar kembali.',
      );
    }

    final ui.Image image = await renderObject.toImage(pixelRatio: pixelRatio);
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw const AppException(
          type: AppErrorType.exportFailed,
          title: 'Konversi PNG gagal',
          message: 'Tidak dapat menghasilkan data PNG dari desain kartu.',
        );
      }
      return byteData.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  /// Saves PNGs to Android Gallery (album `ReviewCard`) or downloads in browser.
  static Future<String> savePngs(List<ExportedPng> files) =>
      platform_exporter.savePngs(files);

  /// Opens native share sheet (or downloads on unsupported browsers).
  static Future<void> sharePngs(
    List<ExportedPng> files, {
    required String shareText,
  }) => platform_exporter.sharePngs(files, shareText: shareText);
}
