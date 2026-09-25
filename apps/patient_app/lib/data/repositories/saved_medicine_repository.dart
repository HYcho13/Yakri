import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakri_patient/domain/models/saved_medicine.dart';

abstract interface class SavedMedicineRepository {
  Future<List<SavedMedicine>> fetchAll();

  Future<void> saveAll(List<SavedMedicine> medicines);
}

class SharedPreferencesSavedMedicineRepository implements SavedMedicineRepository {
  static const _storageKey = 'yakri.saved_medicines.v1';

  @override
  Future<List<SavedMedicine>> fetchAll() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return [
        for (final item in decoded) SavedMedicine.fromJson((item as Map).cast<String, Object?>()),
      ];
    } on Object {
      return const [];
    }
  }

  @override
  Future<void> saveAll(List<SavedMedicine> medicines) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode([for (final medicine in medicines) medicine.toJson()]),
    );
  }
}
