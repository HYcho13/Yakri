import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/domain/models/shop.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/shop/shop_controller.dart';
import 'package:yakri_patient/ui/features/shop/views/delivery_tracking_screen.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.palette.surface,
    appBar: YakriAppBar(
      context: context,
      backgroundColor: context.palette.surface,
      title: const Text('주문 내역'),
    ),
    body: const SafeArea(top: false, child: AdaptiveBody(child: OrdersList())),
  );
}

/// 주문 목록. 내역 화면의 "주문" 탭과 주문 상태 화면에서 함께 쓴다.
class OrdersList extends StatelessWidget {
  const OrdersList({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shop = ShopScope.of(context);
    final orders = shop.orders;
    if (orders.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 90),
          Icon(LucideIcons.package, size: 52, color: palette.textSecondary),
          const SizedBox(height: 16),
          Text(
            '아직 주문이 없어요',
            textAlign: TextAlign.center,
            style: TextStyle(color: palette.textPrimary, fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            '홈의 상황별 상품에서 미리 결제하고 받아 보세요.',
            textAlign: TextAlign.center,
            style: TextStyle(color: palette.textSecondary),
          ),
        ],
      );
    }
    return ListView.separated(
      key: const Key('orders-list'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: orders.length,
      separatorBuilder: (_, _) => Divider(height: 24, thickness: 8, color: palette.canvas),
      itemBuilder: (context, index) => _OrderCard(order: orders[index]),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final ShopOrder order;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shop = ShopScope.of(context);
    final stage = shop.stageOf(order);
    final labels = order.stageLabels;
    final step = stage.index.clamp(0, labels.length - 1);
    return Column(
      key: Key('order-${order.number}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '주문번호 ${order.number} · ${order.pharmacy.name} · ${order.method.label}',
          style: TextStyle(color: palette.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                order.label,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              formatWon(order.total),
              style: TextStyle(color: palette.textPrimary, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (order.cancelled)
          Text(
            '주문을 취소했어요 · 결제도 취소됐어요',
            style: TextStyle(color: palette.textSecondary, fontWeight: FontWeight.w600),
          )
        else ...[
          Semantics(
            label: '주문 진행 ${labels[step]}',
            child: ExcludeSemantics(
              child: Column(
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < labels.length; i++) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(
                          child: Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: i <= step ? palette.accent : palette.surfaceMuted,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (var i = 0; i < labels.length; i++)
                        Expanded(
                          child: Text(
                            labels[i],
                            textAlign: i == 0
                                ? TextAlign.start
                                : i == labels.length - 1
                                ? TextAlign.end
                                : TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: i == step ? palette.accent : palette.textSecondary,
                              fontWeight: i == step ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (stage == OrderStage.paid) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              key: Key('order-cancel-${order.number}'),
              onPressed: YakriButtonHaptics.tap(() {
                if (shop.cancel(order)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('주문을 취소했어요. 결제도 함께 취소돼요.')),
                  );
                }
              }),
              child: const Text('주문 취소'),
            ),
          ],
          if (order.method == Fulfillment.pickup && stage == OrderStage.onTheWay) ...[
            const SizedBox(height: 12),
            Text(
              '약국에서 픽업 번호 ${order.number}를 말씀해 주세요',
              style: TextStyle(color: palette.accent, fontWeight: FontWeight.w700),
            ),
          ],
          if (order.method == Fulfillment.delivery && stage != OrderStage.paid) ...[
            const SizedBox(height: 12),
            Material(
              color: stage == OrderStage.done
                  ? palette.surfaceMuted
                  : palette.accent.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(YakriRadius.md),
              child: InkWell(
                key: Key('order-track-${order.number}'),
                enableFeedback: false,
                borderRadius: BorderRadius.circular(YakriRadius.md),
                onTap: YakriButtonHaptics.tap(
                  () => Navigator.of(context).push(
                    YakriRoute<void>(builder: (_) => DeliveryTrackingScreen(order: order)),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: Text(
                          stage == OrderStage.done ? '✅' : '🛵',
                          style: const TextStyle(fontSize: 20),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          switch (stage) {
                            OrderStage.done => '문 앞에 두고 갔어요',
                            OrderStage.onTheWay =>
                              '약 ${shop.timeline.minutesLeft(order, shop.now)}분 후 도착',
                            _ => '약국에서 포장하고 있어요',
                          },
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '배달 현황 ›',
                        style: TextStyle(color: palette.accent, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}
