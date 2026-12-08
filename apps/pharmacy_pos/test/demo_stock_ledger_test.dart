import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_pharmacy_pos/demo_stock_ledger.dart';

void main() {
  test(
    'opening, intake, sale and closing count update only the synthetic ledger',
    () {
      final ledger = DemoStockLedger();
      expect(ledger.record(StockMovement.opening, 20), isTrue);
      expect(ledger.record(StockMovement.inbound, 5), isTrue);
      expect(ledger.record(StockMovement.sale, 30), isFalse);
      expect(ledger.record(StockMovement.sale, 7), isTrue);
      expect(ledger.balance, 18);
      expect(ledger.record(StockMovement.count, 17), isTrue);
      expect(ledger.balance, 17);
      expect(ledger.entries.map((entry) => entry.delta), [20, 5, -7, -1]);
      expect(DemoStockLedger().balance, 10);
    },
  );
}
