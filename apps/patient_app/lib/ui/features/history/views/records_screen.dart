import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/features/history/views/inquiry_history_screen.dart';
import 'package:yakri_patient/ui/features/shop/shop_controller.dart';
import 'package:yakri_patient/ui/features/shop/views/orders_view.dart';

enum RecordsTab { inquiries, orders }

/// 하단 "내역" 탭. 약국 문의 기록과 상품 주문을 한 화면에서 나눠 본다.
class RecordsScreen extends StatefulWidget {
  const RecordsScreen({
    this.historyRepository,
    this.onRepeat,
    this.initialTab = RecordsTab.inquiries,
    super.key,
  });

  /// 없으면(둘러보기·서버 미연결) 문의 탭에 안내만 보여준다.
  final InquiryHistoryRepository? historyRepository;
  final ValueChanged<InquiryHistoryEntry>? onRepeat;
  final RecordsTab initialTab;

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  late RecordsTab _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shop = ShopScope.maybeOf(context);
    final ordersInProgress = shop?.hasActiveOrder ?? false;
    final history = widget.historyRepository;
    return Scaffold(
      key: const Key('records-screen'),
      backgroundColor: palette.surface,
      appBar: YakriAppBar(
        context: context,
        backgroundColor: context.palette.surface,
        title: const Text('내역'),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            AdaptiveBody(
              child: Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 10),
                child: _Segments(
                  selected: _tab,
                  ordersBadge: ordersInProgress,
                  onChanged: (tab) => setState(() => _tab = tab),
                ),
              ),
            ),
            Expanded(
              child: switch (_tab) {
                RecordsTab.inquiries when history != null => InquiryHistoryScreen(
                  repository: history,
                  onRepeat: widget.onRepeat,
                  embedded: true,
                ),
                RecordsTab.inquiries => AdaptiveBody(
                  child: ListView(
                    children: [
                      const SizedBox(height: 90),
                      Icon(LucideIcons.history, size: 52, color: palette.textSecondary),
                      const SizedBox(height: 16),
                      Text(
                        '문의 기록이 없어요',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '로그인하고 약국에 문의하면 여기에 남아요.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: palette.textSecondary),
                      ),
                    ],
                  ),
                ),
                RecordsTab.orders when shop != null => const AdaptiveBody(child: OrdersList()),
                RecordsTab.orders => const SizedBox.shrink(),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Segments extends StatelessWidget {
  const _Segments({required this.selected, required this.onChanged, required this.ordersBadge});
  final RecordsTab selected;
  final ValueChanged<RecordsTab> onChanged;
  final bool ordersBadge;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: BorderRadius.circular(YakriRadius.md - 2),
      ),
      child: Row(
        children: [
          for (final (tab, label) in const [
            (RecordsTab.inquiries, '문의'),
            (RecordsTab.orders, '주문'),
          ])
            Expanded(
              child: Semantics(
                selected: tab == selected,
                button: true,
                child: Material(
                  color: tab == selected ? palette.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(YakriRadius.md - 5),
                  child: InkWell(
                    key: Key('records-tab-${tab.name}'),
                    enableFeedback: false,
                    borderRadius: BorderRadius.circular(YakriRadius.md - 5),
                    onTap: YakriButtonHaptics.tap(() => onChanged(tab)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        tab == RecordsTab.orders && ordersBadge ? '$label •' : label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: tab == selected ? palette.accent : palette.textSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
