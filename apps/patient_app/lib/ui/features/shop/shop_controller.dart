import 'dart:async';

import 'package:flutter/material.dart';
import 'package:yakri_patient/domain/models/shop.dart';
import 'package:yakri_patient/domain/models/app_preferences.dart';
import 'package:yakri_patient/ui/core/preferences/app_preferences_controller.dart';

/// 장바구니와 주문을 기기 메모리에 두는 컨트롤러.
///
/// 결제·배달은 아직 연동 전이라 주문은 앱을 다시 켜면 사라지고,
/// 진행 단계는 [OrderTimeline] 시간표로 흘러간다.
class ShopController extends ChangeNotifier {
  ShopController({this.timeline = const OrderTimeline(), DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final OrderTimeline timeline;
  final DateTime Function() _clock;

  final List<CartLine> _cart = [];
  ShopPharmacy? _cartPharmacy;

  /// 마지막으로 상품을 담을 때 고른 받는 방법. 장바구니가 이 값으로 시작한다.
  Fulfillment cartMethod = Fulfillment.pickup;
  final List<ShopOrder> _orders = [];
  int _nextNumber = 2417;
  Timer? _ticker;
  final Map<int, OrderStage> _lastStages = {};

  /// 주문 단계가 바뀔 때 화면이 알림을 띄울 수 있게 알려준다.
  void Function(ShopOrder order, OrderStage stage)? onStageChanged;

  DateTime get now => _clock();
  List<CartLine> get cart => List.unmodifiable(_cart);
  ShopPharmacy? get cartPharmacy => _cartPharmacy;
  int get cartCount => _cart.fold(0, (sum, line) => sum + line.quantity);
  int get cartSubtotal => _cart.fold(0, (sum, line) => sum + line.total);
  List<ShopOrder> get orders => List.unmodifiable(_orders);

  OrderStage stageOf(ShopOrder order) => timeline.stageOf(order, now);

  bool isActive(ShopOrder order) {
    if (order.cancelled) return false;
    final stage = stageOf(order);
    return order.method == Fulfillment.delivery
        ? stage != OrderStage.done
        : stage != OrderStage.onTheWay;
  }

  bool get hasActiveOrder => _orders.any(isActive);

  /// 다른 약국 상품이 이미 담겨 있으면 false를 돌려주고 아무것도 바꾸지 않는다.
  bool addToCart(ShopProduct product, ShopPharmacy pharmacy, int quantity) {
    assert(product.kind.purchasable);
    if (_cart.isNotEmpty && _cartPharmacy?.id != pharmacy.id) return false;
    _cartPharmacy = pharmacy;
    final index = _cart.indexWhere((line) => line.product.id == product.id);
    if (index < 0) {
      _cart.add(CartLine(product: product, quantity: quantity.clamp(1, 9)));
    } else {
      _cart[index] = _cart[index].copyWith(
        quantity: (_cart[index].quantity + quantity).clamp(1, 9),
      );
    }
    notifyListeners();
    return true;
  }

  void replaceCart(ShopProduct product, ShopPharmacy pharmacy, int quantity) {
    _cart
      ..clear()
      ..add(CartLine(product: product, quantity: quantity.clamp(1, 9)));
    _cartPharmacy = pharmacy;
    notifyListeners();
  }

  void changeQuantity(String productId, int delta) {
    final index = _cart.indexWhere((line) => line.product.id == productId);
    if (index < 0) return;
    _cart[index] = _cart[index].copyWith(quantity: (_cart[index].quantity + delta).clamp(1, 9));
    notifyListeners();
  }

  void removeFromCart(String productId) {
    _cart.removeWhere((line) => line.product.id == productId);
    if (_cart.isEmpty) _cartPharmacy = null;
    notifyListeners();
  }

  ShopOrder placeOrder({
    required List<CartLine> lines,
    required ShopPharmacy pharmacy,
    required Fulfillment method,
    bool fromCart = false,
  }) {
    final order = ShopOrder(
      number: _nextNumber++,
      lines: List.unmodifiable(lines),
      pharmacy: pharmacy,
      method: method,
      placedAt: now,
    );
    _orders.insert(0, order);
    _lastStages[order.number] = OrderStage.paid;
    if (fromCart) {
      _cart.clear();
      _cartPharmacy = null;
    }
    _ensureTicker();
    notifyListeners();
    return order;
  }

  /// 약국이 준비를 시작하기 전(결제 완료 단계)까지만 취소할 수 있다.
  bool cancel(ShopOrder order) {
    if (order.cancelled || stageOf(order) != OrderStage.paid) return false;
    order.cancelled = true;
    notifyListeners();
    return true;
  }

  void _ensureTicker() {
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  /// 시간표에 따라 단계 변화를 알리고, 진행 중인 주문이 없으면 멈춘다.
  @visibleForTesting
  void tick() {
    for (final order in _orders) {
      if (order.cancelled) continue;
      final stage = stageOf(order);
      if (_lastStages[order.number] != stage) {
        _lastStages[order.number] = stage;
        onStageChanged?.call(order, stage);
      }
    }
    if (!hasActiveOrder) {
      _ticker?.cancel();
      _ticker = null;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

class ShopScope extends InheritedNotifier<ShopController> {
  const ShopScope({required ShopController controller, required super.child, super.key})
    : super(notifier: controller);

  static ShopController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShopScope>()!.notifier!;

  static ShopController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShopScope>()?.notifier;
}

/// 앱 전체에 장바구니·주문 상태를 하나만 두고, 단계가 바뀌면 화면 아래 알림을 띄운다.
class ShopRoot extends StatefulWidget {
  const ShopRoot({required this.builder, this.controller, super.key});

  final Widget Function(GlobalKey<ScaffoldMessengerState> messengerKey) builder;
  final ShopController? controller;

  @override
  State<ShopRoot> createState() => _ShopRootState();
}

class _ShopRootState extends State<ShopRoot> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final ShopController _controller = widget.controller ?? ShopController();

  @override
  void initState() {
    super.initState();
    _controller.onStageChanged = _announce;
  }

  void _announce(ShopOrder order, OrderStage stage) {
    final message = switch ((stage, order.method)) {
      (OrderStage.paid, _) => null,
      (OrderStage.preparing, _) => '${order.pharmacy.name}이 주문을 준비하고 있어요',
      (OrderStage.onTheWay, Fulfillment.pickup) => '픽업 준비가 끝났어요 · 픽업 번호 ${order.number}',
      (OrderStage.onTheWay, Fulfillment.delivery) => '배달을 시작했어요 · ${order.label}',
      (OrderStage.onTheWay, Fulfillment.parcel) => '택배를 보냈어요 · ${order.label}',
      (OrderStage.done, _) => '배달을 완료했어요 · 문 앞을 확인해 주세요',
    };
    if (message == null) return;
    // 설정 → 알림에서 주문·배달 인앱 알림을 끄면 화면 알림을 띄우지 않는다.
    final preferences = AppPreferencesScope.maybeOf(context);
    if (preferences != null && !preferences.showsInApp(NotificationKind.order)) return;
    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _controller.onStageChanged = null;
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ShopScope(controller: _controller, child: widget.builder(_messengerKey));
}
