# Supabase backend

- `migrations/`: Supabase CLI로 생성한 순차 마이그레이션만 저장합니다.
- `functions/`: 민감한 서버 로직과 공공데이터 동기화 Edge Function을 저장합니다.
- `seed/`: 개인정보가 없는 로컬 개발 데이터만 저장합니다.

아직 원격 프로젝트와 연결하지 않았습니다. 스키마 구현 전 `docs/ARCHITECTURE.md`, `docs/LEGAL_GUARDRAILS.md`, `contracts/openapi.yaml`을 함께 검토합니다.

현재 `profiles`와 `user_agreements` 마이그레이션은 로컬 검토용으로만 작성되어 있으며 원격 프로젝트에는 적용하지 않았습니다. 적용 전 `supabase db push --dry-run`과 RLS 허용·차단 테스트가 필요합니다.

필수 원칙:

- 노출 테이블은 모두 RLS를 사용합니다.
- `TO authenticated`만으로 끝내지 않고 사용자 또는 약국 소유권 조건을 추가합니다.
- UPDATE 정책에는 `USING`과 `WITH CHECK`를 모두 둡니다.
- service-role 키는 앱·PWA에 절대 포함하지 않습니다.
- 실제 마이그레이션 파일은 `supabase migration new`로 생성합니다.
