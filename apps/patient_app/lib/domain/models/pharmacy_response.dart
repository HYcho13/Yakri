enum PharmacyResponseStatus { originalAvailable, consultationAvailable, checkNeeded }

class PharmacyResponse {
  const PharmacyResponse({
    required this.name,
    required this.distanceMeters,
    required this.respondedMinutesAgo,
    required this.status,
  });

  final String name;
  final int distanceMeters;
  final int respondedMinutesAgo;
  final PharmacyResponseStatus status;

  String get distanceLabel => distanceMeters < 1000
      ? '${distanceMeters}m'
      : '${(distanceMeters / 1000).toStringAsFixed(1)}km';

  String get statusLabel => switch (status) {
    PharmacyResponseStatus.originalAvailable => '원처방약 있음',
    PharmacyResponseStatus.consultationAvailable => '동일성분 후보 상담 가능',
    PharmacyResponseStatus.checkNeeded => '방문 전 추가 확인 필요',
  };
}
