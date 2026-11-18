import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SavedPharmacy {
  const SavedPharmacy({required this.id, required this.name});
  final String id, name;
}

abstract interface class SavedPharmacyRepository {
  Future<SavedPharmacy?> load();
  Future<void> save(SavedPharmacy pharmacy);
  Future<void> clear();
}

class SharedPreferencesSavedPharmacyRepository implements SavedPharmacyRepository {
  SharedPreferencesSavedPharmacyRepository({
    required this.currentUserId,
    Future<SharedPreferences> Function()? preferences,
  }) : _preferences = preferences ?? SharedPreferences.getInstance;
  final String? Function() currentUserId;
  final Future<SharedPreferences> Function() _preferences;
  String _key(String owner) => 'yakri_saved_pharmacy_v1:$owner';
  @override
  Future<SavedPharmacy?> load() async {
    final owner = currentUserId();
    if (owner == null) return null;
    final preferences = await _preferences();
    if (currentUserId() != owner) return null;
    final raw = preferences.getString(_key(owner));
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw);
      if (data is! Map ||
          data['id'] is! String ||
          data['name'] is! String ||
          (data['id'] as String).isEmpty) {
        return null;
      }
      return SavedPharmacy(id: data['id'] as String, name: data['name'] as String);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> save(SavedPharmacy pharmacy) async {
    final owner = currentUserId();
    if (owner == null) throw const FormatException('로그인 후 약국을 저장해 주세요.');
    final preferences = await _preferences();
    if (currentUserId() != owner) throw const FormatException('계정이 변경됐어요. 다시 확인해 주세요.');
    if (!await preferences.setString(
      _key(owner),
      jsonEncode({'id': pharmacy.id, 'name': pharmacy.name}),
    )) {
      throw const FormatException('약국을 저장하지 못했어요. 다시 시도해 주세요.');
    }
  }

  @override
  Future<void> clear() async {
    final owner = currentUserId();
    if (owner == null) return;
    final preferences = await _preferences();
    if (currentUserId() != owner) return;
    if (!await preferences.remove(_key(owner))) throw const FormatException('저장 약국을 해제하지 못했어요.');
  }
}
