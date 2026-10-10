import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakri_patient/domain/models/saved_medicine.dart';

abstract interface class SavedMedicineRepository {
  Future<List<SavedMedicine>> fetchAll();

  Future<void> saveAll(List<SavedMedicine> medicines);
}

abstract interface class MedicationSyncRepository implements SavedMedicineRepository {
  Future<bool> isSyncEnabled();

  Future<List<SavedMedicine>> previewLegacyMedicines();

  Future<void> importLegacyMedicines();

  Future<void> enableSync({bool importLegacy = false});

  Future<void> disableSync();
}

class SharedPreferencesSavedMedicineRepository implements SavedMedicineRepository {
  const SharedPreferencesSavedMedicineRepository({this.userId});

  static const _storageKey = 'yakri.saved_medicines.v1';
  final String? userId;

  String get storageKey => userId == null ? _storageKey : '$_storageKey.$userId';

  @override
  Future<List<SavedMedicine>> fetchAll() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(storageKey);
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
      storageKey,
      jsonEncode([for (final medicine in medicines) medicine.toJson()]),
    );
  }
}

class SecureSavedMedicineRepository implements SavedMedicineRepository {
  const SecureSavedMedicineRepository({
    required this.userId,
    this.storage = const FlutterSecureStorage(),
  });

  final String userId;
  final FlutterSecureStorage storage;

  String get storageKey => 'yakri.saved_medicines.v2.$userId';

  @override
  Future<List<SavedMedicine>> fetchAll() async {
    final raw = await storage.read(key: storageKey);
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
    if (medicines.isEmpty) {
      await storage.delete(key: storageKey);
      return;
    }
    await storage.write(
      key: storageKey,
      value: jsonEncode([for (final medicine in medicines) medicine.toJson()]),
    );
  }
}
