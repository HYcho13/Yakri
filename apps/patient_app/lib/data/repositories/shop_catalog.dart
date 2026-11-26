import 'package:yakri_patient/domain/models/shop.dart';

/// 카테고리·상품·판매 약국 목록.
///
/// 약국별 판매 등록 API가 생기기 전까지 쓰는 기기 안 예시 데이터다.
/// 정렬은 가나다순만 쓰고, 광고·판매량 순위는 넣지 않는다.
abstract final class ShopCatalog {
  static const categories = <ShopCategory>[
    ShopCategory(
      id: 'exam',
      name: '수험생',
      emoji: '📚',
      description: '오래 앉아 공부할 때 챙기는 피로·눈 건강',
      tint: 0xFFE8F3FF,
    ),
    ShopCategory(
      id: 'allergy',
      name: '알레르기',
      emoji: '🤧',
      description: '콧물·재채기·눈 가려움이 심해질 때',
      tint: 0xFFFFF8DB,
    ),
    ShopCategory(
      id: 'kids',
      name: '어린이 해열제',
      emoji: '🧸',
      description: '아이 열이 날 때 집에 두는 상비약',
      tint: 0xFFFFF3E5,
    ),
    ShopCategory(
      id: 'skin',
      name: '스킨케어',
      emoji: '🧴',
      description: '민감·건조 피부를 위한 더마 코스메틱',
      tint: 0xFFEEEEFC,
    ),
    ShopCategory(
      id: 'season',
      name: '환절기',
      emoji: '🍂',
      description: '일교차 큰 날, 감기 기운과 면역 관리',
      tint: 0xFFE5F8EE,
    ),
    ShopCategory(
      id: 'travel',
      name: '여행 상비약',
      emoji: '🧳',
      description: '멀미·소화·상처 처치를 한 번에',
      tint: 0xFFE2F6F5,
    ),
    ShopCategory(
      id: 'digest',
      name: '숙취·소화',
      emoji: '🍵',
      description: '더부룩하고 속이 불편할 때',
      tint: 0xFFF4F5F7,
    ),
    ShopCategory(
      id: 'women',
      name: '여성 건강',
      emoji: '🌸',
      description: '생리통·철분 관리',
      tint: 0xFFFFEEEF,
    ),
  ];

  static const products = <ShopProduct>[
    ShopProduct(
      id: 'p01',
      kind: ShopKind.otc,
      categories: ['exam'],
      emoji: '💊',
      name: '활성비타민 B군 영양제',
      summary: '푸르설티아민 성분 · 피로 회복',
      searchQuery: '푸르설티아민',
    ),
    ShopProduct(
      id: 'p02',
      kind: ShopKind.healthFood,
      categories: ['exam', 'season'],
      emoji: '🫚',
      name: '홍삼정 스틱 30포',
      summary: '면역력·피로 개선에 도움',
      price: 39000,
    ),
    ShopProduct(
      id: 'p03',
      kind: ShopKind.healthFood,
      categories: ['exam'],
      emoji: '👁️',
      name: '루테인 지아잔틴 30캡슐',
      summary: '눈 건강에 도움',
      price: 24000,
    ),
    ShopProduct(
      id: 'p04',
      kind: ShopKind.healthFood,
      categories: ['exam'],
      emoji: '🐟',
      name: 'rTG 오메가3 60캡슐',
      summary: '혈중 중성지질 개선에 도움',
      price: 22000,
    ),
    ShopProduct(
      id: 'p05',
      kind: ShopKind.otc,
      categories: ['allergy'],
      emoji: '💊',
      name: '세티리진 성분 알레르기약',
      summary: '콧물·재채기·가려움 완화',
      searchQuery: '세티리진',
    ),
    ShopProduct(
      id: 'p06',
      kind: ShopKind.quasiDrug,
      categories: ['allergy', 'season'],
      emoji: '😷',
      name: 'KF94 황사 마스크 10매',
      summary: '미세먼지·꽃가루 차단',
      price: 9900,
    ),
    ShopProduct(
      id: 'p07',
      kind: ShopKind.quasiDrug,
      categories: ['allergy'],
      emoji: '💧',
      name: '생리식염수 코세척 키트',
      summary: '분말 30포 + 세척기',
      price: 12000,
    ),
    ShopProduct(
      id: 'p08',
      kind: ShopKind.otc,
      categories: ['kids'],
      emoji: '🍓',
      name: '어린이 해열 시럽',
      summary: '아세트아미노펜·이부프로펜 성분',
      searchQuery: '시럽',
    ),
    ShopProduct(
      id: 'p09',
      kind: ShopKind.healthFood,
      categories: ['kids'],
      emoji: '🦠',
      name: '어린이 유산균 30포',
      summary: '장 건강에 도움 · 딸기맛',
      price: 19800,
    ),
    ShopProduct(
      id: 'p10',
      kind: ShopKind.quasiDrug,
      categories: ['kids'],
      emoji: '😷',
      name: '어린이 KF94 마스크 소형 10매',
      summary: '얼굴이 작은 아이용',
      price: 9900,
    ),
    ShopProduct(
      id: 'p11',
      kind: ShopKind.dermo,
      categories: ['skin'],
      emoji: '🧴',
      name: '판테놀 진정 크림 50mL',
      summary: '붉고 예민한 피부 진정',
      price: 21000,
    ),
    ShopProduct(
      id: 'p12',
      kind: ShopKind.dermo,
      categories: ['skin'],
      emoji: '🫧',
      name: '세라마이드 보습 로션 200mL',
      summary: '건조한 피부 장벽 보습',
      price: 18500,
    ),
    ShopProduct(
      id: 'p13',
      kind: ShopKind.dermo,
      categories: ['skin'],
      emoji: '☀️',
      name: '무기자차 선크림 SPF50+',
      summary: '민감 피부용 · 50mL',
      price: 16000,
    ),
    ShopProduct(
      id: 'p14',
      kind: ShopKind.quasiDrug,
      categories: ['skin'],
      emoji: '🩹',
      name: '하이드로콜로이드 여드름 패치 24매',
      summary: '뾰루지 보호',
      price: 4500,
    ),
    ShopProduct(
      id: 'p15',
      kind: ShopKind.otc,
      categories: ['season'],
      emoji: '🍯',
      name: '종합감기약 (마시는 타입)',
      summary: '콧물·기침·발열',
      searchQuery: '아세트아미노펜',
    ),
    ShopProduct(
      id: 'p16',
      kind: ShopKind.healthFood,
      categories: ['season'],
      emoji: '🍊',
      name: '비타민C 1000 120정',
      summary: '항산화에 도움',
      price: 15000,
    ),
    ShopProduct(
      id: 'p17',
      kind: ShopKind.healthFood,
      categories: ['season'],
      emoji: '⚡',
      name: '아연 셀레늄 60정',
      summary: '정상적인 면역 기능에 필요',
      price: 13000,
    ),
    ShopProduct(
      id: 'p18',
      kind: ShopKind.dermo,
      categories: ['season'],
      emoji: '💋',
      name: '저자극 립밤',
      summary: '갈라진 입술 보습',
      price: 5500,
    ),
    ShopProduct(
      id: 'p19',
      kind: ShopKind.otc,
      categories: ['travel'],
      emoji: '🚌',
      name: '붙이는 멀미약',
      summary: '스코폴라민 성분',
      searchQuery: '스코폴라민',
    ),
    ShopProduct(
      id: 'p20',
      kind: ShopKind.quasiDrug,
      categories: ['travel'],
      emoji: '🩹',
      name: '방수 밴드 20매',
      summary: '물에 강한 상처 보호',
      price: 3500,
    ),
    ShopProduct(
      id: 'p21',
      kind: ShopKind.quasiDrug,
      categories: ['travel'],
      emoji: '🧼',
      name: '휴대용 손소독 겔 60mL',
      summary: '에탄올 70%',
      price: 2500,
    ),
    ShopProduct(
      id: 'p22',
      kind: ShopKind.otc,
      categories: ['travel', 'digest'],
      emoji: '💊',
      name: '소화효소제',
      summary: '판크레아틴 성분 · 더부룩할 때',
      searchQuery: '판크레아틴',
    ),
    ShopProduct(
      id: 'p23',
      kind: ShopKind.healthFood,
      categories: ['digest'],
      emoji: '🌿',
      name: '밀크씨슬 30정',
      summary: '간 건강에 도움',
      price: 18000,
    ),
    ShopProduct(
      id: 'p24',
      kind: ShopKind.otc,
      categories: ['women'],
      emoji: '💊',
      name: '생리통 진통제',
      summary: '이부프로펜 성분',
      searchQuery: '이부프로펜',
    ),
    ShopProduct(
      id: 'p25',
      kind: ShopKind.healthFood,
      categories: ['women'],
      emoji: '🩸',
      name: '철분 엽산 30정',
      summary: '혈액 생성에 필요',
      price: 16000,
    ),
    ShopProduct(
      id: 'p26',
      kind: ShopKind.quasiDrug,
      categories: ['women'],
      emoji: '🌸',
      name: '순면 생리대 중형 18P',
      summary: '유기농 순면 커버',
      price: 7800,
    ),
  ];

