import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

/// Normalized in-memory strokes. PNG is exported only on explicit submission.
class ConsentSignatureController extends ChangeNotifier {
  final _strokes = <List<Offset>>[];
  bool _drawing = false;
  int _points = 0;
  bool get isEmpty => _strokes.isEmpty;
  bool get hasSignature => _strokes.any((stroke) {
    double length = 0;
    for (int i = 1; i < stroke.length; i++) {
      length += (stroke[i] - stroke[i - 1]).distance;
    }
    return length >= .08;
  });
  void start(Offset position, Size size) {
    if (_strokes.length >= 100 || _points >= 4000) return;
    _strokes.add([]);
    _drawing = true;
    add(position, size);
  }

  void add(Offset position, Size size) {
    if (!_drawing || _points >= 4000 || size.isEmpty) return;
    _strokes.last.add(
      Offset((position.dx / size.width).clamp(0, 1), (position.dy / size.height).clamp(0, 1)),
    );
    _points++;
    notifyListeners();
  }

  void finish() {
    _drawing = false;
    notifyListeners();
  }

  void clear() {
    _strokes.clear();
    _drawing = false;
    _points = 0;
    notifyListeners();
  }

  void paint(Canvas canvas, Size size, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final stroke in _strokes) {
      if (stroke.length < 2) continue;
      final path = Path()..moveTo(stroke.first.dx * size.width, stroke.first.dy * size.height);
      for (final p in stroke.skip(1)) {
        path.lineTo(p.dx * size.width, p.dy * size.height);
      }
      canvas.drawPath(path, paint);
    }
  }

  Future<Uint8List> toPng() async {
    if (!hasSignature) throw StateError('Signature required');
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 640, 240), Paint()..color = Colors.white);
    paint(canvas, const Size(640, 240), Colors.black);
    final picture = recorder.endRecording();
    final image = await picture.toImage(640, 240);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('PNG unavailable');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
      picture.dispose();
    }
  }
}

class ConsentSignaturePad extends StatefulWidget {
  const ConsentSignaturePad({required this.onChanged, this.controller, super.key});
  final ValueChanged<bool> onChanged;
  final ConsentSignatureController? controller;
  @override
  State<ConsentSignaturePad> createState() => _ConsentSignaturePadState();
}

class _ConsentSignaturePadState extends State<ConsentSignaturePad>
    with AutomaticKeepAliveClientMixin {
  late final ConsentSignatureController _controller =
      widget.controller ?? ConsentSignatureController();
  @override
  bool get wantKeepAlive => true;
  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
  }

  void _changed() {
    setState(() {});
    widget.onChanged(_controller.hasSignature);
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final en = Localizations.localeOf(context).languageCode == 'en';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: en ? 'Draw your signature with your finger' : '손가락으로 서명하는 영역',
          child: Container(
            height: 180,
            decoration: BoxDecoration(
              color: context.palette.surface,
              border: Border.all(color: context.palette.border),
              borderRadius: BorderRadius.circular(YakriRadius.md),
            ),
            clipBehavior: Clip.antiAlias,
            child: LayoutBuilder(
              builder: (context, c) => GestureDetector(
                key: const Key('consent-signature-pad'),
                behavior: HitTestBehavior.opaque,
                dragStartBehavior: DragStartBehavior.down,
                onPanStart: (d) => _controller.start(d.localPosition, c.biggest),
                onPanUpdate: (d) => _controller.add(d.localPosition, c.biggest),
                onPanEnd: (_) => _controller.finish(),
                onPanCancel: _controller.finish,
                child: CustomPaint(
                  painter: _SignaturePainter(_controller, context.palette.textPrimary),
                  child: _controller.isEmpty
                      ? Center(
                          child: Text(
                            en ? 'Sign here' : '여기에 서명해 주세요',
                            style: TextStyle(color: context.palette.textSecondary),
                          ),
                        )
                      : const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            key: const Key('consent-signature-clear'),
            onPressed: _controller.clear,
            child: Text(en ? 'Clear and sign again' : '지우고 다시 서명'),
          ),
        ),
      ],
    );
  }
}

class _SignaturePainter extends CustomPainter {
  _SignaturePainter(this.controller, this.color) : super(repaint: controller);
  final ConsentSignatureController controller;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) => controller.paint(canvas, size, color);
  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.controller != controller;
}
