abstract interface class AccountDeletionRepository {
  Future<void> deleteCurrentAccount({required String password});
}

class AccountDeletionException implements Exception {
  const AccountDeletionException(this.message);

  final String message;

  @override
  String toString() => message;
}
