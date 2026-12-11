/// 상황별 카테고리와 비의약품 선결제(픽업·배달·택배) 도메인 모델.
///
/// 일반의약품은 약사 상담 후 약국에서만 살 수 있으므로 [ShopKind.otc] 상품은
/// 장바구니·결제 대상이 아니라 재고 문의로만 이어진다.
library;

enum ShopKind {
  otc('일반의약품'),
  quasiDrug('의약외품'),
  healthFood('건강기능식품'),
  dermo('더마 코스메틱');

  const ShopKind(this.label);
  final String label;

  bool get purchasable => this != ShopKind.otc;
}

enum Fulfillment {
  pickup('매장 픽업', '🏪', '약국이 준비되면 픽업 번호를 보내드려요', 0),
  delivery('배달', '🛵', '1시간 안팎 · 1.5km 이내', 3000),
  parcel('택배', '📦', '1~2일 도착 · 3만 원 이상 무료', 3000);

  const Fulfillment(this.label, this.emoji, this.description, this.baseFee);
  final String label, emoji, description;
  final int baseFee;

  static const freeParcelThreshold = 30000;

  int feeFor(int subtotal) =>
      this == Fulfillment.parcel && subtotal >= freeParcelThreshold ? 0 : baseFee;
}

class ShopCategory {
  const ShopCategory({
    required this.id,
    required this.name,
    required this.emoji,
    required this.description,
    required this.tint,
  });

  final String id, name, emoji, description;

  /// 카드 배경 색(ARGB). 다크 모드에서는 투명도를 낮춰 쓴다.
  final int tint;
}

class ShopProduct {
  const ShopProduct({
    required this.id,
    required this.kind,
    required this.categories,
    required this.emoji,
    required this.name,
    required this.summary,
    this.price,
    this.searchQuery,
  }) : assert(kind == ShopKind.otc ? searchQuery != null : price != null);

  final String id;
  final ShopKind kind;
  final List<String> categories;
  final String emoji, name, summary;

  /// 결제 가능한 상품의 약국 판매가. 일반의약품은 가격을 보여주지 않는다.
  final int? price;

  /// 일반의약품을 누르면 이 검색어로 공식 제품 선택 화면을 연다.
  final String? searchQuery;
}

class ShopPharmacy {
  const ShopPharmacy({
    required this.id,
    required this.name,
    required this.distanceMeters,
    required this.hours,
    required this.address,
    required this.phone,
    this.delivery = false,
    this.parcel = false,
    this.news,
  });

  final String id, name, hours, address, phone;
  final int distanceMeters;
  final bool delivery, parcel;
  final String? news;

  bool supports(Fulfillment method) => switch (method) {
    Fulfillment.pickup => true,
    Fulfillment.delivery => delivery,
    Fulfillment.parcel => parcel,
  };
}

class CartLine {
  const CartLine({required this.product, required this.quantity});
  final ShopProduct product;
  final int quantity;

  int get total => product.price! * quantity;

  CartLine copyWith({int? quantity}) =>
      CartLine(product: product, quantity: quantity ?? this.quantity);
}

enum OrderStage { paid, preparing, onTheWay, done }

class ShopOrder {
  ShopOrder({
    required this.number,
    required this.lines,
    required this.pharmacy,
    required this.method,
    required this.placedAt,
  });

  final int number;
  final List<CartLine> lines;
  final ShopPharmacy pharmacy;
  final Fulfillment method;
  final DateTime placedAt;
  bool cancelled = false;

  int get subtotal => lines.fold(0, (sum, line) => sum + line.total);
  int get fee => method.feeFor(subtotal);
  int get total => subtotal + fee;

  String get label {
    final first = lines.first;
    if (lines.length > 1) return '${first.product.name} 외 ${lines.length - 1}개';
    return '${first.product.name} ${first.quantity}개';
  }

  /// 단계 이름. 배달만 "배달 완료"까지 4단계이고, 픽업·택배는 3단계다.
  List<String> get stageLabels => switch (method) {
    Fulfillment.delivery => const ['결제 완료', '약국 준비 중', '배달 중', '배달 완료'],
    Fulfillment.pickup => const ['결제 완료', '약국 준비 중', '픽업 대기'],
    Fulfillment.parcel => const ['결제 완료', '약국 준비 중', '배송 중'],
  };
}

/// 결제·배달 연동 전이라 주문 진행은 정해진 시간표로 보여준다.
/// 실제 PG·배달 연동이 붙으면 서버 상태로 바꾼다.
class OrderTimeline {
  const OrderTimeline({
    this.preparingAfter = const Duration(seconds: 5),
    this.onTheWayAfter = const Duration(seconds: 12),
    this.ride = const Duration(seconds: 60),
  });

  final Duration preparingAfter, onTheWayAfter, ride;

  /// 화면에 보여줄 실제 배달 예상 시간. 데모 [ride]를 이 시간으로 환산한다.
  static const displayedRide = Duration(minutes: 15);

  OrderStage stageOf(ShopOrder order, DateTime now) {
    final elapsed = now.difference(order.placedAt);
    if (elapsed < preparingAfter) return OrderStage.paid;
    if (elapsed < onTheWayAfter) return OrderStage.preparing;
    if (order.method == Fulfillment.delivery && elapsed >= onTheWayAfter + ride) {
      return OrderStage.done;
    }
    return OrderStage.onTheWay;
  }

  /// 배달 진행률(0~1). 배달 중이 아니면 0 또는 1이다.
  double rideProgress(ShopOrder order, DateTime now) {
    final elapsed = now.difference(order.placedAt) - onTheWayAfter;
    if (elapsed.isNegative) return 0;
    return (elapsed.inMilliseconds / ride.inMilliseconds).clamp(0.0, 1.0);
  }

  int minutesLeft(ShopOrder order, DateTime now) {
    final left = (1 - rideProgress(order, now)) * displayedRide.inMinutes;
    return left.ceil().clamp(1, displayedRide.inMinutes);
  }

  DateTime estimatedArrival(ShopOrder order) =>
      order.placedAt.add(onTheWayAfter).add(displayedRide);
}

String formatWon(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return '$buffer원';
}
