import 'package:shared_preferences/shared_preferences.dart';

/// 서비스 경계 고지("최종 판단은 현장 약사")를 사용자가 직접 확인했는지 기록한다.
///
/// 고지 문구가 바뀌면 키의 버전을 올려 다시 확인받는다.
abstract interface class ServiceScopeRepository {
  Future<bool> isAcknowledged();

  Future<void> markAcknowledged();
}

class SharedPreferencesServiceScopeRepository implements ServiceScopeRepository {
  SharedPreferencesServiceScopeRepository({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _acknowledgedKey = 'yakri.serviceScope.v1.acknowledged';

  final SharedPreferencesAsync _preferences;

  @override
  Future<bool> isAcknowledged() async => await _preferences.getBool(_acknowledgedKey) ?? false;

  @override
  Future<void> markAcknowledged() => _preferences.setBool(_acknowledgedKey, true);
}

/// 테스트와 고지를 띄우지 않아야 하는 경로에서 쓰는 메모리 구현.
class InMemoryServiceScopeRepository implements ServiceScopeRepository {
  InMemoryServiceScopeRepository({this.acknowledged = false});

  bool acknowledged;

  @override
  Future<bool> isAcknowledged() async => acknowledged;

  @override
  Future<void> markAcknowledged() async => acknowledged = true;
}
