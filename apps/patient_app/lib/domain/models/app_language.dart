enum AppLanguage {
  system,
  korean,
  english;

  /// 저장된 값이 없으면 한국어로 시작한다(국내 약국 서비스 기본값).
  static AppLanguage fromStored(String? value) =>
      values.where((item) => item.name == value).firstOrNull ?? korean;
}
