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

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

실기기 핵심 흐름은 영구 통합 테스트로 실행합니다.

```bash
flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/patient_core_flow_test.dart \
  -d <physical-device-id>
```

현재 Google ML Kit 전이 바이너리는 Apple Silicon iOS 26+ Simulator용 arm64를 지원하지 않으므로 OCR을 포함한 통합 테스트는 iOS 실기기 또는 Android 실기기에서 실행합니다. 출시 상태는 [`docs/RELEASE_CHECKLIST.md`](../../docs/RELEASE_CHECKLIST.md)를 따릅니다.
