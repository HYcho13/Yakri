import 'package:yakri_patient/domain/models/prescription_scan.dart';

typedef MedicineLineSanitizer = PrescriptionScanResult Function(Iterable<String> lines);

/// Removes medicine-bag labels and directions before the shared privacy filter.
class MedicineBagTextSanitizer {
  const MedicineBagTextSanitizer();

  static final _medicineLabel = RegExp(
    r'^(?:\d+[.)]\s*)?(?:약품명|의약품명|조제약품|제품명|약이름)\s*[:：]?\s*',
  );
  static final _directionStart = RegExp(
    r'\s+(?:1회|1일|식후|식전|취침|복용|투약|용법|용량|아침|점심|저녁|하루|총)\s*',
  );
  static final _directionsOnly = RegExp(
    r'^(?:1회|1일|복용|복약|투약|용법|용량|조제일|투약일수|횟수|수량|식전|식후|취침|아침|점심|저녁|주의사항|보관방법)',
  );
  static final _doseOnly = RegExp(r'^\d+(?:\.\d+)?\s*(?:정|캡슐|포|봉|병|mL|mg|g)$');

  PrescriptionScanResult sanitize(
    Iterable<String> lines, {
    required MedicineLineSanitizer sanitizeBase,
  }) {
    final prepared = <String>[];
    for (final raw in lines) {
      var line = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (line.isEmpty) continue;

      final labeled = _medicineLabel.hasMatch(line);
      if (labeled) line = line.replaceFirst(_medicineLabel, '').trim();
      if (_directionsOnly.hasMatch(line) || _doseOnly.hasMatch(line)) continue;

      // Keep nonmedicine lines for the shared personal-data filter and its count.
      if (labeled || line.contains('정') || line.contains('캡슐') || line.contains('액')) {
        line = line.split(_directionStart).first.trim();
      }
      if (line.isNotEmpty) prepared.add(line);
    }
    return sanitizeBase(prepared);
  }
}
