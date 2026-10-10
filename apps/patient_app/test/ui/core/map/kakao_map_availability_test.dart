import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/map/kakao_map_availability.dart';

void main() {
  tearDown(() => KakaoMapAvailability.ready = false);

  test('native map is used only after initialization', () {
    expect(
      KakaoMapAvailability.useNative(failed: false, hasTileOverride: false),
      isFalse,
    );
    KakaoMapAvailability.ready = true;
    expect(
      KakaoMapAvailability.useNative(failed: false, hasTileOverride: false),
      isTrue,
    );
  });

  test('native failure or test tile override keeps the fallback map', () {
    KakaoMapAvailability.ready = true;
    expect(
      KakaoMapAvailability.useNative(failed: true, hasTileOverride: false),
      isFalse,
    );
    expect(
      KakaoMapAvailability.useNative(failed: false, hasTileOverride: true),
      isFalse,
    );
  });
}
