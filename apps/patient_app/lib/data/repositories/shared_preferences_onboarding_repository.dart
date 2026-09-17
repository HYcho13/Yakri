import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakri_patient/data/repositories/onboarding_repository.dart';

class SharedPreferencesOnboardingRepository implements OnboardingRepository {
  SharedPreferencesOnboardingRepository({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _completedKey = 'yakri.onboarding.v1.completed';

  final SharedPreferencesAsync _preferences;

  @override
  Future<bool> isCompleted() async => await _preferences.getBool(_completedKey) ?? false;

  @override
  Future<void> markCompleted() => _preferences.setBool(_completedKey, true);
}