  static const pharmacies = <ShopPharmacy>[
    ShopPharmacy(
      id: 'shop-1',
      name: '은행동온누리약국',
      distanceMeters: 180,
      hours: '09:00 ~ 21:00',
      address: '대전 중구 중앙로 164',
      phone: '042-111-2233',
      delivery: true,
      parcel: true,
      news: '11월 30일(일)은 쉬어요 · KF94 마스크가 새로 들어왔어요',
    ),
    ShopPharmacy(
      id: 'shop-2',
      name: '중앙로바른약국',
      distanceMeters: 420,
      hours: '09:00 ~ 24:00',
      address: '대전 중구 중앙로 121',
      phone: '042-222-3344',
      delivery: true,
      news: '밤 12시까지 문을 열어요',
    ),
    ShopPharmacy(
      id: 'shop-3',
      name: '으능정이약국',
      distanceMeters: 650,
      hours: '09:30 ~ 19:30',
      address: '대전 중구 중교로 45',
      phone: '042-333-4455',
      parcel: true,
    ),
    ShopPharmacy(
      id: 'shop-5',
      name: '선화동건강약국',
      distanceMeters: 1350,
      hours: '08:00 ~ 23:00',
      address: '대전 중구 선화로 30',
      phone: '042-555-6677',
      parcel: true,
    ),
  ];

  static ShopPharmacy? pharmacyById(String? id) =>
      pharmacies.where((pharmacy) => pharmacy.id == id).firstOrNull;

  static ShopPharmacy? pharmacyByName(String? name) =>
      pharmacies.where((pharmacy) => pharmacy.name == name).firstOrNull;

  static List<ShopProduct> inCategory(String id) =>
      products.where((product) => product.categories.contains(id)).toList()
        ..sort((a, b) => a.name.compareTo(b.name));

  static List<ShopProduct> purchasable() =>
      products.where((product) => product.kind.purchasable).toList()
        ..sort((a, b) => a.name.compareTo(b.name));

  static List<ShopProduct> searchPurchasable(String query) {
    final needle = query.replaceAll(' ', '');
    if (needle.isEmpty) return const [];
    return purchasable()
        .where(
          (product) => '${product.name}${product.summary}'.replaceAll(' ', '').contains(needle),
        )
        .toList();
  }
}
