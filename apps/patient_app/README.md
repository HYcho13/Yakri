# Yakri Patient App

환자가 처방약 조제 상담 가능 여부를 주변 참여 약국에 문의하는 Flutter 앱입니다.

## 계층

- `app/`: 앱 부팅, 라우팅, 의존성 조립
- `ui/`: View, ViewModel, 공통 테마와 위젯
- `domain/`: 불변 도메인 모델과 Use Case
- `data/`: Repository, 외부 서비스, API 모델

화면에서 네트워크 또는 Supabase를 직접 호출하지 않습니다.

## 인증 설정

앱에는 실제 비밀키를 저장하지 않습니다. Supabase 프로젝트의 URL과 공개용 publishable key를 실행 시 전달합니다.

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://PROJECT_REF.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

설정이 없으면 검색·온보딩 화면은 확인할 수 있지만 회원가입과 로그인 요청은 전송되지 않습니다. secret/service-role key는 앱에 전달하지 않습니다.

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
