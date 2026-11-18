import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/services/staff_push/push_logout_cleanup.dart';

void main() {
  test('cleanup runs before a successful sign out', () async {
    final calls = <String>[];
    await signOutWithPushCleanup(
      cleanup: () async {
        calls.add('cleanup');
      },
      signOut: () async {
        calls.add('signout');
      },
    );
    expect(calls, ['cleanup', 'signout']);
  });
  test('provider failure never blocks sign out', () async {
    var signedOut = false;
    await signOutWithPushCleanup(
      cleanup: () async => throw StateError('offline'),
      signOut: () async {
        signedOut = true;
      },
    );
    expect(signedOut, isTrue);
  });
  test('provider hang times out and sign out is still attempted', () async {
    final pending = Completer<void>();
    var signedOut = false;
    await signOutWithPushCleanup(
      cleanup: () => pending.future,
      signOut: () async {
        signedOut = true;
      },
      timeout: const Duration(milliseconds: 5),
    );
    expect(signedOut, isTrue);
    pending.complete();
  });
  test('sign out failure is not swallowed', () async {
    await expectLater(
      signOutWithPushCleanup(
        cleanup: () async {},
        signOut: () async => throw StateError('signout failed'),
      ),
      throwsStateError,
    );
  });
}
