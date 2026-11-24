import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_auth_style.dart';
import 'package:yakri_patient/l10n/app_localizations.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_mark.dart';

/// 앱 아이콘(파란 둥근 사각형 + 흰 심볼)과 언어별 앱 이름. 로그인 제목 등에서 함께 쓴다.
class YakriBrandLockup extends StatelessWidget {
  const YakriBrandLockup({super.key, this.compact = false, this.hero = false, this.iconKey});
  final bool compact;
  final bool hero;
  final Key? iconKey;

  static String appNameOf(BuildContext context) =>
      (AppLocalizations.of(context) ??
              lookupAppLocalizations(
                Locale(Localizations.localeOf(context).languageCode == 'ko' ? 'ko' : 'en'),
              ))
          .appName;

  @override
  Widget build(BuildContext context) {
    final size = hero
        ? YakriAuthStyle.heroSymbolSize
        : compact
        ? 28.0
        : 36.0;
    if (hero) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          YakriAppIcon(key: iconKey, size: size),
          const SizedBox(height: YakriAuthStyle.heroNameGap),
          Text(
            appNameOf(context),
            key: const Key('auth-brand-name'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.palette.textPrimary,
              fontSize: YakriAuthStyle.heroNameSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.4,
              height: 1.2,
            ),
          ),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        YakriAppIcon(key: iconKey, size: size),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            appNameOf(context),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.palette.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -.3,
            ),
          ),
        ),
      ],
    );
  }
}
