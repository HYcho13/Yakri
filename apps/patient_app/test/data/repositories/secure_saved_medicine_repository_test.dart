import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/saved_medicine_repository.dart';
import 'package:yakri_patient/domain/models/saved_medicine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('secure device lists are isolated by account and removed when cleared', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const first = SecureSavedMedicineRepository(userId: 'first');
    const second = SecureSavedMedicineRepository(userId: 'second');

    await first.saveAll(const [SavedMedicine(id: 'one', displayName: '첫 계정 약')]);
    expect((await first.fetchAll()).single.displayName, '첫 계정 약');
    expect(await second.fetchAll(), isEmpty);

    await first.saveAll(const []);
    expect(await first.fetchAll(), isEmpty);
  });
}
