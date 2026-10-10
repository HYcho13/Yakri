enum AppLanguage {
  system,
  korean,
  english;

  static AppLanguage fromStored(String? value) =>
      values.where((item) => item.name == value).firstOrNull ?? system;
}
