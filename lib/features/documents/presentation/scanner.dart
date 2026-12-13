import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/ai/ocr_service.dart';
import '../document_store.dart';
import 'paper.dart';
import 'review.dart';

class Scanner extends StatefulWidget {
  const Scanner(this.store, this.rows, this.courses, {super.key});
  final DocumentStore store;
  final List<RowData> rows, courses;
  @override
  State<Scanner> createState() => _ScannerState();
}

class _ScannerState extends State<Scanner> with WidgetsBindingObserver {
  CameraController? camera;
  final service = OcrService();
  bool flash = false,
      automatic = false,
      busy = false,
      active = true,
      processing = false;
  String? error;
  int generation = 0;
  Future<void>? frame;
  Future<OcrResult>? recognition;
  final clock = Stopwatch()..start();
  int lastFrame = -400;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    active = state == AppLifecycleState.resumed;
    if (!active) {
      release();
    } else if (!busy) {
      start();
    }
  }

  void release() {
    generation++;
    final old = camera;
    camera = null;
    flash = false;
    automatic = false;
    old?.dispose();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    release();
    close();
    super.dispose();
  }

  Future<void> close() async {
    await frame;
    try {
      await recognition;
    } catch (_) {
      // The capture flow reports failures while the page is still mounted.
    }
    await service.dispose();
  }

  Future<void> start() async {
    if (!mounted || !active || camera != null) return;
    final token = ++generation;
    setState(() => error = null);
    CameraController? next;
    try {
      final cameras = await availableCameras();
      if (token != generation) return;
      final desc = cameras.firstWhere(
        (e) => e.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      next = CameraController(
        desc,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      await next.initialize();
      if (token != generation || !mounted) {
        await next.dispose();
        return;
      }
      setState(() => camera = next);
    } catch (_) {
      await next?.dispose();
      if (mounted && token == generation) {
        setState(
          () => error =
              'Không mở được camera. Cấp quyền trong Cài đặt hoặc chọn ảnh có sẵn.',
        );
      }
    }
  }

  Future<void> processFrame(CameraImage img, CameraController cam) async {
    if (processing ||
        busy ||
        !automatic ||
        !mounted ||
        clock.elapsedMilliseconds - lastFrame < 400) {
      return;
    }
    lastFrame = clock.elapsedMilliseconds;
    processing = true;
    try {
      final degrees = const {
        DeviceOrientation.portraitUp: 0,
        DeviceOrientation.landscapeLeft: 90,
        DeviceOrientation.portraitDown: 180,
        DeviceOrientation.landscapeRight: 270,
      }[cam.value.deviceOrientation]!;
      final desc = cam.description;
      final rotation = Platform.isIOS
          ? desc.sensorOrientation
          : (desc.sensorOrientation +
                    (desc.lensDirection == CameraLensDirection.front
                        ? degrees
                        : -degrees) +
                    360) %
                360;
      final plane = img.planes.first;
      final result = await service.processThrottledFrame(
        InputImage.fromBytes(
          bytes: img.planes.length == 1 ? plane.bytes : _nv21(img),
          metadata: InputImageMetadata(
            size: Size(img.width.toDouble(), img.height.toDouble()),
            rotation: InputImageRotationValue.fromRawValue(rotation)!,
            format: Platform.isAndroid
                ? InputImageFormat.nv21
                : InputImageFormat.bgra8888,
            bytesPerRow: Platform.isAndroid ? img.width : plane.bytesPerRow,
          ),
        ),
      );
      if (mounted &&
          automatic &&
          camera == cam &&
          result != null &&
          result.fullText.trim().isNotEmpty) {
        scheduleMicrotask(() {
          if (mounted && automatic && !busy) capture(false);
        });
      }
    } catch (_) {
      if (mounted && automatic) {
        setState(() => automatic = false);
        message(context, 'Không thể tự quét. Hãy chụp thủ công.');
      }
    } finally {
      processing = false;
    }
  }

  Future<void> auto() async {
    final cam = camera;
    if (cam == null) return;
    try {
      if (cam.value.isStreamingImages) {
        await cam.stopImageStream();
        if (mounted) setState(() => automatic = false);
        return;
      }
      setState(() => automatic = true);
      await cam.startImageStream((img) {
        if (!processing && automatic && !busy) frame = processFrame(img, cam);
      });
    } catch (_) {
      if (mounted) {
        setState(() => automatic = false);
        message(context, 'Không hỗ trợ tự quét.');
      }
    }
  }

  Future<void> capture(bool gallery) async {
    if (busy || !mounted) return;
    setState(() {
      busy = true;
      automatic = false;
    });
    bool again = false;
    try {
      final cam = camera;
      if (cam != null && cam.value.isStreamingImages) {
        await cam.stopImageStream();
      }
      await frame;
      if (!mounted) return;
      final photo = gallery
          ? await ImagePicker().pickImage(source: ImageSource.gallery)
          : await cam!.takePicture();
      if (photo == null || !mounted) return;
      release();
      final result = await (recognition = service.processFilePath(photo.path));
      if (!mounted) return;
      final value = await push<String>(
        context,
        Review(
          widget.store,
          widget.rows,
          widget.courses,
          File(photo.path),
          result,
        ),
      );
      if (!mounted) return;
      if (value == 'done') {
        Navigator.pop(context, true);
        return;
      }
      again = value == 'gallery';
    } catch (_) {
      if (mounted) {
        message(
          context,
          'Không nhận dạng được ảnh. Thử chụp lại ở nơi đủ sáng.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (again) {
          scheduleMicrotask(() => capture(true));
        } else if (ModalRoute.of(context)?.isCurrent == true) {
          start();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cam = camera;
    return page(
      context,
      'Quét văn bản',
      Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: ColoredBox(
                color: const Color(0xff494539),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (cam != null && !busy) Center(child: CameraPreview(cam)),
                    if (cam != null && !busy) ...[
                      CustomPaint(painter: _Frame()),
                      Align(
                        alignment: const Alignment(0, .87),
                        child: Text(
                          automatic
                              ? 'Đang tìm văn bản…'
                              : 'Đặt trang giấy trong khung',
                          style: const TextStyle(
                            color: Colors.white,
                            backgroundColor: Colors.black45,
                          ),
                        ),
                      ),
                    ],
                    if (busy || cam == null)
                      Center(
                        child: error == null || busy
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const CircularProgressIndicator(color: tan),
                                  if (busy)
                                    const Text(
                                      'Đang nhận dạng…',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                ],
                              )
                            : Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      error!,
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                                    action('Thử lại', start),
                                  ],
                                ),
                              ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          gap,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Flexible(
                child: TextButton(
                  onPressed: busy ? null : () => capture(true),
                  child: const Text('Chọn ảnh'),
                ),
              ),
              IconButton(
                tooltip: 'Chụp ảnh',
                onPressed: busy || cam == null ? null : () => capture(false),
                icon: Icon(
                  Icons.radio_button_checked,
                  size: 64,
                  color: accent(context),
                ),
              ),
              Flexible(
                child: TextButton(
                  onPressed: busy || cam == null ? null : auto,
                  child: Text(
                    automatic ? 'Dừng' : 'Tự động',
                    style: const TextStyle(color: olive),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: busy || cam == null
              ? null
              : () async {
                  try {
                    await cam.setFlashMode(
                      flash ? FlashMode.off : FlashMode.torch,
                    );
                    if (mounted) setState(() => flash = !flash);
                  } catch (_) {
                    if (context.mounted) {
                      message(context, 'Không bật được đèn flash.');
                    }
                  }
                },
          child: Text(flash ? 'Tắt flash' : 'Đèn flash'),
        ),
      ],
    );
  }
}

// CameraX can return three strided YUV planes even when NV21 is requested.
Uint8List _nv21(CameraImage image) {
  final width = image.width, height = image.height;
  final result = Uint8List(width * height * 3 ~/ 2);
  final planes = image.planes;
  if (planes.length != 3) throw const FormatException('YUV');
  for (int y = 0; y < height; y++) {
    final start = y * planes[0].bytesPerRow;
    result.setRange(y * width, (y + 1) * width, planes[0].bytes, start);
  }
  var offset = width * height;
  for (int y = 0; y < height ~/ 2; y++) {
    for (int x = 0; x < width ~/ 2; x++) {
      for (int i = 2; i >= 1; i--) {
        final plane = planes[i];
        result[offset++] =
            plane.bytes[y * plane.bytesPerRow + x * (plane.bytesPerPixel ?? 1)];
      }
    }
  }
  return result;
}

class _Frame extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(22, 38, size.width - 44, size.height * .74);
    final paint = Paint()
      ..strokeWidth = 3
      ..color = Colors.white;
    for (final o in [
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ]) {
      canvas.drawLine(o, o.translate(o.dx == 22 ? 24 : -24, 0), paint);
      canvas.drawLine(o, o.translate(0, o.dy == 38 ? 24 : -24), paint);
    }
    canvas.drawLine(
      rect.centerLeft,
      rect.centerRight,
      paint
        ..color = const Color(0xffb4c394)
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_Frame old) => false;
}
