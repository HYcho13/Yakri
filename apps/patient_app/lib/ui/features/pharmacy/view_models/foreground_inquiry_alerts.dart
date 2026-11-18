/// Detects arrivals only in successful polls while this workspace is active.
/// It is intentionally memory-only; it does not deliver background push.
class ForegroundInquiryAlerts {
  String? _pharmacy;
  bool _initialized = false;
  DateTime? _latest;
  final Set<String> _seen = {};

  void clear() {
    _pharmacy = null;
    _initialized = false;
    _latest = null;
    _seen.clear();
  }

  int observe(String pharmacy, List<({String id, DateTime? createdAt, bool awaiting})> rows) {
    if (_pharmacy != pharmacy) {
      clear();
      _pharmacy = pharmacy;
    }
    final priorLatest = _latest;
    var arrivals = 0;
    for (final row in rows) {
      final timestamp = row.createdAt;
      final firstSeen = _seen.add(row.id);
      if (_initialized &&
          firstSeen &&
          row.awaiting &&
          timestamp != null &&
          (priorLatest == null || !timestamp.isBefore(priorLatest))) {
        arrivals++;
      }
      if (timestamp != null && (_latest == null || timestamp.isAfter(_latest!))) {
        _latest = timestamp;
      }
    }
    while (_seen.length > 1000) {
      _seen.remove(_seen.first);
    }
    _initialized = true;
    return arrivals;
  }
}
