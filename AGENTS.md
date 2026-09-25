# Yakri 개발 공통 규칙

이 문서는 사람과 Codex, Claude, Gemini 등 모든 AI 개발자가 작업 전에 반드시 읽는 최상위 규칙입니다.

## 1. 단일 진실 공급원

- 제품 범위와 일정: `docs/PROJECT_PLAN.md`
- 기술 구조와 데이터 경계: `docs/ARCHITECTURE.md`
- 법 준수와 의료 안전 제한: `docs/LEGAL_COMPLIANCE.md`
- 진행 상황과 인계: `docs/AI_HANDOFF.md`
- 문제 원인·해결·재발 방지 기록: `docs/TROUBLESHOOTING.md`
- API 계약: `contracts/openapi.yaml`
- 디자인 값: `design/tokens/tokens.json`

같은 내용을 여러 문서에 복제하지 않습니다. 변경이 필요하면 해당 책임 문서 한 곳만 수정하고 다른 문서에서는 링크합니다.

## 2. 작업 절차

1. 시작 전 `AI_HANDOFF.md`의 `진행 중` 표에 작업 범위와 수정 예정 경로를 적습니다.
2. 기존 사용자 변경을 덮어쓰지 않습니다.
3. 한 작업은 한 기능 또는 한 문제만 다룹니다.
4. 완료 후 포맷, 정적 분석, 테스트를 실행합니다.
5. `AI_HANDOFF.md`에 변경 파일, 검증 결과, 남은 위험, 다음 담당자를 기록합니다.

## 3. 아키텍처

- Flutter는 `UI(View/ViewModel) -> Domain -> Data(Repository/Service)` 의존 방향을 지킵니다.
- 화면에서 Supabase SDK나 HTTP를 직접 호출하지 않습니다.
- React는 기능 단위 폴더와 공통 컴포넌트를 분리합니다.
- 앱과 포털의 데이터 형식은 `contracts/` 계약을 먼저 수정한 뒤 구현합니다.
- 디자인 값은 하드코딩하지 않고 `design/tokens/`와 각 앱의 테마 계층을 사용합니다.

## 4. 보안과 개인정보

아래는 `docs/LEGAL_COMPLIANCE.md`의 개발용 요약입니다. 충돌하거나 해석이 필요한 경우 해당 문서가 우선합니다.

- 비밀번호, DB 비밀번호, secret/service-role 키, OAuth secret을 코드·문서·로그에 남기지 않습니다.
- 공개 클라이언트에는 publishable key만 사용합니다.
- 노출 스키마의 모든 테이블은 RLS를 켜고 소유권 조건을 포함합니다.
- 권한 판단에 사용자가 수정 가능한 `user_metadata`를 사용하지 않습니다.
- 처방전 OCR은 온디바이스 우선이며 원본 이미지는 기본적으로 서버에 저장하지 않습니다.
- 위치는 약국에 정확한 좌표로 전송하지 않고 문의 반경 계산에만 사용합니다.
- 운영 로그에 처방전 내용, 약품명과 사용자 식별자를 한 줄에 함께 기록하지 않습니다.

## 5. 의료·법적 표현

아래는 `docs/LEGAL_COMPLIANCE.md`의 개발용 요약입니다. 기능 범위 변경 전에는 해당 문서를 먼저 갱신합니다.

- 서비스는 약을 추천하거나 대체조제를 확정하지 않습니다.
- `대체 가능` 대신 `약사 상담 가능`, `조제 가능 여부 확인 필요`를 사용합니다.
- 재고 표시는 `약국 직접 응답`과 응답 시각·만료 시각을 함께 표시합니다.
- 응답이 만료되면 `재확인 필요`로 바꿉니다.
- 가격 비교, 결제, 배송, 유료 순위, 자동 약국 배정은 MVP에 추가하지 않습니다.

## 6. 품질 기준

- 새 비즈니스 로직에는 단위 테스트를 추가합니다.
- 핵심 사용자 흐름에는 위젯 또는 통합 테스트를 추가합니다.
- Flutter 완료 조건: `dart format`, `flutter analyze`, `flutter test` 통과.
- 웹 완료 조건: format, lint, typecheck, test, build 통과.
- iOS·Android와 Chrome·Safari의 핵심 흐름을 각각 확인합니다.
- 로딩, 빈 상태, 오류, 재시도, 오프라인 상태를 정상 화면과 함께 설계합니다.

## 7. 브랜치와 변경 단위

- 기본 브랜치에 직접 작업하지 않습니다.
- 브랜치 예시: `feature/prescription-ocr`, `fix/inquiry-expiry`.
- 커밋에는 목적이 드러나는 짧은 한국어 또는 영어 제목을 사용합니다.
- 큰 파일 전체 재작성보다 작은 패치를 우선합니다.
