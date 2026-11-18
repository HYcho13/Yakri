enum AdminModule { inquiries, pharmacies, support, history }

class AdminDashboard {
  const AdminDashboard(
    this.pendingRegistrations,
    this.waitingInquiries,
    this.pausedPharmacies,
    this.waitingSupport,
  );
  final int pendingRegistrations, waitingInquiries, pausedPharmacies, waitingSupport;
  factory AdminDashboard.fromMap(Map<String, dynamic> m) => AdminDashboard(
    (m['pending_registrations'] as num).toInt(),
    (m['waiting_inquiries'] as num).toInt(),
    (m['paused_pharmacies'] as num).toInt(),
    (m['waiting_support'] as num).toInt(),
  );
}

class OperationItem {
  const OperationItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.data,
  });
  final String id, title, subtitle, status;
  final Map<String, dynamic> data;
  int get version => (data['version'] as num? ?? 0).toInt();
  bool get pauseIntake => data['pause_intake'] == true;
  bool get pauseResponse => data['pause_response'] == true;
  factory OperationItem.fromMap(AdminModule kind, Map<String, dynamic> m) => OperationItem(
    id: m['id'] as String,
    title: kind == AdminModule.pharmacies
        ? m['name'] as String
        : kind == AdminModule.inquiries
        ? m['pharmacy_name'] as String
        : kind == AdminModule.support
        ? m['subject'] as String
        : eventAction(m['action'] as String),
    subtitle: kind == AdminModule.pharmacies
        ? m['address'] as String
        : kind == AdminModule.inquiries
        ? '${m['province'] == null ? '' : '${m['province']} ${m['district'] ?? ''} · '}약품 ${m['medicine_count']}개'
        : kind == AdminModule.support
        ? supportCategory(m['category'] as String)
        : eventType(m['entity_type'] as String),
    status: kind == AdminModule.pharmacies
        ? (m['is_paused'] == true
              ? '운영 제한'
              : m.containsKey('is_participating') &&
                    m['is_participating'] != true &&
                    m['data_source'] != 'yakri_project_test'
              ? '공공 목록 · 미참여'
              : '운영 제한 없음')
        : m['status'] as String? ?? '기록',
    data: m,
  );
}

String supportCategory(String value) => switch (value) {
  'account' => '계정·로그인',
  'app' => '앱 이용 오류',
  'pharmacy' => '약국 문의',
  'other' => '기타',
  _ => value,
};
String operationStatus(String value) => switch (value) {
  'queued' => '수신 대기',
  'received' => '약국 확인 중',
  'responded' => '응답 완료',
  'cancelled' => '취소됨',
  'open' => '답변 대기',
  'in_progress' => '확인 중',
  'replied' => '답변 완료',
  'closed' => '처리 완료',
  _ => value,
};

class OperationsException implements Exception {
  const OperationsException(this.message, {this.denied = false, this.conflict = false});
  final String message;
  final bool denied, conflict;
}

String eventAction(String value) => switch (value) {
  'view' => '상세 열람',
  'restrict' => '약국 운영 제한',
  'resume' => '약국 운영 재개',
  'cancel' => '문의 취소',
  'replied' => '고객 문의 답변',
  'in_progress' => '고객 문의 확인 중',
  'closed' => '고객 문의 처리 완료',
  _ => value,
};
String eventType(String value) => switch (value) {
  'inquiry' => '약국 문의',
  'pharmacy' => '약국',
  'support' => '고객 문의',
  _ => value,
};

class AdminOperationRegion {
  const AdminOperationRegion({
    required this.province,
    required this.district,
    required this.pharmacyCount,
    required this.participatingCount,
    required this.waitingCount,
  });
  final String province, district;
  final int pharmacyCount, participatingCount, waitingCount;
  factory AdminOperationRegion.fromMap(Map<String, dynamic> m) => AdminOperationRegion(
    province: m['province'] as String,
    district: m['district'] as String,
    pharmacyCount: (m['pharmacy_count'] as num).toInt(),
    participatingCount: (m['participating_count'] as num).toInt(),
    waitingCount: (m['waiting_count'] as num).toInt(),
  );
}

class AdminOperationPage {
  const AdminOperationPage({
    required this.rows,
    required this.total,
    this.offset = 0,
    this.limit = 50,
  });
  final List<OperationItem> rows;
  final int total, offset, limit;
}
