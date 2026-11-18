import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/features/pharmacy/view_models/foreground_inquiry_alerts.dart';

void main() {
  final t = DateTime.utc(2026, 11, 17, 10);
  test('first poll is baseline, later new arrival is counted only once', () {
    final alerts = ForegroundInquiryAlerts();
    expect(alerts.observe('a', [(id: 'old', createdAt: t, awaiting: true)]), 0);
    final rows = [
      (id: 'old', createdAt: t, awaiting: true),
      (id: 'new', createdAt: t.add(const Duration(seconds: 1)), awaiting: true),
    ];
    expect(alerts.observe('a', rows), 1);
    expect(alerts.observe('a', rows), 0);
    expect(alerts.observe('a', [rows.first]), 0);
    expect(alerts.observe('a', rows), 0);
  });
  test('old pagination rows, missing timestamps and processed items do not ring', () {
    final alerts = ForegroundInquiryAlerts();
    alerts.observe('a', [(id: 'baseline', createdAt: t, awaiting: true)]);
    expect(
      alerts.observe('a', [
        (id: 'old', createdAt: t.subtract(const Duration(seconds: 1)), awaiting: true),
        (id: 'missing', createdAt: null, awaiting: true),
        (id: 'completed', createdAt: t.add(const Duration(seconds: 1)), awaiting: false),
      ]),
      0,
    );
  });
  test('switching pharmacy and clearing scope establish a new quiet baseline', () {
    final alerts = ForegroundInquiryAlerts();
    alerts.observe('a', [(id: 'a', createdAt: t, awaiting: true)]);
    expect(alerts.observe('b', [(id: 'b', createdAt: t, awaiting: true)]), 0);
    alerts.clear();
    expect(alerts.observe('b', [(id: 'c', createdAt: t, awaiting: true)]), 0);
    expect(
      alerts.observe('b', [
        (id: 'c', createdAt: t, awaiting: true),
        (id: 'd', createdAt: t, awaiting: true),
      ]),
      1,
    );
  });
}
