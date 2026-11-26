import 'dart:async';

import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/data/repositories/profile_repository.dart';
import 'package:yakri_patient/data/repositories/saved_pharmacy_repository.dart';
import 'package:yakri_patient/domain/models/auth_user.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';
import 'package:yakri_patient/domain/models/required_agreements.dart';

/// 로그인 화면의 "건너뛰기"로 들어가는 둘러보기 모드.
///
/// 서버 없이 화면을 확인하는 용도라 아무 데이터도 밖으로 보내지 않는다.
/// 로그인·가입은 거부하고, 로그아웃하면 다시 로그인 화면으로 돌아간다.
class PreviewAuthRepository implements AuthRepository, ProfileRepository {
  PreviewAuthRepository();

  static const previewUser = AuthUser(
    id: 'preview-guest',
    email: 'preview@yakri.local',
    emailConfirmed: true,
  );

  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _user = previewUser;

  @override
  bool get isConfigured => false;

  @override
  AuthUser? get currentUser => _user;

  @override
  Stream<AuthUser?> get authStateChanges => _controller.stream;

  @override
  Future<AuthResult> signIn({required String email, required String password}) =>
      Future.error(const AuthRepositoryException('둘러보기 중에는 로그인할 수 없어요.'));

  @override
  Future<AuthResult> signUp({required String email, required String password}) =>
      Future.error(const AuthRepositoryException('둘러보기 중에는 가입할 수 없어요.'));

  @override
  Future<void> signOut() async {
    _user = null;
    _controller.add(null);
  }

  @override
  Future<String> fetchDisplayName() async => '';

  @override
  Future<void> updateDisplayName(String name) async {}

  Future<void> dispose() => _controller.close();
}

/// 둘러보기 모드에서는 필수 동의를 받은 것으로 보고, 기록을 남기지 않는다.
class PreviewAgreementRepository implements AgreementRepository {
  const PreviewAgreementRepository();

  @override
  Future<bool> hasAcceptedRequiredAgreements() async => true;

  @override
  Future<void> acceptRequiredAgreements() async {}

  @override
  Future<List<AgreementAcceptance>> fetchAgreementHistory() async => const [];

  @override
  Future<void> withdrawRequiredAgreements() async {}
}

/// 서버 없이 검색 흐름을 확인할 수 있도록 공식 약품 몇 가지를 기기 안에 둔다.
class PreviewMedicineCatalogRepository implements MedicineCatalogRepository {
  const PreviewMedicineCatalogRepository();

  static final _synced = DateTime.utc(2026, 11, 1);

  static final items = <MedicineCatalogItem>[
    for (final (code, name, ingredient, strength, maker) in const [
      ('PV-0001', '타이레놀정500밀리그램', '아세트아미노펜', '500mg', '한국존슨앤드존슨판매'),
      ('PV-0002', '아모잘탄정5/50밀리그램', '암로디핀·로사르탄', '5/50mg', '한미약품'),
      ('PV-0003', '리피토정10밀리그램', '아토르바스타틴', '10mg', '비아트리스코리아'),
      ('PV-0004', '노바스크정5밀리그램', '암로디핀', '5mg', '비아트리스코리아'),
      ('PV-0005', '지르텍정', '세티리진염산염', '10mg', '한국유씨비제약'),
      ('PV-0006', '챔프시럽', '아세트아미노펜', '100mL', '동아제약'),
      ('PV-0007', '부루펜시럽', '이부프로펜', '90mL', '삼일제약'),
      ('PV-0008', '베아제정', '판크레아틴 외', '1정', '대웅제약'),
    ])
      MedicineCatalogItem(
        productCode: code,
        displayName: name,
        ingredientName: ingredient,
        strength: strength,
        manufacturer: maker,
        category: '일반의약품',
        mappingConfidence: 'preview',
        dataSource: '둘러보기 예시 데이터',
        dataSourceVersion: 'preview',
        syncedAt: _synced,
      ),
  ];

  @override
  bool get isConfigured => true;

  @override
  Future<List<MedicineCatalogItem>> search(String query, {int limit = 20}) async {
    final needle = query.replaceAll(' ', '').trim();
    if (needle.isEmpty) return const [];
    return items
        .where(
          (item) =>
              '${item.displayName}${item.ingredientName}'.replaceAll(' ', '').contains(needle),
        )
        .take(limit)
        .toList();
  }
}

/// 둘러보기 모드의 단골 약국은 기기에도 저장하지 않고 메모리에만 둔다.
class MemorySavedPharmacyRepository implements SavedPharmacyRepository {
  MemorySavedPharmacyRepository([this._pharmacy]);

  SavedPharmacy? _pharmacy;

  @override
  Future<SavedPharmacy?> load() async => _pharmacy;

  @override
  Future<void> save(SavedPharmacy pharmacy) async => _pharmacy = pharmacy;

  @override
  Future<void> clear() async => _pharmacy = null;
}
