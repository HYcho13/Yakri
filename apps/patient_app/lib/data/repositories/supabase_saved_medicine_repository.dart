import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/data/repositories/saved_medicine_repository.dart';
import 'package:yakri_patient/domain/models/saved_medicine.dart';

class SupabaseSavedMedicineRepository implements MedicationSyncRepository {
  SupabaseSavedMedicineRepository(this._client);

  static const consentVersion = '2026-09-25-v1';
  final SupabaseClient _client;
  String? _lastUserId;

  String _userId() {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('로그인 후 복용약 목록을 확인해 주세요.');
    _lastUserId = id;
    return id;
  }

  SecureSavedMedicineRepository _deviceList(String userId) =>
      SecureSavedMedicineRepository(userId: userId);

  @override
  Future<bool> isSyncEnabled() async {
    final userId = _userId();
    final row = await _client
        .from('medication_sync_consents')
        .select('user_id')
        .eq('user_id', userId)
        .maybeSingle();
    return row != null;
  }

  @override
  Future<List<SavedMedicine>> fetchAll() async {
    final userId = _userId();
    if (!await isSyncEnabled()) return _deviceList(userId).fetchAll();
    final rows = await _client
        .from('saved_medicines')
        .select('id, display_name, strength, dosage_form')
        .eq('user_id', userId)
        .order('created_at');
    final medicines = [
      for (final row in rows)
        SavedMedicine(
          id: row['id'] as String,
          displayName: row['display_name'] as String,
          strength: row['strength'] as String?,
          dosageForm: row['dosage_form'] as String?,
        ),
    ];
    await _deviceList(userId).saveAll(medicines);
    return medicines;
  }

  @override
  Future<void> saveAll(List<SavedMedicine> medicines) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      if (medicines.isEmpty && _lastUserId != null) {
        await _deviceList(_lastUserId!).saveAll(const []);
        return;
      }
      throw StateError('로그인 후 복용약 목록을 저장해 주세요.');
    }
    _lastUserId = userId;
    if (await isSyncEnabled()) {
      await _client.rpc<void>(
        'replace_own_saved_medicines',
        params: {
          'items': [
            for (final medicine in medicines)
              {
                'id': medicine.id,
                'display_name': medicine.displayName,
                'strength': medicine.strength,
                'dosage_form': medicine.dosageForm,
              },
          ],
        },
      );
    }
    await _deviceList(userId).saveAll(medicines);
  }

  @override
  Future<List<SavedMedicine>> previewLegacyMedicines() =>
      const SharedPreferencesSavedMedicineRepository().fetchAll();

  @override
  Future<void> importLegacyMedicines() async {
    final legacy = await previewLegacyMedicines();
    if (legacy.isEmpty) return;
    final current = await fetchAll();
    final merged = <String, SavedMedicine>{
      for (final medicine in current) medicine.id: medicine,
      for (final medicine in legacy) medicine.id: medicine,
    }.values.toList();
    await saveAll(merged);
    await const SharedPreferencesSavedMedicineRepository().saveAll(const []);
  }

  @override
  Future<void> enableSync({bool importLegacy = false}) async {
    final userId = _userId();
    final deviceMedicines = await _deviceList(userId).fetchAll();
    final legacyMedicines = importLegacy ? await previewLegacyMedicines() : <SavedMedicine>[];
    final alreadyEnabled = await isSyncEnabled();
    if (!alreadyEnabled) {
      await _client.from('medication_sync_consents').insert({
        'user_id': userId,
        'consent_version': consentVersion,
      });
    }
    try {
      final cloudMedicines = alreadyEnabled ? await fetchAll() : <SavedMedicine>[];
      final merged = <String, SavedMedicine>{
        for (final medicine in cloudMedicines) medicine.id: medicine,
        for (final medicine in deviceMedicines) medicine.id: medicine,
        for (final medicine in legacyMedicines) medicine.id: medicine,
      }.values.toList();
      await saveAll(merged);
      if (importLegacy) {
        await const SharedPreferencesSavedMedicineRepository().saveAll(const []);
      }
    } catch (_) {
      if (!alreadyEnabled) {
        await _client.from('medication_sync_consents').delete().eq('user_id', userId);
      }
      rethrow;
    }
  }

  @override
  Future<void> disableSync() async {
    final userId = _userId();
    if (!await isSyncEnabled()) return;
    final medicines = await fetchAll();
    await _deviceList(userId).saveAll(medicines);
    await _client.from('medication_sync_consents').delete().eq('user_id', userId);
  }
}
