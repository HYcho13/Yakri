import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/app/yakri_app.dart';
import 'package:yakri_patient/data/repositories/shop_catalog.dart';
import 'package:yakri_patient/data/repositories/unavailable_agreement_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_auth_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_medicine_catalog_repository.dart';
import 'package:yakri_patient/domain/models/shop.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/shop/shop_controller.dart';
import 'package:yakri_patient/ui/features/shop/views/category_screen.dart';
import 'package:yakri_patient/ui/features/shop/views/delivery_tracking_screen.dart';

import '../../../support/fakes.dart';

ShopProduct _product(String id) => ShopCatalog.products.firstWhere((p) => p.id == id);

void main() {
  group('ShopController', () {
    test('keeps one pharmacy per cart and merges the same product', () {
      final shop = ShopController();
      addTearDown(shop.dispose);
      final first = ShopCatalog.pharmacies[0], second = ShopCatalog.pharmacies[1];
      expect(shop.addToCart(_product('p16'), first, 1), isTrue);
      expect(shop.addToCart(_product('p16'), first, 2), isTrue);
      expect(shop.cart.single.quantity, 3);
      expect(shop.addToCart(_product('p06'), second, 1), isFalse);
      expect(shop.cartPharmacy, first);
      shop.replaceCart(_product('p06'), second, 1);
      expect(shop.cartPharmacy, second);
      expect(shop.cartCount, 1);
    });

    test('parcel is free from 30,000 won and orders move through the timeline', () {
      var now = DateTime(2026, 11, 26, 14);
      final shop = ShopController(clock: () => now);
      addTearDown(shop.dispose);
      expect(Fulfillment.parcel.feeFor(29000), 3000);
      expect(Fulfillment.parcel.feeFor(30000), 0);
      expect(Fulfillment.delivery.feeFor(90000), 3000);

      final order = shop.placeOrder(
        lines: [CartLine(product: _product('p16'), quantity: 2)],
        pharmacy: ShopCatalog.pharmacies.first,
        method: Fulfillment.delivery,
      );
      expect(order.total, 33000);
      expect(shop.stageOf(order), OrderStage.paid);
      now = now.add(const Duration(seconds: 6));
      expect(shop.stageOf(order), OrderStage.preparing);
      expect(shop.cancel(order), isFalse, reason: '약국이 준비를 시작하면 취소할 수 없다');
      now = now.add(const Duration(seconds: 36));
      expect(shop.stageOf(order), OrderStage.onTheWay);
      expect(shop.timeline.minutesLeft(order, now), inInclusiveRange(1, 15));
      now = now.add(const Duration(minutes: 2));
      expect(shop.stageOf(order), OrderStage.done);
      expect(shop.hasActiveOrder, isFalse);
    });

    test('only an order the pharmacy has not started can be cancelled', () {
      final shop = ShopController();
      addTearDown(shop.dispose);
      final order = shop.placeOrder(
        lines: [CartLine(product: _product('p06'), quantity: 1)],
        pharmacy: ShopCatalog.pharmacies.first,
        method: Fulfillment.pickup,
      );
      expect(shop.cancel(order), isTrue);
      expect(order.cancelled, isTrue);
      expect(shop.hasActiveOrder, isFalse);
    });
  });

  testWidgets('skip on the login screen opens the home without a server', (tester) async {
    await tester.pumpWidget(
      YakriApp(
        authRepository: const UnavailableAuthRepository(),
        agreementRepository: const UnavailableAgreementRepository(),
        medicineCatalogRepository: const UnavailableMedicineCatalogRepository(),
        onboardingRepository: FakeOnboardingRepository(),
        showSplash: false,
        showOnboarding: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth-welcome')), findsOneWidget);
    await tester.tap(find.byKey(const Key('auth-skip-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('preview-banner')), findsOneWidget);
    expect(find.byKey(const Key('home-promo-banner')), findsOneWidget);
    expect(find.text('은행동온누리약국'), findsOneWidget);

    await tester.tap(find.byKey(const Key('preview-banner')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth-welcome')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('category to cart to delivery order, without paying medicines', (tester) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    String? asked;
    final shop = ShopController();
    await tester.pumpWidget(
      ShopRoot(
        controller: shop,
        builder: (key) => MaterialApp(
          scaffoldMessengerKey: key,
          theme: YakriTheme.light,
          home: CategoryScreen(
            initialCategoryId: 'season',
            onAskMedicine: (query) => asked = query,
          ),
        ),
      ),
    );

    // 일반의약품은 결제 없이 재고 문의로만 이어진다.
    await tester.tap(find.byKey(const Key('shop-product-p15')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('add-to-cart-button')), findsNothing);
    await tester.tap(find.byKey(const Key('ask-medicine-button')));
    expect(asked, isNotNull);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('shop-product-p16')),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('shop-product-p16')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-to-cart-button')));
    await tester.pumpAndSettle();
    expect(shop.cartCount, 1);

    await tester.tap(find.byKey(const Key('shop-cart-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fulfillment-delivery')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cart-checkout-button')));
    await tester.pumpAndSettle();
    expect(find.text('18,000원 결제하기'), findsOneWidget);
    await tester.tap(find.byKey(const Key('place-order-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('order-complete-screen')), findsOneWidget);
    expect(shop.cartCount, 0);
    expect(shop.orders.single.method, Fulfillment.delivery);
    await tester.tap(find.byKey(const Key('order-status-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(Key('order-cancel-${shop.orders.single.number}')), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    shop.dispose();
  });

  testWidgets('delivery tracking shows the rider and the arrival estimate', (tester) async {
    var now = DateTime(2026, 11, 26, 14);
    final shop = ShopController(clock: () => now);
    final order = shop.placeOrder(
      lines: [CartLine(product: _product('p06'), quantity: 1)],
      pharmacy: ShopCatalog.pharmacies.first,
      method: Fulfillment.delivery,
    );
    now = now.add(const Duration(seconds: 30));
    for (final theme in [YakriTheme.light, YakriTheme.dark]) {
      await tester.pumpWidget(
        ShopRoot(
          controller: shop,
          builder: (key) => MaterialApp(
            theme: theme,
            home: DeliveryTrackingScreen(order: order),
          ),
        ),
      );
      expect(find.byKey(const Key('delivery-rider')), findsOneWidget);
      expect(find.textContaining('분 후 도착 예정'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    now = now.add(const Duration(minutes: 3));
    shop.tick();
    await tester.pump();
    expect(find.text('배달을 완료했어요'), findsOneWidget);
    expect(find.byKey(const Key('delivery-rider')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    shop.dispose();
  });
}
