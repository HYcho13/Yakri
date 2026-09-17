# Yakri Patient App

환자가 처방약 조제 상담 가능 여부를 주변 참여 약국에 문의하는 Flutter 앱입니다.

## 계층

- `app/`: 앱 부팅, 라우팅, 의존성 조립
- `ui/`: View, ViewModel, 공통 테마와 위젯
- `domain/`: 불변 도메인 모델과 Use Case
- `data/`: Repository, 외부 서비스, API 모델

화면에서 네트워크 또는 Supabase를 직접 호출하지 않습니다.

## 검사

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

