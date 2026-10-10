import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// Existing Korean UI regression fixtures use a Korean device. Locale-specific
// tests explicitly replace this value to exercise system-language changes.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  binding.platformDispatcher.localesTestValue = const [Locale('ko', 'KR')];
  await testMain();
}
