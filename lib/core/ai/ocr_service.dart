import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrResult {
  final String fullText;
  final int blockCount;
  final int latencyMs;

  const OcrResult({
    required this.fullText,
    required this.blockCount,
    required this.latencyMs,
  });
}

/// Service On-Device OCR v2 (Google ML Kit) với Frame Throttling (400ms / 2.5 FPS)
/// và giải phóng bộ nhớ C++ native theo đúng hướng dẫn Tuần 11.
class OcrService {
  final TextRecognizer _recognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  bool _isProcessing = false;
  DateTime _lastProcessedAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// Chạy OCR cho ảnh tĩnh (chụp hóa đơn / tài liệu từ thư viện hoặc camera).
  Future<OcrResult> processFilePath(String path) async {
    final sw = Stopwatch()..start();
    final input = InputImage.fromFilePath(path);
    final recognized = await _recognizer.processImage(input);
    sw.stop();
    return OcrResult(
      fullText: recognized.text,
      blockCount: recognized.blocks.length,
      latencyMs: sw.elapsedMilliseconds,
    );
  }

  /// Frame Throttling cho camera stream (2.5 FPS = 400ms/khung) tránh nghẽn RAM & OOM.
  Future<OcrResult?> processThrottledFrame(InputImage inputImage) async {
    final now = DateTime.now();
    if (now.difference(_lastProcessedAt).inMilliseconds < 400) return null;
    if (_isProcessing) return null;

    _isProcessing = true;
    _lastProcessedAt = now;
    try {
      final sw = Stopwatch()..start();
      final recognized = await _recognizer.processImage(inputImage);
      sw.stop();
      return OcrResult(
        fullText: recognized.text,
        blockCount: recognized.blocks.length,
        latencyMs: sw.elapsedMilliseconds,
      );
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> dispose() async {
    await _recognizer.close();
  }
}
