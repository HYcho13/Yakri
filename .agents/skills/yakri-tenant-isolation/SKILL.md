---
name: yakri-tenant-isolation
description: "YakRi 멀티테넌트 약국·사용자·관리자 권한 격리 및 보안 검증 스킬. RLS 정책, SECURITY DEFINER RPC, View, Realtime, Storage, Edge Function(verify_jwt=false 포함) 인증·인가 변경이나 OWASP API Security(BOLA/BFLA) 감사 시 활성화한다."
---

# YakRi Tenant Isolation & API Security (`yakri-tenant-isolation`)

## 적용 조건 및 활성화 대상
- `backend/supabase/migrations/*.sql`, `backend/supabase/functions/*/index.ts`, `backend/supabase/config.toml`을 작성·수정·감사할 때 활성화합니다.
- 일반 사용자, 프로젝트 QA 담당자, 실제 승인 약사(`yakri_private.pharmacist_access`), 지정 관리자(`review_admins`) 간 데이터 접근 경계를 검증할 때 사용합니다.
- 함께 참고할 공식 스킬: `.agents/skills/supabase/SKILL.md`, `.agents/skills/supabase-postgres-best-practices/SKILL.md`.

## 필수 참조 문서 (SSOT)
- 최상위 보안 규칙: [`AGENTS.md`](../../../AGENTS.md#4-보안과-개인정보)
- 역할·계정·검토 경계: [`docs/ARCHITECTURE.md`](../../../docs/ARCHITECTURE.md#역할계정검토-경계)
- 접근 통제 기준: [`docs/LEGAL_COMPLIANCE.md`](../../../docs/LEGAL_COMPLIANCE.md#44-보안과-접근-통제)
- Edge 설정: [`backend/supabase/config.toml`](../../../backend/supabase/config.toml)
- 기존 권한 회귀 테스트: [`backend/supabase/tests/`](../../../backend/supabase/tests/)

## 업무 절차
1. **역할 경계 매핑:** 대상 테이블·RPC·View·Edge Function·Realtime 채널이 어느 역할(비로그인 `anon`, 본인 환자, 소속 승인 담당자, 지정 관리자, `service_role`)에 열려야 하는지 표로 확정합니다.
2. **DB 계층 점검:**
   - 노출 스키마(`public`) 모든 테이블에 `ENABLE ROW LEVEL SECURITY`와 명시적 소유권/소속 조건을 적용합니다.
   - `yakri_private` 테이블은 `REVOKE ALL FROM public, anon, authenticated` + RLS 방어심층을 유지합니다.
   - View는 `WITH (security_invoker = true)` 또는 비노출 스키마 격리를 확인합니다.
   - `SECURITY DEFINER` 함수는 `SET search_path = ''`, 호출자 세션(`auth.uid()`), 활성 프로필, 소속 약국 범위(`inventory_allowed`/`can_handle_pharmacy`/`is_review_admin`)를 매 호출마다 재검증합니다.
3. **Edge Function 점검 (`verify_jwt = false` 필수 감사):**
   - `config.toml`에서 게이트웨이 JWT 검증이 비활성화된 모든 함수는 핸들러 최상단에서 `getUser` + 활성 세션/프로필/소속 권한 또는 서버 전용 스케줄러 시크릿을 검증하는지 확인합니다.
   - 요청 본문의 `user_id`/`pharmacy_id`를 신뢰하지 않고 서버 권한 테이블과 대조합니다(OWASP API1:2023 BOLA / API5:2023 BFLA).
4. **클라이언트 세션 전환 점검:** 계정 전환·로그아웃·권한 철회 시 메모리 캐시, 진행 중 비동기 응답(요청 세대 번호), Realtime 구독, 로컬 초안을 즉시 폐기하는지 확인합니다.
5. **음성(차단) 테스트 실행:** 일반 사용자, 미승인 담당자, **다른 약국 소속 담당자**, 만료/비활성 세션으로 각각 접근을 시도해 `401`/`403`/`42501`/0행 차단을 증명합니다.

## 프로젝트별 불변 조건
- 사용자가 수정 가능한 `user_metadata`를 권한 판단에 절대 사용하지 않습니다.
- 공개 클라이언트는 publishable key만 사용하며 secret/service-role 키를 포함하지 않습니다.
- 프로젝트 시연 약국 접근 권한과 실제 약사 면허·소속 승인 권한을 혼동하거나 자동 승격하지 않습니다.
- 관리자는 자기 신청을 승인할 수 없으며, 민감 증빙·서명 열람은 사유 입력과 비노출 감사 이력을 남깁니다.
- 이미 적용된 마이그레이션 파일을 덮어쓰지 않고 새 마이그레이션으로 추가합니다.

## 금지 사항
- `TO authenticated` 단독 정책(소유권/약국 소속 조건 누락)이나 deprecated `auth.role()` 사용을 금지합니다.
- 클라이언트 입력으로 DB 호스트, SQL, 자격 증명, 타인 `owner_id`, Storage 경로를 수용하지 않습니다.
- 비밀번호, 토큰, 서비스 키, 처방전 원문, 면허 원문을 로그·문서·오류 응답에 남기지 않습니다.

## 검증 방법
- pgTAP: `backend/supabase/tests/database/*.sql`
- SQL 권한 회귀: `backend/supabase/tests/staff_only_receipt.sql`, `staff_response_bridge.sql`, `pharmacist_manual_review.sql`, `consent_signature_evidence.sql`, `pharmacy_inventory_step1.sql`, `admin_operations_and_support.sql`
- Deno Edge 테스트: `backend/supabase/functions/*` 및 `backend/notifications/*_test.ts`

## 완료 기준
- 긍정(허용 역할) 테스트와 부정(일반 사용자·타 약국 담당자·미승인·비인증 차단) 테스트가 모두 `PASS`했습니다.
- OWASP API1(BOLA), API2(Broken Auth), API5(BFLA), MASVS 저장소/인증 경계 위반이 없습니다.
