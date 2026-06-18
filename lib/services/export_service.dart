import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart' show Share, XFile;

class ExportService {
  static final ExportService _instance = ExportService._();
  factory ExportService() => _instance;
  ExportService._();

  /// Captures the widget attached to [repaintKey] and returns PNG bytes.
  Future<Uint8List?> captureWidget(GlobalKey repaintKey,
      {double pixelRatio = 3.0}) async {
    try {
      final boundary = repaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return null;

      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('captureWidget error: $e');
      return null;
    }
  }

  /// Saves PNG bytes to the app's documents folder.
  /// Returns the saved file path, or null on web/failure.
  Future<String?> savePng(Uint8List bytes, String name) async {
    if (kIsWeb) return null;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory(p.join(dir.path, 'WatchFaceExports'));
      if (!folder.existsSync()) folder.createSync(recursive: true);

      final fileName =
          '${name.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_')}_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File(p.join(folder.path, fileName));
      await file.writeAsBytes(bytes);
      return file.path;
    } catch (e) {
      debugPrint('savePng error: $e');
      return null;
    }
  }

  /// Share a PNG file through the Android/iOS share sheet.
  Future<void> shareImage(Uint8List bytes, String name) async {
    if (kIsWeb) {
      // On web just show a message – share_plus web requires a URL
      return;
    }
    try {
      // Write to a temp location first
      final dir = await getTemporaryDirectory();
      final tmpFile = File(
          p.join(dir.path, '${name.replaceAll(RegExp(r'\s+'), '_')}.png'));
      await tmpFile.writeAsBytes(bytes);

      await Share.shareXFiles(
        [XFile(tmpFile.path, mimeType: 'image/png')],
        subject: name,
        text: 'Check out my watch face: $name — made with WatchFace Hub!',
      );
    } catch (e) {
      debugPrint('shareImage error: $e');
    }
  }

  /// All-in-one: capture → save → share.
  Future<ExportResult> exportAndShare(
    GlobalKey repaintKey,
    String watchFaceName, {
    double pixelRatio = 3.0,
  }) async {
    final bytes = await captureWidget(repaintKey, pixelRatio: pixelRatio);
    if (bytes == null) {
      return ExportResult(success: false, error: 'Could not capture canvas');
    }

    final savedPath = await savePng(bytes, watchFaceName);
    await shareImage(bytes, watchFaceName);

    return ExportResult(
      success: true,
      savedPath: savedPath,
      bytes: bytes,
    );
  }
}

class ExportResult {
  final bool success;
  final String? savedPath;
  final Uint8List? bytes;
  final String? error;

  const ExportResult({
    required this.success,
    this.savedPath,
    this.bytes,
    this.error,
  });
}
