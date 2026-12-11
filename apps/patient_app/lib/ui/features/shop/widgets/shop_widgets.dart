import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/domain/models/shop.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/shop/shop_controller.dart';
import 'package:yakri_patient/ui/features/shop/views/cart_screen.dart';

bool _isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

/// 상품 종류 태그 색. 밝은 배경 위 글자는 4.5:1 이상을 지킨다.
(Color background, Color foreground) kindColors(BuildContext context, ShopKind kind) {
  final dark = _isDark(context);
  final base = switch (kind) {
    ShopKind.otc => dark ? const Color(0xFF6AA6FF) : const Color(0xFF1B64DA),
    ShopKind.quasiDrug => dark ? const Color(0xFF3FD0C7) : const Color(0xFF0B7A73),
    ShopKind.healthFood => dark ? const Color(0xFF2FCB76) : const Color(0xFF087A3F),
    ShopKind.dermo => dark ? const Color(0xFF9E9EF7) : const Color(0xFF4545B8),
  };
  return (base.withValues(alpha: dark ? .18 : .12), base);
}

Color categoryTint(BuildContext context, ShopCategory category) {
  final tint = Color(category.tint);
  return _isDark(context) ? context.palette.surfaceMuted : tint;
}

class KindTag extends StatelessWidget {
  const KindTag(this.kind, {super.key});
  final ShopKind kind;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = kindColors(context, kind);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(5)),
      child: Text(
        kind.label,
        style: TextStyle(color: foreground, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class EmojiThumb extends StatelessWidget {
  const EmojiThumb(this.emoji, {this.size = 64, super.key});
  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.palette.surfaceMuted,
        borderRadius: BorderRadius.circular(size * .25),
      ),
      child: Text(emoji, style: TextStyle(fontSize: size * .46)),
    ),
  );
}

/// 카테고리·검색 목록의 상품 한 줄.
class ProductTile extends StatelessWidget {
  const ProductTile({required this.product, required this.onTap, super.key});
  final ShopProduct product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      key: Key('shop-product-${product.id}'),
      enableFeedback: false,
      onTap: YakriButtonHaptics.tap(onTap),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            EmojiThumb(product.emoji),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KindTag(product.kind),
                  const SizedBox(height: 4),
                  Text(
                    product.name,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.summary,
                    style: TextStyle(color: palette.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 3),
                  if (product.kind.purchasable)
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: formatWon(product.price!),
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          TextSpan(
                            text: ' · 미리 결제',
                            style: TextStyle(color: palette.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    )
                  else
                    Text(
                      '약국에 재고 문의 ›',
                      style: TextStyle(
                        color: palette.accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 앱바 오른쪽 장바구니 아이콘. 담긴 개수를 배지로 보여준다.
class CartButton extends StatelessWidget {
  const CartButton({super.key});

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    final count = shop.cartCount;
    return IconButton(
      key: const Key('shop-cart-button'),
      tooltip: count == 0 ? '장바구니' : '장바구니 $count개',
      style: IconButton.styleFrom(backgroundColor: Colors.transparent),
      onPressed: YakriButtonHaptics.tap(
        () => Navigator.of(context).push(YakriRoute<void>(builder: (_) => const CartScreen())),
      ),
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: context.palette.accent,
        textColor: context.palette.onFillStrong,
        label: Text('$count'),
        child: const Icon(LucideIcons.shoppingCart),
      ),
    );
  }
}

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    required this.value,
    required this.onChanged,
    this.label = '수량',
    this.compact = false,
    super.key,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final size = compact ? 34.0 : 40.0;
    Widget button(IconData icon, String tooltip, int next) => SizedBox.square(
      dimension: size,
      child: IconButton(
        tooltip: '$label $tooltip',
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(backgroundColor: Colors.transparent),
        onPressed: next < 1 || next > 9 ? null : YakriButtonHaptics.tap(() => onChanged(next)),
        icon: Icon(icon, size: 18),
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: BorderRadius.circular(YakriRadius.sm + 4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(LucideIcons.minus, '하나 빼기', value - 1),
          SizedBox(
            width: 26,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: palette.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          button(LucideIcons.plus, '하나 더하기', value + 1),
        ],
      ),
    );
  }
}

/// 받는 방법 선택 카드. 약국이 지원하지 않으면 비활성으로 이유를 보여준다.
class FulfillmentOption extends StatelessWidget {
  const FulfillmentOption({
    required this.method,
    required this.pharmacy,
    required this.subtotal,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final Fulfillment method;
  final ShopPharmacy pharmacy;
  final int subtotal;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final available = pharmacy.supports(method);
    final fee = method.feeFor(subtotal);
    return Opacity(
      opacity: available ? 1 : .45,
      child: Semantics(
        selected: selected,
        button: true,
        enabled: available,
        child: Material(
          color: selected ? palette.accent.withValues(alpha: .1) : palette.surfaceMuted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(YakriRadius.md),
            side: BorderSide(color: selected ? palette.accent : Colors.transparent, width: 2),
          ),
          child: InkWell(
            key: Key('fulfillment-${method.name}'),
            enableFeedback: false,
            borderRadius: BorderRadius.circular(YakriRadius.md),
            onTap: available ? YakriButtonHaptics.tap(onSelected) : null,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  ExcludeSemantics(child: Text(method.emoji, style: const TextStyle(fontSize: 22))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          method.label,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          available ? method.description : '이 약국은 ${method.label}을 하지 않아요',
                          style: TextStyle(color: palette.textSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  if (available)
                    Text(
                      fee == 0 ? '무료' : formatWon(fee),
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SummaryRow extends StatelessWidget {
  const SummaryRow(this.label, this.value, {this.total = false, super.key});
  final String label, value;
  final bool total;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final style = TextStyle(
      color: total ? palette.textPrimary : palette.textSecondary,
      fontSize: total ? 18 : 15,
      fontWeight: total ? FontWeight.w800 : FontWeight.w500,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: style),
          const SizedBox(width: 12),
          Expanded(
            child: Text(value, textAlign: TextAlign.end, style: style),
          ),
        ],
      ),
    );
  }
}

/// 흰 카드 섹션. 회색 바탕 화면에서 묶음을 나눈다.
class ShopSection extends StatelessWidget {
  const ShopSection({required this.child, this.title, this.trailing, super.key});
  final String? title;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.surface,
      borderRadius: YakriRadius.cardAll,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title!,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.3,
                        ),
                      ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: 14),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// 화면 하단 고정 버튼 영역.
class ShopBottomBar extends StatelessWidget {
  const ShopBottomBar({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Row(
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const SizedBox(width: 8),
            Expanded(
              flex: index == children.length - 1 && children.length > 1 ? 8 : 5,
              child: child,
            ),
          ],
        ],
      ),
    ),
  );
}
