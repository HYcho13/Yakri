import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/domain/models/app_preferences.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/preferences/app_preferences_controller.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_mark.dart';

/// 설정 → 알림. 종류마다 인앱(앱 사용 중 화면 위)과 푸시(앱 밖 휴대폰 알림)를 따로 켠다.
class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  Future<void> _run(BuildContext context, Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('설정을 저장하지 못했어요. 다시 시도해 주세요.')),
        );
      }
    }
  }

  void _preview(BuildContext context, AppPreferencesController controller) {
    final kind = NotificationKind.values.where((kind) => controller.showsInApp(kind)).firstOrNull;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            kind == null
                ? '인앱 알림이 모두 꺼져 있어요. 알림 목록에만 남아요.'
                : '알림 미리보기 · ${kind.label} 알림은 앱을 쓰는 중에 이렇게 보여요',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final controller = AppPreferencesScope.maybeOf(context);
    final prefs = controller?.preferences ?? const AppPreferences();
    final header = TextStyle(
      color: palette.textSecondary,
      fontSize: 12,
      fontWeight: FontWeight.w700,
    );
    return Scaffold(
      key: const Key('notification-settings-screen'),
      backgroundColor: palette.canvas,
      appBar: YakriAppBar(context: context, title: const Text('알림')),
      body: SafeArea(
        top: false,
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              YakriSectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text('종류', style: header)),
                        SizedBox(
                          width: 64,
                          child: Text('인앱', textAlign: TextAlign.center, style: header),
                        ),
                        SizedBox(
                          width: 64,
                          child: Text('푸시', textAlign: TextAlign.center, style: header),
                        ),
                      ],
                    ),
                    for (final kind in NotificationKind.values) ...[
                      Divider(height: 20, color: palette.border),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  kind.label,
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  kind.description,
                                  style: TextStyle(color: palette.textSecondary, fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                          for (final push in [false, true])
                            SizedBox(
                              width: 64,
                              child: Switch(
                                key: Key('notification-${kind.name}-${push ? 'push' : 'in-app'}'),
                                value: push ? prefs.channel(kind).push : prefs.channel(kind).inApp,
                                onChanged: controller == null
                                    ? null
                                    : (value) => _run(
                                        context,
                                        () => push
                                            ? controller.setChannel(kind, push: value)
                                            : controller.setChannel(kind, inApp: value),
                                      ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (prefs.marketingConsentAt case final consentAt?) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    '혜택·이벤트 수신 동의 ${consentAt.year}. ${consentAt.month}. ${consentAt.day}. · 언제든 끌 수 있어요',
                    style: TextStyle(color: palette.textSecondary, fontSize: 12),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              YakriSectionCard(
                child: Material(
                  type: MaterialType.transparency,
                  child: SwitchListTile(
                    key: const Key('quiet-marketing-switch'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      '야간 광고성 알림 끄기',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text('21시~다음 날 8시에는 혜택·이벤트 푸시를 보내지 않아요'),
                    value: prefs.quietMarketingAtNight,
                    onChanged: controller == null
                        ? null
                        : (value) => _run(
                            context,
                            () => controller.update(prefs.copyWith(quietMarketingAtNight: value)),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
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
                        '인앱은 앱을 쓰는 중에 화면 아래로, 푸시는 앱을 닫았을 때 휴대폰 알림으로 받아요. '
                        '환자용 푸시 발송은 서버 연동 후 이 설정대로 보내요.',
                        style: TextStyle(color: palette.textSecondary, fontSize: 13, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                key: const Key('notification-preview-button'),
                onPressed: controller == null
                    ? null
                    : YakriButtonHaptics.tap(() => _preview(context, controller)),
                child: const Text('알림 미리 받아보기'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
