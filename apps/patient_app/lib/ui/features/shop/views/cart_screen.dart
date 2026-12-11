import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/domain/models/shop.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/shop/shop_controller.dart';
import 'package:yakri_patient/ui/features/shop/views/checkout_screen.dart';
import 'package:yakri_patient/ui/features/shop/widgets/shop_widgets.dart';

/// 한 약국 상품만 담는 장바구니.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  Fulfillment? _chosen;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shop = ShopScope.of(context);
    final pharmacy = shop.cartPharmacy;
    final lines = shop.cart;
    var selectedMethod = _chosen ?? shop.cartMethod;
    if (pharmacy != null && !pharmacy.supports(selectedMethod)) selectedMethod = Fulfillment.pickup;
    final subtotal = shop.cartSubtotal;
    final fee = selectedMethod.feeFor(subtotal);

    return Scaffold(
      key: const Key('cart-screen'),
      backgroundColor: palette.canvas,
      appBar: YakriAppBar(context: context, title: const Text('장바구니')),
      body: SafeArea(
        top: false,
        child: AdaptiveBody(
          child: lines.isEmpty || pharmacy == null
              ? ListView(
                  children: [
                    const SizedBox(height: 90),
                    Icon(LucideIcons.shoppingCart, size: 52, color: palette.textSecondary),
                    const SizedBox(height: 16),
                    Text(
                      '장바구니가 비어 있어요',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '홈의 상황별 상품에서 담아 한 번에 받아 보세요.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: palette.textSecondary),
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    ShopSection(
                      title: pharmacy.name,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '한 약국 상품만 함께 담을 수 있어요',
                            style: TextStyle(color: palette.textSecondary, fontSize: 13),
                          ),
                          for (final line in lines)
                            Padding(
                              padding: const EdgeInsets.only(top: 14),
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
                                          formatWon(line.total),
                                          style: TextStyle(
                                            color: palette.textPrimary,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  QuantityStepper(
                                    compact: true,
                                    label: line.product.name,
                                    value: line.quantity,
                                    onChanged: (value) =>
                                        shop.changeQuantity(line.product.id, value - line.quantity),
                                  ),
                                  IconButton(
                                    key: Key('cart-remove-${line.product.id}'),
                                    tooltip: '${line.product.name} 빼기',
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.transparent,
                                    ),
                                    onPressed: YakriButtonHaptics.tap(
                                      () => shop.removeFromCart(line.product.id),
                                    ),
                                    icon: Icon(
                                      LucideIcons.x,
                                      size: 18,
                                      color: palette.textSecondary,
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
                      title: '받는 방법',
                      child: Column(
                        children: [
                          for (final method in Fulfillment.values) ...[
                            FulfillmentOption(
                              method: method,
                              pharmacy: pharmacy,
                              subtotal: subtotal,
                              selected: selectedMethod == method,
                              onSelected: () => setState(() => _chosen = method),
                            ),
                            const SizedBox(height: 10),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    ShopSection(
                      child: Column(
                        children: [
                          SummaryRow('상품 금액', formatWon(subtotal)),
                          SummaryRow(
                            '${selectedMethod.label} 비용',
                            fee == 0 ? '무료' : formatWon(fee),
                          ),
                          Divider(color: palette.border),
                          SummaryRow('결제 예정 금액', formatWon(subtotal + fee), total: true),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
      bottomNavigationBar: lines.isEmpty || pharmacy == null
          ? null
          : ShopBottomBar(
              children: [
                FilledButton(
                  key: const Key('cart-checkout-button'),
                  onPressed: YakriButtonHaptics.tap(
                    () => Navigator.of(context).push(
                      YakriRoute<void>(
                        builder: (_) => CheckoutScreen(
                          lines: lines,
                          pharmacy: pharmacy,
                          method: selectedMethod,
                          fromCart: true,
                        ),
                      ),
                    ),
                  ),
                  child: Text('${formatWon(subtotal + fee)} 주문하기'),
                ),
              ],
            ),
    );
  }
}
