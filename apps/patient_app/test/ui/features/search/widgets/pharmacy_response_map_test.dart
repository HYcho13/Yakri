import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:flutter/services.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/search/widgets/pharmacy_response_map.dart';

class _Tiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) => MemoryImage(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    ),
  );
}

PharmacyInquiryResponse response(String id, {bool located = true}) => PharmacyInquiryResponse(
  id: id,
  inquiryId: 'inquiry',
  pharmacy: InquiryPharmacy(
    id: id,
    displayName: '약국 $id',
    address: '확인된 주소 $id',
    distanceMeters: 200,
    latitude: located ? 37.5 : null,
    longitude: located ? 127.0 : null,
  ),
  status: PharmacyInquiryResponseStatus.checking,
  respondedAt: DateTime(2026, 9, 27, 10),
  expiresAt: DateTime(2026, 9, 27, 11),
  items: [],
);

void main() {
  testWidgets('one-finger pan stays on map inside scroll and swipe-back route', (tester) async {
    bool interacting = false;
    final events = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              YakriRoute<void>(
                builder: (_) => StatefulBuilder(
                  builder: (context, setState) => Scaffold(
                    body: SingleChildScrollView(
                      physics: interacting ? const NeverScrollableScrollPhysics() : null,
                      child: Column(
                        children: [
                          PharmacyResponseMap.directory(
                            pharmacies: [response('pan').pharmacy],
                            tileProvider: _Tiles(),
                            onInteractionChanged: (v) {
                              events.add(v);
                              setState(() => interacting = v);
                            },
                          ),
                          const SizedBox(height: 900),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            child: const Text('open-map'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open-map'));
    await tester.pumpAndSettle();
    final finder = find.byType(FlutterMap);
    final controller = tester.widget<FlutterMap>(finder).mapController!;
    final before = controller.camera.center;
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    final offset = scroll.position.pixels;
    final touch = await tester.startGesture(tester.getCenter(finder) + const Offset(-80, 60));
    await tester.pump();
    await touch.moveBy(const Offset(60, -50));
    await tester.pump();
    await touch.moveBy(const Offset(70, -60));
    await tester.pump();
    await touch.up();
    await tester.pumpAndSettle();
    expect(controller.camera.center, isNot(before));
    expect(scroll.position.pixels, offset);
    expect(events, [true, false]);
    expect(find.byType(FlutterMap), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Map supports pinch zoom out, explicit zoom out and overview reset', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: PharmacyResponseMap.directory(
              pharmacies: [response('zoom').pharmacy],
              tileProvider: _Tiles(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final mapFinder = find.byType(FlutterMap);
    final controller = tester.widget<FlutterMap>(mapFinder).mapController!;
    controller.move(controller.camera.center, 17);
    await tester.pumpAndSettle();
    final center = tester.getCenter(mapFinder);
    final left = await tester.startGesture(center - const Offset(90, 0), pointer: 1);
    final right = await tester.startGesture(center + const Offset(90, 0), pointer: 2);
    await tester.pump();
    for (var i = 1; i <= 5; i++) {
      await left.moveTo(center - Offset(90 - 12.0 * i, 0));
      await right.moveTo(center + Offset(90 - 12.0 * i, 0));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
    expect(controller.camera.zoom, lessThan(17));
    final before = controller.camera.zoom;
    await tester.tap(find.byTooltip('지도 축소'));
    await tester.pumpAndSettle();
    expect(controller.camera.zoom, lessThan(before));
    await tester.tap(find.byTooltip('주변 약국 전체 보기'));
    await tester.pumpAndSettle();
    expect(controller.camera.zoom, 15);
  });

  testWidgets('Pin selection notifies parent and displays a check', (tester) async {
    InquiryPharmacy? selected;
    final haptics = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments as String);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: PharmacyResponseMap.directory(
              pharmacies: [response('selected').pharmacy],
              tileProvider: _Tiles(),
              onSelectionChanged: (pharmacy) => selected = pharmacy,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pharmacy-pin-selected')));
    await tester.pumpAndSettle();
    expect(selected?.id, 'selected');
    expect(haptics, ['HapticFeedbackType.selectionClick']);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.text('✓ 선택한 약국'), findsOneWidget);
  });

  testWidgets('overlapping pharmacies cluster, zoom and remain selectable at maximum zoom', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: PharmacyResponseMap.directory(
              pharmacies: [response('a').pharmacy, response('b').pharmacy],
              tileProvider: _Tiles(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final cluster = find.byKey(const ValueKey('pharmacy-cluster-a-b'));
    expect(cluster, findsOneWidget);
    expect(find.byKey(const ValueKey('pharmacy-pin-a')), findsNothing);
    for (var i = 0; i < 3 && find.text('같은 위치의 약국 2곳').evaluate().isEmpty; i++) {
      await tester.tap(cluster);
      await tester.pumpAndSettle();
    }
    expect(find.text('같은 위치의 약국 2곳'), findsOneWidget);
    await tester.tap(find.text('약국 b'));
    await tester.pumpAndSettle();
    expect(find.text('확인된 주소 b'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('public directory pins never imply direct stock responses', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: PharmacyResponseMap.directory(
              pharmacies: [response('public').pharmacy],
              tileProvider: _Tiles(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pharmacy-pin-public')));
    await tester.pump();
    expect(find.text('확인된 주소 public'), findsOneWidget);
    expect(find.textContaining('공공데이터 약국 위치'), findsOneWidget);
    expect(find.textContaining('약국 직접 응답'), findsNothing);
    expect(find.text('약국 상세 보기'), findsNothing);
  });

  testWidgets('pin selects one pharmacy and opens the same response without ranking', (
    tester,
  ) async {
    PharmacyInquiryResponse? opened;
    final pharmacy = response('one');
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: PharmacyResponseMap(
              responses: [pharmacy],
              tileProvider: _Tiles(),
              onOpenPharmacy: (r) => opened = r,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('확인된 주소 one'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('pharmacy-pin-one')));
    await tester.pump();
    expect(find.text('확인된 주소 one'), findsOneWidget);
    await tester.ensureVisible(find.text('약국 상세 보기'));
    await tester.tap(find.text('약국 상세 보기'));
    expect(opened, same(pharmacy));
    expect(find.text('1'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing coordinates never fabricate a pin and preserve detail access', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: Scaffold(
          body: PharmacyResponseMap(
            responses: [response('missing', located: false)],
            onOpenPharmacy: (_) {},
          ),
        ),
      ),
    );
    expect(find.byType(FlutterMap), findsNothing);
    await tester.tap(find.text('위치 정보 없는 약국 1곳 확인'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('약국 missing'));
    await tester.pumpAndSettle();
    expect(find.text('확인된 주소 missing'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
