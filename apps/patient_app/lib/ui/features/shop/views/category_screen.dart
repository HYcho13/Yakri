import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/shop_catalog.dart';
import 'package:yakri_patient/domain/models/shop.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/shop/views/product_screen.dart';
import 'package:yakri_patient/ui/features/shop/widgets/shop_widgets.dart';

/// 상황별 카테고리 목록. [pharmacy]를 주면 그 약국의 픽업 상품만 보여준다.
///
/// 의약품과 결제 가능한 상품을 나눠 보여주고, 정렬은 가나다순만 쓴다.
class CategoryScreen extends StatefulWidget {
  const CategoryScreen({
    required this.onAskMedicine,
    this.initialCategoryId,
    this.pharmacy,
    this.preferredPharmacy,
    super.key,
  });

  final String? initialCategoryId;
  final ShopPharmacy? pharmacy;
  final ShopPharmacy? preferredPharmacy;
  final ValueChanged<String> onAskMedicine;

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  late String _categoryId = widget.initialCategoryId ?? ShopCatalog.categories.first.id;

  ShopCategory get _category =>
      ShopCatalog.categories.firstWhere((category) => category.id == _categoryId);

  void _open(ShopProduct product) => Navigator.of(context).push(
    YakriRoute<void>(
      builder: (_) => ProductScreen(
        product: product,
        onAskMedicine: widget.onAskMedicine,
        preferredPharmacy: widget.pharmacy ?? widget.preferredPharmacy,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shopMode = widget.pharmacy != null;
    final products = shopMode ? ShopCatalog.purchasable() : ShopCatalog.inCategory(_categoryId);
    final medicines = products.where((product) => !product.kind.purchasable).toList();
    final goods = products.where((product) => product.kind.purchasable).toList();

    Widget group(String title, String caption, List<ShopProduct> items) => Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Text(caption, style: TextStyle(color: palette.textSecondary, fontSize: 12)),
            ],
          ),
          for (final (index, product) in items.indexed) ...[
            if (index > 0) Divider(height: 1, color: palette.border),
            ProductTile(product: product, onTap: () => _open(product)),
          ],
        ],
      ),
    );

    return Scaffold(
      key: const Key('category-screen'),
      backgroundColor: palette.surface,
      appBar: YakriAppBar(
        context: context,
        backgroundColor: palette.surface,
        title: Text(shopMode ? '픽업 상품' : '상황별로 찾아보기'),
        actions: const [CartButton(), SizedBox(width: 8)],
      ),
      body: SafeArea(
        top: false,
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              if (!shopMode)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      for (final category in ShopCatalog.categories) ...[
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            key: Key('category-chip-${category.id}'),
                            label: Text('${category.emoji} ${category.name}'),
                            selected: category.id == _categoryId,
                            onSelected: (_) => YakriButtonHaptics.tap(
                              () => setState(() => _categoryId = category.id),
                            )?.call(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 60,
                      height: 60,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: shopMode ? palette.surfaceMuted : categoryTint(context, _category),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        shopMode ? '⭐' : _category.emoji,
                        style: const TextStyle(fontSize: 30),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shopMode ? widget.pharmacy!.name : _category.name,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.6,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          shopMode ? '미리 결제하고 픽업·배달·택배로 받아요' : _category.description,
                          style: TextStyle(color: palette.textSecondary, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (medicines.isNotEmpty) group('약사에게 문의하는 의약품', '결제·배달 불가', medicines),
              if (goods.isNotEmpty) group('미리 결제하고 받는 상품', '픽업·배달·택배', goods),
              const SizedBox(height: 12),
              Text(
                '가나다순으로 보여줘요. 광고나 판매량 순위는 없어요. 의약품 선택과 복용은 약사와 상담해 주세요.',
                style: TextStyle(color: palette.textSecondary, fontSize: 12, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
