import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/data/repositories/shop_catalog.dart';
import 'package:yakri_patient/domain/models/shop.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/shop/shop_controller.dart';
import 'package:yakri_patient/ui/features/shop/views/checkout_screen.dart';
import 'package:yakri_patient/ui/features/shop/widgets/shop_widgets.dart';

/// 상품 상세. 일반의약품은 결제 없이 공식 제품 선택 → 재고 문의로만 이어진다.
class ProductScreen extends StatefulWidget {
  const ProductScreen({
    required this.product,
    required this.onAskMedicine,
    this.preferredPharmacy,
    super.key,
  });

  final ShopProduct product;
  final ValueChanged<String> onAskMedicine;
  final ShopPharmacy? preferredPharmacy;

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  late ShopPharmacy _pharmacy = widget.preferredPharmacy ?? _nearest;
  var _method = Fulfillment.pickup;
  var _quantity = 1;

  static ShopPharmacy get _nearest =>
      (ShopCatalog.pharmacies.toList()..sort((a, b) => a.distanceMeters - b.distanceMeters)).first;

  ShopProduct get _product => widget.product;
  int get _subtotal => _product.price! * _quantity;

  Future<void> _choosePharmacy() async {
    final selected = await showModalBottomSheet<ShopPharmacy>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final palette = context.palette;
        final preferred = widget.preferredPharmacy;
        final list = ShopCatalog.pharmacies.toList()
          ..sort((a, b) {
            if (a.id == preferred?.id) return -1;
            if (b.id == preferred?.id) return 1;
            return a.distanceMeters - b.distanceMeters;
          });
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            children: [
              Text(
                '어느 약국에서 살까요?',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              for (final pharmacy in list)
                ListTile(
                  key: Key('shop-pharmacy-${pharmacy.id}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${pharmacy.id == preferred?.id ? '★ ' : ''}${pharmacy.name}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    [
                      _distance(pharmacy.distanceMeters),
                      '픽업',
                      if (pharmacy.delivery) '배달',
                      if (pharmacy.parcel) '택배',
                    ].join(' · '),
                  ),
                  trailing: pharmacy.id == _pharmacy.id
                      ? Icon(LucideIcons.check, color: palette.accent)
                      : null,
                  onTap: () => Navigator.of(context).pop(pharmacy),
                ),
              const SizedBox(height: 4),
              Text(
                '단골 약국을 먼저, 나머지는 가까운 순으로 보여줘요.',
                style: TextStyle(color: palette.textSecondary, fontSize: 12),
              ),
            ],
          ),
        );
      },
    );
    if (selected == null || !mounted) return;
    setState(() {
      _pharmacy = selected;
      if (!selected.supports(_method)) _method = Fulfillment.pickup;
    });
  }

  Future<void> _addToCart() async {
    final shop = ShopScope.of(context);
    if (shop.addToCart(_product, _pharmacy, _quantity)) {
      shop.cartMethod = _method;
      _toast('장바구니에 담았어요 · ${shop.cartCount}개');
      return;
    }
    final replace = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '다른 약국 상품이\n담겨 있어요',
                style: TextStyle(
                  color: context.palette.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '장바구니에는 한 약국 상품만 담을 수 있어요. '
                '${shop.cartPharmacy?.name ?? ''} 상품을 비우고 새로 담을까요?',
                style: TextStyle(color: context.palette.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('그대로 두기'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      key: const Key('cart-replace-button'),
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('비우고 담기'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (replace != true || !mounted) return;
    shop.replaceCart(_product, _pharmacy, _quantity);
    shop.cartMethod = _method;
    _toast('장바구니를 새로 담았어요 · ${shop.cartCount}개');
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _buyNow() => Navigator.of(context).push(
    YakriRoute<void>(
      builder: (_) => CheckoutScreen(
        lines: [CartLine(product: _product, quantity: _quantity)],
        pharmacy: _pharmacy,
        method: _method,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final purchasable = _product.kind.purchasable;
    final total = purchasable ? _subtotal + _method.feeFor(_subtotal) : 0;
    return Scaffold(
      key: const Key('product-screen'),
      backgroundColor: palette.surface,
      appBar: YakriAppBar(
        context: context,
        backgroundColor: palette.surface,
        title: const SizedBox.shrink(),
        actions: [if (purchasable) const CartButton(), const SizedBox(width: 8)],
      ),
      body: AdaptiveBody(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            ExcludeSemantics(
              child: Container(
                height: 190,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.surfaceMuted,
                  borderRadius: YakriRadius.cardAll,
                ),
                child: Text(_product.emoji, style: const TextStyle(fontSize: 88)),
              ),
            ),
            const SizedBox(height: 20),
            Align(alignment: Alignment.centerLeft, child: KindTag(_product.kind)),
            const SizedBox(height: 8),
            Text(
              _product.name,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 23,
                fontWeight: FontWeight.w800,
                letterSpacing: -.6,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 4),
            Text(_product.summary, style: TextStyle(color: palette.textSecondary, fontSize: 14)),
            if (purchasable) ...[
              const SizedBox(height: 10),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: formatWon(_product.price!),
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextSpan(
                      text: '  ${_pharmacy.name} 판매가',
                      style: TextStyle(color: palette.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (_product.kind == ShopKind.healthFood) ...[
                const SizedBox(height: 14),
                const _Notice('건강기능식품은 질병의 예방·치료를 위한 의약품이 아니에요.'),
              ],
              const SizedBox(height: 24),
              _Heading('구매할 약국', action: '변경', onAction: _choosePharmacy),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: palette.surfaceMuted,
                  borderRadius: BorderRadius.circular(YakriRadius.md),
                ),
                child: Row(
                  children: [
                    Icon(
                      _pharmacy.id == widget.preferredPharmacy?.id
                          ? LucideIcons.star
                          : LucideIcons.store,
                      color: palette.accent,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _pharmacy.name,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${_pharmacy.id == widget.preferredPharmacy?.id ? '단골 약국 · ' : ''}'
                            '${_distance(_pharmacy.distanceMeters)} · ${_pharmacy.hours}',
                            style: TextStyle(color: palette.textSecondary, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const _Heading('받는 방법'),
              const SizedBox(height: 10),
              for (final method in Fulfillment.values) ...[
                FulfillmentOption(
                  method: method,
                  pharmacy: _pharmacy,
                  subtotal: _subtotal,
                  selected: _method == method,
                  onSelected: () => setState(() => _method = method),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(child: _Heading('수량')),
                  QuantityStepper(
                    value: _quantity,
                    onChanged: (value) => setState(() => _quantity = value),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 20),
              const _Notice('일반의약품은 약사 상담 후 약국에서만 살 수 있어요. 앱에서 결제하거나 배달받을 수 없어요.'),
              const SizedBox(height: 20),
              for (final (number, title, body) in const [
                ('1', '공식 제품과 함량 고르기', '같은 성분이라도 제품마다 달라요'),
                ('2', '가까운 약국에 재고 문의', '약국이 직접 있는지 알려줘요'),
                ('3', '약국에서 약사와 상담 후 구매', '복용법은 약사에게 확인하세요'),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: palette.accent.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Text(
                          number,
                          style: TextStyle(color: palette.accent, fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              body,
                              style: TextStyle(color: palette.textSecondary, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: ShopBottomBar(
        children: purchasable
            ? [
                OutlinedButton(
                  key: const Key('add-to-cart-button'),
                  onPressed: YakriButtonHaptics.tap(_addToCart),
                  child: const Text('장바구니'),
                ),
                FilledButton(
                  key: const Key('buy-now-button'),
                  onPressed: YakriButtonHaptics.tap(_buyNow),
                  child: Text('${formatWon(total)} 바로 주문'),
                ),
              ]
            : [
                FilledButton(
                  key: const Key('ask-medicine-button'),
                  onPressed: YakriButtonHaptics.tap(
                    () => widget.onAskMedicine(_product.searchQuery!),
                  ),
                  child: const Text('공식 제품 고르고 재고 문의'),
                ),
              ],
      ),
    );
  }
}

String _distance(int meters) =>
    meters < 1000 ? '${meters}m' : '${(meters / 1000).toStringAsFixed(1)}km';

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            text,
            style: TextStyle(
              color: context.palette.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      if (action != null)
        TextButton(
          key: const Key('change-pharmacy-button'),
          onPressed: YakriButtonHaptics.tap(onAction),
          child: Text(action!),
        ),
    ],
  );
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);
  final String text;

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
          Icon(LucideIcons.info, size: 18, color: palette.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: palette.textSecondary, fontSize: 13, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
