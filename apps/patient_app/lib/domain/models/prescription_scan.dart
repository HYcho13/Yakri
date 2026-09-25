class PrescriptionScanResult {
  PrescriptionScanResult({
    required List<String> medicineNames,
    required this.redactedLineCount,
  }) : medicineNames = List.unmodifiable(medicineNames);

  final List<String> medicineNames;
  final int redactedLineCount;
}
