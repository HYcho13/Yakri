abstract interface class ProfileRepository {
  Future<String> fetchDisplayName();
  Future<void> updateDisplayName(String name);
}
