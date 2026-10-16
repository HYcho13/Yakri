# 연결된 iPhone 개발용 릴리즈 — 2026-10-15

## 설치 결과

- 대상: 유선 연결된 ‘조혜연’ iPhone 17 Pro, iOS 26.6.2, 기기 ID 끝 `401C`.
- 현재 작업 트리의 Flutter 앱을 iOS release `1.0.0(5)`로 빌드하고 기존 YakRi `1.0.0(1)` 위에 업데이트 설치했다. 앱 제거와 데이터 초기화는 수행하지 않았다.
- `devicectl device install app` 성공(`databaseSequenceNumber=1936`), 설치 목록에서 `kr.ac.daelim.yakri.yakriPatient` 버전 `1.0.0(5)` 확인.
- 첫 원격 실행은 기기에서 개발자 신뢰가 없어 거부됐다. 사용자가 기기에서 개발자를 신뢰하고 YakRi 아이콘으로 앱이 열리는 것을 직접 확인했다. 이후 `devicectl` 원격 실행은 같은 서명/신뢰 오류를 반환했으며 프로세스 목록 조회는 CoreDevice 초기화 시간 초과로 확인하지 못했다. 따라서 실행 근거는 사용자 확인이며 자동화된 지속 실행/화면별 조작 검사 근거는 없다.

## 빌드와 검증

- `dart format --output=none --set-exit-if-changed lib test integration_test`: 기존 미포맷 OCR 저장소 파일 2개를 포맷한 뒤 분석을 진행했다.
- `flutter analyze --no-pub`: 문제 없음.
- `flutter test --no-pub`: 289개 통과.
- `flutter build ios --release --no-pub --build-number=5 --dart-define-from-file=.env.auth.json`: 성공, 앱 86.2MB.
- `codesign --verify --deep --strict`: 성공. 내장 개발 프로비저닝에 대상 UDID 포함 확인. 프로파일 만료는 **2026-10-16 18:24:23 KST**.
- 현재 작업 트리에는 다른 진행 작업의 커밋되지 않은 OCR·문서·카탈로그 변경이 포함돼 있다. 이번 설치는 해당 작업 트리의 빌드이며 Git 태그/스토어 릴리즈가 아니다.

## 다음 확인

- 사용자 계정 로그인 유지, 카메라 OCR, 다품목 검색·문의, 담당자 응답과 서명 열람·삭제는 이 설치에서 아직 조작 검증하지 않았다.
- 10월 16일 18:24 KST 이후 또는 다음 발표 전에는 개발 서명 갱신과 재설치가 필요하다.
