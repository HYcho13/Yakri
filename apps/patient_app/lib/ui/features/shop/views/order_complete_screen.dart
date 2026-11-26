import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/domain/models/shop.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/shop/views/orders_view.dart';
import 'package:yakri_patient/ui/features/shop/widgets/shop_widgets.dart';

class OrderCompleteScreen extends StatelessWidget {
  const OrderCompleteScreen({required this.order, super.key});
  final ShopOrder order;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final next = switch (order.method) {
      Fulfillment.pickup => '준비가 끝나면 픽업 번호로 받아 가세요.',
      Fulfillment.delivery => '준비가 끝나면 바로 배달을 시작해요.',
      Fulfillment.parcel => '준비가 끝나면 택배로 보내드려요.',
    };
    return Scaffold(
      key: const Key('order-complete-screen'),
      backgroundColor: palette.surface,
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 48),
            children: [
              Center(
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(color: palette.fillStrong, shape: BoxShape.circle),
                  child: Icon(LucideIcons.check, color: palette.onFillStrong, size: 38),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                '결제를 마쳤어요',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${order.pharmacy.name}이 주문을 확인하고 있어요.\n$next',
                textAlign: TextAlign.center,
                style: TextStyle(color: palette.textSecondary, height: 1.5),
              ),
              if (order.method == Fulfillment.pickup) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: palette.surfaceMuted,
                    borderRadius: YakriRadius.cardAll,
                  ),
                  child: Column(
                    children: [
                      Text('픽업 번호', style: TextStyle(color: palette.textSecondary)),
                      Text(
                        '${order.number}',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.surfaceMuted,
                  borderRadius: YakriRadius.cardAll,
                ),
                child: Column(
                  children: [
                    SummaryRow('주문 상품', order.label),
                    SummaryRow('약국', order.pharmacy.name),
                    SummaryRow('받는 방법', order.method.label),
                    Divider(color: palette.border),
                    SummaryRow('결제 금액', formatWon(order.total), total: true),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                key: const Key('order-status-button'),
                onPressed: YakriButtonHaptics.tap(
                  () => Navigator.of(context).pushReplacement(
                    YakriRoute<void>(builder: (_) => const OrdersScreen()),
                  ),
                ),
                child: const Text('주문 상태 보기'),
              ),
              TextButton(
                onPressed: YakriButtonHaptics.tap(() => Navigator.of(context).pop()),
                child: const Text('홈으로'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
