/// Whether native Kakao map initialization succeeded for this app process.
abstract final class KakaoMapAvailability {
  static bool ready = false;

  static bool useNative({required bool failed, required bool hasTileOverride}) =>
      ready && !failed && !hasTileOverride;
}
