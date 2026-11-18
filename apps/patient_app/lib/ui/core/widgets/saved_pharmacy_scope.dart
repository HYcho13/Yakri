import 'package:flutter/widgets.dart';
import 'package:yakri_patient/data/repositories/saved_pharmacy_repository.dart';

class SavedPharmacyScope extends InheritedWidget {
  const SavedPharmacyScope({super.key, required this.repository, required super.child});
  final SavedPharmacyRepository repository;
  static SavedPharmacyRepository? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SavedPharmacyScope>()?.repository;
  @override
  bool updateShouldNotify(SavedPharmacyScope oldWidget) => oldWidget.repository != repository;
}
