import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/services/prescription_private_preview.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('camera image becomes a 12 by 16 pixel preview', () async {
    final original = await _samplePhoto();
    final preview = await const PrescriptionPrivatePreview().obscure(original);

    expect(preview, isNotNull);
    expect(preview, isNot(equals(original)));
    final codec = await ui.instantiateImageCodec(preview!);
    try {
      final frame = await codec.getNextFrame();
      expect(frame.image.width, PrescriptionPrivatePreview.width);
      expect(frame.image.height, PrescriptionPrivatePreview.height);
      frame.image.dispose();
    } finally {
      codec.dispose();
    }
  });

  test('invalid image cannot be shown as an unredacted fallback', () async {
    await expectLater(
      const PrescriptionPrivatePreview().obscure(Uint8List.fromList([1, 2])),
      throwsA(isA<Exception>()),
    );
  });
}

Future<Uint8List> _samplePhoto() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, 600, 800),
    ui.Paint()..color = const ui.Color(0xffffffff),
  );
  canvas.drawRect(
    const ui.Rect.fromLTWH(50, 100, 500, 180),
    ui.Paint()..color = const ui.Color(0xff333333),
  );
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(600, 800);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
  }
}
