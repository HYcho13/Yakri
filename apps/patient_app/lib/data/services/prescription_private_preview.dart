import 'dart:typed_data';
import 'dart:ui' as ui;

/// Creates a tiny, unreadable document silhouette from a camera capture.
///
/// The preview contains only 12 × 16 pixels, regardless of source resolution.
/// No original-resolution image or OCR text is retained in the result.
class PrescriptionPrivatePreview {
  const PrescriptionPrivatePreview();

  static const width = 12;
  static const height = 16;

  Future<Uint8List?> obscure(Uint8List originalBytes) async {
    final codec = await ui.instantiateImageCodec(originalBytes);
    try {
      final frame = await codec.getNextFrame();
      try {
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        canvas.drawImageRect(
          frame.image,
          ui.Rect.fromLTWH(
            0,
            0,
            frame.image.width.toDouble(),
            frame.image.height.toDouble(),
          ),
          ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
          ui.Paint()..filterQuality = ui.FilterQuality.low,
        );
        final picture = recorder.endRecording();
        try {
          final obscured = await picture.toImage(width, height);
          try {
            final data = await obscured.toByteData(format: ui.ImageByteFormat.png);
            return data?.buffer.asUint8List();
          } finally {
            obscured.dispose();
          }
        } finally {
          picture.dispose();
        }
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }
}
