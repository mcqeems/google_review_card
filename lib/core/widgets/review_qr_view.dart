import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Generates a local QR code matching Kutt's browser `qrcode.js` settings:
/// black modules/eyes on white background, error correction level H.
class ReviewQrView extends StatelessWidget {
  const ReviewQrView({
    super.key,
    required this.data,
    required this.size,
    this.padding = const EdgeInsets.all(10),
  });

  final String data;
  final double size;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return QrImageView(
      data: data,
      size: size,
      version: QrVersions.auto,
      errorCorrectionLevel: QrErrorCorrectLevel.H,
      gapless: true,
      backgroundColor: Colors.white,
      padding: padding,
      semanticsLabel: 'QR Code $data',
      eyeStyle: const QrEyeStyle(
        eyeShape: QrEyeShape.square,
        color: Colors.black,
      ),
      dataModuleStyle: const QrDataModuleStyle(
        dataModuleShape: QrDataModuleShape.square,
        color: Colors.black,
      ),
    );
  }
}
