import 'package:flutter/material.dart';
import 'package:yakri_patient/domain/models/shop.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/features/shop/shop_controller.dart';
import 'package:yakri_patient/ui/features/shop/widgets/shop_widgets.dart';

/// 배달 현황. 지도에서 라이더가 약국에서 집으로 움직이고, 아래에 도착 예정과 단계를 보여준다.
class DeliveryTrackingScreen extends StatelessWidget {
  const DeliveryTrackingScreen({required this.order, super.key});
  final ShopOrder order;

  static const _from = Alignment(-.55, -.5);
  static const _to = Alignment(.55, .45);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shop = ShopScope.of(context);
    final stage = shop.stageOf(order);
    final progress = switch (stage) {
      OrderStage.done => 1.0,
      OrderStage.onTheWay => shop.timeline.rideProgress(order, shop.now),
      _ => 0.0,
    };
    final rider = Alignment.lerp(_from, _to, progress)!;
    final minutes = shop.timeline.minutesLeft(order, shop.now);
    final arrival = TimeOfDay.fromDateTime(shop.timeline.estimatedArrival(order));
    final headline = switch (stage) {
      OrderStage.done => '배달을 완료했어요',
      OrderStage.onTheWay => '$minutes분 후 도착 예정',
      _ => '곧 배달을 시작해요',
    };
    final message = switch (stage) {
      OrderStage.paid => '약국이 주문을 확인하고 있어요',
      OrderStage.preparing => '약국에서 상품을 포장하고 있어요',
      OrderStage.onTheWay => '라이더가 상품을 들고 가고 있어요 · 도착 예정 ${arrival.format(context)}',
      OrderStage.done => '문 앞에 두고 갔어요. 상품을 확인해 주세요.',
    };
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final labels = order.stageLabels;

    return Scaffold(
      key: const Key('delivery-tracking-screen'),
      backgroundColor: palette.surface,
      extendBodyBehindAppBar: true,
      appBar: YakriAppBar(context: context, title: const SizedBox.shrink(), translucent: true),
      body: Column(
        children: [
          SizedBox(
            height: 330,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _MapPainter(
                      dark: Theme.of(context).brightness == Brightness.dark,
                      from: _from,
                      to: _to,
                      progress: progress,
                      route: palette.accent,
                    ),
                  ),
                ),
                Align(
                  alignment: _from,
                  child: _Pin(emoji: '🏪', label: order.pharmacy.name),
                ),
                const Align(
                  alignment: _to,
                  child: _Pin(emoji: '🏠', label: '우리 집'),
                ),
                if (stage == OrderStage.onTheWay)
                  AnimatedAlign(
                    key: const Key('delivery-rider'),
                    alignment: rider,
                    duration: reduceMotion ? Duration.zero : const Duration(seconds: 1),
                    curve: Curves.linear,
                    child: Semantics(
                      label: '라이더 위치',
                      child: Container(
                        width: 50,
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: palette.accent,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: palette.accent.withValues(alpha: .25),
                              spreadRadius: 8,
                            ),
                          ],
                        ),
                        child: const ExcludeSemantics(
                          child: Text('🛵', style: TextStyle(fontSize: 24)),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Transform.translate(
              offset: const Offset(0, -22),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(YakriRadius.lg)),
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                  children: [
                    Text(
                      order.pharmacy.name,
                      style: TextStyle(
                        color: palette.accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        headline,
                        key: const Key('delivery-headline'),
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(message, style: TextStyle(color: palette.textSecondary, height: 1.45)),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        for (var i = 0; i < labels.length; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: i <= stage.index ? palette.accent : palette.surfaceMuted,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  labels[i],
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: i == stage.index
                                        ? palette.accent
                                        : i < stage.index
                                        ? palette.textPrimary
                                        : palette.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (stage == OrderStage.onTheWay) ...[
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: palette.surfaceMuted,
                          borderRadius: BorderRadius.circular(YakriRadius.md),
                        ),
                        child: Row(
                          children: [
                            const ExcludeSemantics(
                              child: Text('🛵', style: TextStyle(fontSize: 22)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '배달 파트너',
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '안심번호로 연결돼요',
                                    style: TextStyle(color: palette.textSecondary, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton.tonal(
                              style: FilledButton.styleFrom(minimumSize: const Size(64, 40)),
                              onPressed: YakriButtonHaptics.tap(
                                () => ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('배달 연동 후 안심번호로 전화가 연결돼요.')),
                                ),
                              ),
                              child: const Text('전화'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SummaryRow('주문번호', '${order.number}'),
                    SummaryRow('상품', order.label),
                    SummaryRow('결제 금액', formatWon(order.total)),
                    const SizedBox(height: 8),
                    Text(
                      '배달 연동 전이라 진행 상황은 예시 시간표로 보여줘요.',
                      style: TextStyle(color: palette.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.emoji, required this.label});
  final String emoji, label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.surface,
            shape: BoxShape.circle,
            boxShadow: const [
              BoxShadow(color: Color(0x38000000), blurRadius: 14, offset: Offset(0, 4)),
            ],
          ),
          child: ExcludeSemantics(child: Text(emoji, style: const TextStyle(fontSize: 19))),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(YakriRadius.pill),
          ),
          child: Text(
            label,
            style: TextStyle(color: palette.textPrimary, fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _MapPainter extends CustomPainter {
  const _MapPainter({
    required this.dark,
    required this.from,
    required this.to,
    required this.progress,
    required this.route,
  });

  final bool dark;
  final Alignment from, to;
  final double progress;
  final Color route;

  @override
  void paint(Canvas canvas, Size size) {
    final land = dark ? const Color(0xFF1F2320) : const Color(0xFFEEF1EC);
    final block = dark ? const Color(0xFF272C28) : const Color(0xFFE2E7E0);
    final road = dark ? const Color(0xFF33383C) : Colors.white;
    final water = dark ? const Color(0xFF1B2B38) : const Color(0xFFD6E6F2);
    canvas.drawRect(Offset.zero & size, Paint()..color = land);
    final w = size.width, h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(0, h * .78)
        ..quadraticBezierTo(w * .3, h * .7, w * .5, h * .8)
        ..quadraticBezierTo(w * .75, h * .9, w, h * .74)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = water,
    );
    for (final rect in [
      Rect.fromLTWH(w * .08, h * .12, w * .22, h * .16),
      Rect.fromLTWH(w * .62, h * .1, w * .26, h * .14),
      Rect.fromLTWH(w * .38, h * .32, w * .14, h * .2),
      Rect.fromLTWH(w * .72, h * .4, w * .18, h * .16),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        Paint()..color = block,
      );
    }
    final roadPaint = Paint()
      ..color = road
      ..strokeWidth = 10;
    canvas
      ..drawLine(Offset(0, h * .42), Offset(w, h * .42), roadPaint)
      ..drawLine(Offset(w * .48, 0), Offset(w * .48, h), roadPaint)
      ..drawLine(Offset(w * .18, 0), Offset(w * .3, h), roadPaint);

    Offset point(Alignment a) => a.alongSize(size);
    final start = point(from), end = point(to);
    final dashed = Paint()
      ..color = route.withValues(alpha: .45)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    const dashes = 24;
    for (var i = 0; i < dashes; i += 2) {
      canvas.drawLine(
        Offset.lerp(start, end, i / dashes)!,
        Offset.lerp(start, end, (i + 1) / dashes)!,
        dashed,
      );
    }
    if (progress > 0) {
      canvas.drawLine(
        start,
        Offset.lerp(start, end, progress)!,
        Paint()
          ..color = route
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.progress != progress || old.dark != dark || old.route != route;
}
