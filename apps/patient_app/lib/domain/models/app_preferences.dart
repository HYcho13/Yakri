import 'package:flutter/material.dart';

/// 설정 → 화면의 글자 크기 단계. 기기 글자 크기 위에 곱해서 적용한다.
enum TextSizeStep {
  small(.9, '작게'),
  normal(1, '기본'),
  large(1.15, '크게'),
  extraLarge(1.3, '아주 크게');

  const TextSizeStep(this.scale, this.label);
  final double scale;
  final String label;
}

/// 알림 종류. 혜택·이벤트는 광고성 정보라 기본으로 꺼 두고 별도 동의를 받는다.
enum NotificationKind {
  inquiry('문의 응답', '약국 응답 도착·응답 만료 30분 전'),
  order('주문·배달', '결제·준비·픽업 대기·배달 상태'),
  pharmacy('단골 약국 소식', '휴무·영업시간 변경·입고 소식'),
  marketing('혜택·이벤트 (선택)', '광고성 정보 · 별도 동의가 필요해요');

  const NotificationKind(this.label, this.description);
  final String label, description;
}

class ChannelSetting {
  const ChannelSetting({required this.inApp, required this.push});
  final bool inApp, push;

  ChannelSetting copyWith({bool? inApp, bool? push}) =>
      ChannelSetting(inApp: inApp ?? this.inApp, push: push ?? this.push);
}

class AppPreferences {
  const AppPreferences({
    this.themeMode = ThemeMode.system,
    this.textSize = TextSizeStep.normal,
    this.reduceMotion = false,
    this.channels = defaultChannels,
    this.quietMarketingAtNight = true,
    this.marketingConsentAt,
  });

  static const defaultChannels = {
    NotificationKind.inquiry: ChannelSetting(inApp: true, push: true),
    NotificationKind.order: ChannelSetting(inApp: true, push: true),
    NotificationKind.pharmacy: ChannelSetting(inApp: true, push: false),
    NotificationKind.marketing: ChannelSetting(inApp: false, push: false),
  };

  final ThemeMode themeMode;
  final TextSizeStep textSize;
  final bool reduceMotion;
  final Map<NotificationKind, ChannelSetting> channels;

  /// 21시~다음 날 8시에는 광고성 푸시를 보내지 않는다(정보통신망법 야간 별도 동의).
  final bool quietMarketingAtNight;

  /// 혜택·이벤트 수신에 동의한 시각. 끄면 지운다.
  final DateTime? marketingConsentAt;

  ChannelSetting channel(NotificationKind kind) => channels[kind] ?? defaultChannels[kind]!;

  int get enabledKinds =>
      NotificationKind.values.where((kind) => channel(kind).inApp || channel(kind).push).length;

  AppPreferences copyWith({
    ThemeMode? themeMode,
    TextSizeStep? textSize,
    bool? reduceMotion,
    Map<NotificationKind, ChannelSetting>? channels,
    bool? quietMarketingAtNight,
    DateTime? marketingConsentAt,
    bool clearMarketingConsent = false,
  }) => AppPreferences(
    themeMode: themeMode ?? this.themeMode,
    textSize: textSize ?? this.textSize,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    channels: channels ?? this.channels,
    quietMarketingAtNight: quietMarketingAtNight ?? this.quietMarketingAtNight,
    marketingConsentAt: clearMarketingConsent
        ? null
        : marketingConsentAt ?? this.marketingConsentAt,
  );

  Map<String, Object?> toJson() => {
    'theme': themeMode.name,
    'textSize': textSize.name,
    'reduceMotion': reduceMotion,
    'quietMarketingAtNight': quietMarketingAtNight,
    'marketingConsentAt': marketingConsentAt?.toIso8601String(),
    'channels': {
      for (final kind in NotificationKind.values)
        kind.name: {'inApp': channel(kind).inApp, 'push': channel(kind).push},
    },
  };

  /// 저장값이 깨졌거나 예전 형식이어도 앱이 멈추지 않도록 항목마다 기본값으로 돌아간다.
  factory AppPreferences.fromJson(Object? data) {
    if (data is! Map) return const AppPreferences();
    T pick<T extends Enum>(List<T> values, Object? name, T fallback) =>
        values.where((value) => value.name == name).firstOrNull ?? fallback;
    final rawChannels = data['channels'];
    return AppPreferences(
      themeMode: pick(ThemeMode.values, data['theme'], ThemeMode.system),
      textSize: pick(TextSizeStep.values, data['textSize'], TextSizeStep.normal),
      reduceMotion: data['reduceMotion'] == true,
      quietMarketingAtNight: data['quietMarketingAtNight'] != false,
      marketingConsentAt: DateTime.tryParse('${data['marketingConsentAt']}'),
      channels: {
        for (final kind in NotificationKind.values)
          kind: switch (rawChannels is Map ? rawChannels[kind.name] : null) {
            {'inApp': final bool inApp, 'push': final bool push} => ChannelSetting(
              inApp: inApp,
              push: push,
            ),
            _ => defaultChannels[kind]!,
          },
      },
    );
  }
}
