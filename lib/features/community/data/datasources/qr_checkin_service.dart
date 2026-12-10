import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:image_picker/image_picker.dart';

class QrScanResult {
  final String? code;
  final int latencyMs;
  final String? error;

  const QrScanResult({
    this.code,
    this.latencyMs = 0,
    this.error,
  });
}

/// Quét mã QR vé sự kiện trực tiếp trên thiết bị bằng Google ML Kit Barcode Scanning (Week 11).
class QrCheckInService {
  final ImagePicker _picker = ImagePicker();

  Future<QrScanResult> scanFromSource(ImageSource source) async {
    XFile? picked;
    try {
      picked = await _picker.pickImage(source: source, imageQuality: 90);
    } catch (e) {
      return QrScanResult(error: 'Không mở được thiết bị ảnh/camera: $e');
    }

    if (picked == null) {
      return const QrScanResult(error: 'Đã hủy chọn ảnh QR.');
    }

    final sw = Stopwatch()..start();
    final scanner = BarcodeScanner(formats: [BarcodeFormat.qrCode]);
    try {
      final inputImage = InputImage.fromFilePath(picked.path);
      final barcodes = await scanner.processImage(inputImage);
      sw.stop();

      for (final b in barcodes) {
        final val = b.rawValue?.trim();
        if (val != null && val.isNotEmpty) {
          return QrScanResult(code: val, latencyMs: sw.elapsedMilliseconds);
        }
      }
      return QrScanResult(
        latencyMs: sw.elapsedMilliseconds,
        error: 'Không nhận diện thấy mã QR CapGo trong ảnh.',
      );
    } catch (e) {
      sw.stop();
      return QrScanResult(
        latencyMs: sw.elapsedMilliseconds,
        error: 'ML Kit không thể giải mã QR: $e',
      );
    } finally {
      await scanner.close();
    }
  }
}
