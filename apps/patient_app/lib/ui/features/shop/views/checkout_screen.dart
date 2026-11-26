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
import 'package:yakri_patient/ui/features/shop/views/order_complete_screen.dart';
import 'package:yakri_patient/ui/features/shop/widgets/shop_widgets.dart';

enum _PayMethod {
  card('신용·체크카드', '등록한 카드로 결제'),
  easy('간편결제', '토스페이·카카오페이·네이버페이'),
  account('계좌 간편결제', '내 계좌에서 바로 결제');

  const _PayMethod(this.label, this.description);
  final String label, description;
}

/// 주문서. 결제 대행(PG) 연동 전이라 결제 버튼은 주문만 기록한다.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({
    required this.lines,
    required this.pharmacy,
    required this.method,
    this.fromCart = false,
    super.key,
  });

  final List<CartLine> lines;
  final ShopPharmacy pharmacy;
  final Fulfillment method;
  final bool fromCart;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  var _pay = _PayMethod.easy;

  int get _subtotal => widget.lines.fold(0, (sum, line) => sum + line.total);

  void _placeOrder() {
    final order = ShopScope.of(context).placeOrder(
      lines: widget.lines,
      pharmacy: widget.pharmacy,
      method: widget.method,
      fromCart: widget.fromCart,
    );
    Navigator.of(context).pushAndRemoveUntil(
      YakriRoute<void>(builder: (_) => OrderCompleteScreen(order: order)),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final fee = widget.method.feeFor(_subtotal);
    final total = _subtotal + fee;
    return Scaffold(
      key: const Key('checkout-screen'),
      backgroundColor: palette.canvas,
      appBar: YakriAppBar(context: context, title: const Text('주문서')),
      body: SafeArea(
        top: false,
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              ShopSection(
                title: '주문 상품',
                trailing: Text(
                  widget.pharmacy.name,
                  style: TextStyle(color: palette.textSecondary, fontSize: 13),
                ),
                child: Column(
                  children: [
                    for (final line in widget.lines)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            EmojiThumb(line.product.emoji, size: 52),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    line.product.name,
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${line.quantity}개 · ${formatWon(line.total)}',
                                    style: TextStyle(color: palette.textSecondary, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ShopSection(
                title: '${widget.method.emoji} ${widget.method.label}',
                child: widget.method == Fulfillment.pickup
                    ? _InfoRow(
                        icon: LucideIcons.store,
                        title: widget.pharmacy.name,
                        body:
                            '${widget.pharmacy.address} · ${widget.pharmacy.hours}\n'
                            '약국이 준비를 마치면 알림과 픽업 번호를 보내드려요.',
                      )
                    : const Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _InfoRow(
                            icon: LucideIcons.mapPin,
                            title: '받는 곳을 입력해 주세요',
                            body: '주소 입력은 결제 연동과 함께 붙어요. 지금은 예시 주소로 진행돼요.',
                          ),
                          SizedBox(height: 10),
                          TextField(
                            key: Key('checkout-request-field'),
                            decoration: InputDecoration(hintText: '요청사항 (예: 문 앞에 두고 벨 눌러 주세요)'),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              ShopSection(
                title: '결제 수단',
                child: RadioGroup<_PayMethod>(
                  groupValue: _pay,
                  onChanged: (value) => setState(() => _pay = value ?? _pay),
                  child: Column(
                    children: [
                      for (final method in _PayMethod.values)
                        RadioListTile<_PayMethod>(
                          contentPadding: EdgeInsets.zero,
                          value: method,
                          title: Text(
                            method.label,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(method.description),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ShopSection(
                child: Column(
                  children: [
                    SummaryRow('상품 금액', formatWon(_subtotal)),
                    SummaryRow('${widget.method.label} 비용', fee == 0 ? '무료' : formatWon(fee)),
                    Divider(color: palette.border),
                    SummaryRow('결제 금액', formatWon(total), total: true),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: palette.surfaceMuted,
                  borderRadius: BorderRadius.circular(YakriRadius.md),
                ),
                child: Text(
                  '약국이 준비를 시작하기 전까지는 앱에서 바로 취소할 수 있어요. '
                  '결제 대행사 연동 전이라 실제로 결제되지 않아요.',
                  style: TextStyle(color: palette.textSecondary, fontSize: 13, height: 1.5),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: ShopBottomBar(
        children: [
          FilledButton(
            key: const Key('place-order-button'),
            onPressed: YakriButtonHaptics.tap(_placeOrder),
            child: Text('${formatWon(total)} 결제하기'),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title, body;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: BorderRadius.circular(YakriRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: palette.accent, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: palette.textPrimary, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: TextStyle(color: palette.textSecondary, fontSize: 13, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
