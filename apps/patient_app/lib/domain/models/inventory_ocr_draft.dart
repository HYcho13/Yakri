import 'dart:typed_data';

/// Unverified stock fields extracted on device. Missing fields remain empty.
class InventoryOcrDraftRow {
  const InventoryOcrDraftRow({this.code = '', this.name = '', this.quantity = '', this.unit = ''});
  final String code, name, quantity, unit;
}

/// Local-only scan payload. The image lives only until the review sheet closes.
class InventoryOcrDraft {
  const InventoryOcrDraft({required this.rows, this.previewBytes});
  final List<InventoryOcrDraftRow> rows;
  final Uint8List? previewBytes;
}
