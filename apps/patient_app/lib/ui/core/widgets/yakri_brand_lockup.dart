import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_auth_style.dart';
import 'package:yakri_patient/l10n/app_localizations.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

/// Theme-aware app icon and locale-aware name shared by authentication headings.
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
          Image.asset(
            Theme.of(context).brightness == Brightness.dark
                ? 'assets/images/app_icon_dark.png'
                : 'assets/images/app_icon_light.png',
            key: iconKey,
            excludeFromSemantics: true,
            cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
            width: size,
            height: size,
            filterQuality: FilterQuality.high,
          ),
          const SizedBox(height: YakriAuthStyle.heroNameGap),
          Text(
            appNameOf(context),
            key: const Key('auth-brand-name'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.palette.textPrimary,
              fontFamily: YakriAuthStyle.heroNameFont,
              fontSize: YakriAuthStyle.heroNameSize,
              fontWeight: FontWeight.w400,
              height: 1.2,
            ),
          ),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(YakriRadius.md),
          child: Image.asset(
            Theme.of(context).brightness == Brightness.dark
                ? 'assets/images/app_icon_dark.png'
                : 'assets/images/app_icon_light.png',
            key: iconKey,
            excludeFromSemantics: true,
            cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
            width: size,
            height: size,
            filterQuality: FilterQuality.high,
          ),
        ),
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
