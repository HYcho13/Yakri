# Yakri Patient App

환자가 처방약 조제 상담 가능 여부를 주변 참여 약국에 문의하는 Flutter 앱입니다.

## 계층

- `app/`: 앱 부팅, 라우팅, 의존성 조립
- `ui/`: View, ViewModel, 공통 테마와 위젯
- `domain/`: 불변 도메인 모델과 Use Case
- `data/`: Repository, 외부 서비스, API 모델

화면에서 네트워크 또는 Supabase를 직접 호출하지 않습니다.

## 인증 설정

앱에는 비밀키를 저장하지 않습니다. 이 작업 공간에서는 웹 앱과 같은 Supabase 프로젝트의 공개 URL·publishable key를 로컬 실행 설정으로 복사합니다.

```bash
cd apps/patient_app
dart run tool/sync_web_auth_config.dart
flutter run --dart-define-from-file=.env.auth.json
```

`sync_web_auth_config.dart`는 `../pharmacy_portal/.env.local`의 공개 연결 값만 읽어 Git에서 제외되는 `.env.auth.json`을 만듭니다. iOS/Android 빌드에도 `--dart-define-from-file=.env.auth.json`을 붙여야 합니다. 웹 설정 파일이 없는 환경에서는 같은 두 키(`SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`)를 `.env.auth.json`에 직접 넣습니다. 설정이 없으면 온보딩과 인증 화면만 확인할 수 있고 회원가입과 로그인 요청은 전송되지 않습니다. secret/service-role key는 앱에 전달하지 않습니다.

2026-10-01부터 증상 검색은 잠정 중단되었습니다. Debug·release 모두 실제 앱 진입점에서 Repository를 주입하지 않으며 이전 `ENABLE_SYMPTOM_SEARCH=true`도 재개하지 않습니다. 서버는 `503 feature_under_review`를 반환합니다. 홈에서는 약품 선택 없이 `주변 약국 빠르게 찾기`로 공개 약국 위치를 탐색합니다. 재개 조건은 [법 준수 기준](../../docs/LEGAL_COMPLIANCE.md)과 [인계 보드](../../docs/AI_HANDOFF.md)의 DEC-006을 따릅니다.

실기기용 release 빌드 예시(로컬 Apple 개발자 서명 설정 필요):

```bash
flutter build ios --release --dart-define-from-file=.env.auth.json
```

서버 연결과 로그인 오류 처리를 실제 기기/시뮬레이터에서 확인할 때는 아래 검사를 실행합니다. 존재하지 않는 계정으로 로그인하므로 계정은 생성되지 않습니다.

```bash
flutter test -d <device-id> integration_test/auth_connection_test.dart \
  --dart-define-from-file=.env.auth.json
```

이메일 확인 링크가 앱으로 돌아오도록 Supabase Auth의 허용 Redirect URL과 iOS·Android에 아래 주소를 동일하게 등록합니다.

```text
kr.ac.daelim.yakri://login-callback/
```

원격 Auth 설정의 저장소 기준값은 `backend/supabase/config.toml`입니다. 적용 전에는 반드시 `supabase config diff`로 다른 원격 설정이 변경되지 않는지 확인합니다.

## 검사

앱 안의 약관·처리방침은 `backend/supabase/functions/legal/documents.ts`의 문구로 생성합니다. 공개 문서를 수정한 뒤 앱에도 같은 버전을 반영하려면 이 디렉터리에서 실행합니다.

```bash
dart tool/sync_legal_documents.dart
dart format lib/ui/core/legal_documents.g.dart
```

생성된 `legal_documents.g.dart`를 직접 수정하지 않습니다. 동의 문서 버전이 바뀌면 `RequiredAgreementVersions`도 함께 갱신합니다.

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

`patient_core_flow_test.dart`는 Fake Repository를 사용해 기기에서 UI 이동을 검사하는 영구 통합 테스트입니다. 실제 Supabase·약국 계정·카메라 OCR E2E 검증을 대신하지 않습니다. 인증 연결 검사는 위 `auth_connection_test.dart`, 실제 운영 흐름은 출시 체크리스트의 별도 QA를 따릅니다.

```bash
flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/patient_core_flow_test.dart \
  -d <physical-device-id>
```

iOS OCR은 Apple Vision, Android OCR은 ML Kit 한국어 모델을 사용하는 온디바이스 구현입니다. iOS의 ML Kit 의존성은 제거했고 Apple Silicon Simulator 설치·실행도 검증했습니다. 실제 촬영 품질·개인정보 제외·임시파일 삭제는 양쪽 OS 실기기에서 별도로 확인해야 합니다. 출시 상태는 [출시 체크리스트](../../docs/RELEASE_CHECKLIST.md)를 따릅니다.

## 지도와 앱 표시 이름

지도는 `KAKAO_NATIVE_APP_KEY`가 주입되고 SDK 초기화에 성공하면 Kakao Maps를 사용하며, 키 미설정·SDK 오류 시 OSM 대체 표시를 유지합니다. Native 키와 서버의 Kakao Local REST 키는 별개입니다. 플랫폼 등록·기기 표시 QA는 [아키텍처](../../docs/ARCHITECTURE.md)를 확인합니다. `sync_web_auth_config.dart`는 `.env.auth.json` 전체를 공개 인증 값 두 개로 덮어씁니다. 기존 Native 지도 설정이 있으면 로컬에서 보존한 뒤 복원하고 빌드합니다. 키 값은 문서·채팅·로그에 기록하지 않습니다.

홈 화면 앱 이름은 한국어 `약리`, 기본·다른 언어 `YakRi`입니다. 라이트·다크 아이콘은 같은 캡슐 painter에서 생성하며 외관은 OS/런처 설정을 따릅니다. 공식 품목 정보는 [약품 사진과 공식 품목 정보 정책](../../docs/LEGAL_COMPLIANCE.md#54-약품-사진과-공식-품목-정보)에 따라 제공합니다.

### 졸업 프로젝트 문의 연결

현재 시연 빌드는 `YAKRI_DEMO_MODE=true`를 기본으로 사용합니다. 모든 등록 약국 중 반경 내 약국 한 곳을 직접 선택해 문의를 DB에 저장하고, 앱과 같은 계정으로 웹 `#/inbox`에서 수신 확인합니다. 사용자 화면은 일반 문의 용어를 사용합니다. 실제 약국의 가입·승인이나 재고 응답과는 별도입니다. 실운영 빌드는 `--dart-define=YAKRI_DEMO_MODE=false`를 명시하세요.
