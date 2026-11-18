import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakri_patient/data/repositories/saved_pharmacy_repository.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('saved selection survives repository recreation and is isolated by account', () async {
    String? owner = 'a';
    final repo = SharedPreferencesSavedPharmacyRepository(currentUserId: () => owner);
    await repo.save(const SavedPharmacy(id: 'p1', name: '첫 약국'));
    final reopened = SharedPreferencesSavedPharmacyRepository(currentUserId: () => owner);
    expect((await reopened.load())?.id, 'p1');
    owner = 'b';
    expect(await repo.load(), isNull);
    await repo.save(const SavedPharmacy(id: 'p2', name: '두번째 약국'));
    owner = 'a';
    expect((await repo.load())?.id, 'p1');
    final prefs = await SharedPreferences.getInstance();
    final value = jsonDecode(prefs.getString('yakri_saved_pharmacy_v1:a')!) as Map;
    expect(value.keys.toSet(), {'id', 'name'});
    await repo.clear();
    expect(await repo.load(), isNull);
    owner = 'b';
    expect((await repo.load())?.id, 'p2');
  });
  test('signed-out saving is rejected and corrupted preference is recoverable', () async {
    String? owner;
    final repo = SharedPreferencesSavedPharmacyRepository(currentUserId: () => owner);
    expect(await repo.load(), isNull);
    await expectLater(repo.save(const SavedPharmacy(id: 'p', name: '약국')), throwsFormatException);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('yakri_saved_pharmacy_v1:a', 'invalid-json');
    owner = 'a';
    expect(await repo.load(), isNull);
    await repo.save(const SavedPharmacy(id: 'p', name: '약국'));
    expect((await repo.load())?.id, 'p');
  });
}
