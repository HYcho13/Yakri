import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

/// 서비스 경계 고지 팝업.
///
/// 홈 하단에 상시 노출하던 안내를 대체한다. 사용자가 직접 `이해했습니다`를 체크해야
/// 닫을 수 있어 실제 숙지 여부를 남긴다. 문의 결과 화면의 상시 고지는 그대로 유지하므로
/// `LEGAL_GUARDRAILS.md`의 반복 고지 요건은 흐름 전체에서 계속 충족된다.
class ServiceScopeDialog extends StatefulWidget {
  const ServiceScopeDialog({super.key});

  static const acknowledgeCheckboxKey = Key('service-scope-acknowledge');
  static const confirmButtonKey = Key('service-scope-confirm');

  /// 사용자가 확인을 마치면 `true`를 반환한다. 바깥 탭·뒤로가기로는 닫히지 않는다.
  static Future<bool> show(BuildContext context) async {
    final acknowledged = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const ServiceScopeDialog(),
    );
    return acknowledged ?? false;
  }

  @override
  State<ServiceScopeDialog> createState() => _ServiceScopeDialogState();
}

class _ServiceScopeDialogState extends State<ServiceScopeDialog> {
  bool _acknowledged = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: false,
      child: AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(YakriRadius.lg),
        ),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
        contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
        title: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(LucideIcons.info, size: 22),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                '먼저 확인해 주세요',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'YakRi는 약을 추천하는 서비스가 아니라, 약국 방문 전 확인을 돕는 연결 서비스입니다.',
                style: TextStyle(height: 1.5),
              ),
              const SizedBox(height: 12),
              const Text(
                '약국 응답은 해당 약국이 직접 입력한 내용이며, 시간이 지나면 달라질 수 있습니다. '
                '최종 조제와 대체조제 판단은 원본 처방전과 환자 상태를 확인한 현장 약사에게 있습니다.',
                style: TextStyle(height: 1.5),
              ),
              const SizedBox(height: 20),
              InkWell(
                enableFeedback: false,
                borderRadius: BorderRadius.circular(YakriRadius.md),
                onTap: () => setState(() => _acknowledged = !_acknowledged),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Checkbox(
                        key: ServiceScopeDialog.acknowledgeCheckboxKey,
                        value: _acknowledged,
                        onChanged: (value) => setState(() => _acknowledged = value ?? false),
                      ),
                      const Expanded(
                        child: Text(
                          '이해했습니다',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: ServiceScopeDialog.confirmButtonKey,
              style: FilledButton.styleFrom(
                backgroundColor: context.palette.fillStrong,
                foregroundColor: context.palette.onFillStrong,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(YakriRadius.md),
                ),
                textStyle: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: YakriButtonHaptics.tap(
                _acknowledged ? () => Navigator.of(context).pop(true) : null,
              ),
              child: const Text('확인'),
            ),
          ),
        ],
      ),
    );
  }
}
