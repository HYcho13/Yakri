enum StockMovement { opening, inbound, sale, count }

/// In-memory stock movements for one synthetic product in the disconnected demo.
class DemoStockLedger {
  DemoStockLedger()
    : _entries = [(movement: StockMovement.opening, quantity: 10, delta: 10)];

  final List<({StockMovement movement, int quantity, int delta})> _entries;

  List<({StockMovement movement, int quantity, int delta})> get entries =>
      List.unmodifiable(_entries);

  int get balance => _entries.fold(0, (sum, entry) => sum + entry.delta);

  bool record(StockMovement movement, int quantity) {
    if (quantity < 0 || quantity > 1000000) return false;
    if ((movement == StockMovement.sale || movement == StockMovement.inbound) &&
        quantity == 0) {
      return false;
    }
    final current = balance;
    final delta = switch (movement) {
      StockMovement.opening => quantity,
      StockMovement.inbound => quantity,
      StockMovement.sale => -quantity,
      StockMovement.count => quantity - current,
    };
    if (movement == StockMovement.opening) {
      _entries.clear();
    } else if (current + delta < 0 || current + delta > 1000000) {
      return false;
    }
    _entries.add((movement: movement, quantity: quantity, delta: delta));
    return true;
  }
}
