import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

/// 약리 심볼: 위치 핀(里, 길) 안을 캡슐(藥, 약) 모양으로 비워낸 도형.
///
/// `design/logo/yakri-symbol.svg`, `scripts/generate_app_icons.py`와 같은 64×64 좌표를 쓴다.
/// 도형을 바꾸면 세 곳을 함께 고친다.
class YakriMark extends StatelessWidget {
  const YakriMark({this.size = 28, this.color, super.key});

  final double size;

  /// 기본값은 현재 테마의 강조색.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: YakriMarkPainter(color: color ?? context.palette.accent)),
    );
  }
}

/// 파란 둥근 사각형 위 흰 심볼. 앱 아이콘과 같은 구성이다.
class YakriAppIcon extends StatelessWidget {
  const YakriAppIcon({this.size = 36, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: YakriColors.blue,
        borderRadius: BorderRadius.circular(size * .225),
      ),
      alignment: const Alignment(0, -.05),
      child: YakriMark(size: size * .625, color: Colors.white),
    );
  }
}

class YakriMarkPainter extends CustomPainter {
  const YakriMarkPainter({required this.color, this.capsuleProgress = 1});

  final Color color;

  /// 0이면 핀만, 1이면 캡슐 구멍과 이음선까지. 스플래시에서 캡슐이 열리는 데 쓴다.
  final double capsuleProgress;

  static Path pinPath() => Path()
    ..moveTo(32, 60)
    ..cubicTo(25.5, 52.6, 12, 39.6, 12, 26)
    ..arcToPoint(const Offset(52, 26), radius: const Radius.circular(20))
    ..cubicTo(52, 39.6, 38.5, 52.6, 32, 60)
    ..close();

  static Path capsulePath({double scale = 1}) {
    const center = Offset(32, 25);
    final capsule = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 24 * scale, height: 10.4 * scale),
          Radius.circular(5.2 * scale),
        ),
      );
    final matrix = Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0, 1)
      ..rotateZ(-math.pi / 4);
    return capsule.transform(matrix.storage);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 64, size.height / 64);
    final paint = Paint()
      ..color = color
      ..isAntiAlias = true;
    final open = capsuleProgress.clamp(0.0, 1.0);
    if (open <= 0) {
      canvas.drawPath(pinPath(), paint);
    } else {
      canvas.drawPath(
        Path.combine(PathOperation.difference, pinPath(), capsulePath(scale: open)),
        paint,
      );
      // 캡슐 가운데 이음선: 구멍을 두 칸으로 나눠 작은 크기에서도 알약으로 읽히게 한다.
      final seam = Paint()
        ..color = color
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      final half = 5.7 * open;
      const c = Offset(32, 25);
      final d = Offset(half / math.sqrt2, half / math.sqrt2);
      canvas.drawLine(c + d, c - d, seam);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(YakriMarkPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.capsuleProgress != capsuleProgress;
}

/// 심볼 + "약리" 글자를 가로로 붙인 로고. 홈 상단에서 쓴다.
class YakriWordmark extends StatelessWidget {
  const YakriWordmark({required this.name, this.size = 28, super.key});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          YakriMark(size: size),
          SizedBox(width: size * .2),
          Text(
            name,
            style: TextStyle(
              color: context.palette.textPrimary,
              fontSize: size * .75,
              fontWeight: FontWeight.w800,
              letterSpacing: -size * .045,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

/// 둥근 사각형 안에 색 아이콘. 홈 아이콘 그리드와 목록 행에서 쓴다.
class YakriIconBadge extends StatelessWidget {
  const YakriIconBadge({
    required this.icon,
    required this.color,
    this.size = 40,
    super.key,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: dark ? .22 : .13),
        borderRadius: BorderRadius.circular(size * (size > 44 ? .34 : .3)),
      ),
      child: Icon(icon, color: color, size: size * .55),
    );
  }
}

/// 흰 그룹 카드. 회색 바탕 위에서 섹션을 나눈다.
class YakriSectionCard extends StatelessWidget {
  const YakriSectionCard({required this.child, this.title, this.padding, super.key});

  final String? title;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: context.palette.surface, borderRadius: YakriRadius.cardAll),
      child: Padding(
        padding: padding ?? const EdgeInsets.fromLTRB(20, 22, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Text(
                title!,
                style: TextStyle(
                  color: context.palette.textPrimary,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.4,
                ),
              ),
              const SizedBox(height: 16),
            ],
            child,
          ],
        ),
      ),
    );
  }
}
