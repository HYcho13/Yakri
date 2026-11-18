/// Revocation is attempted first, but provider/network failure must not prevent
/// account sign-out. The server also deletes registrations with the session.
Future<void> signOutWithPushCleanup({
  required Future<void> Function() cleanup,
  required Future<void> Function() signOut,
  Duration timeout = const Duration(seconds: 4),
}) async {
  try {
    await cleanup().timeout(timeout);
  } catch (_) {
    // Account sign-out remains available when FCM or the network is down.
  }
  await signOut();
}
