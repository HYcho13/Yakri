---
name: yakri-cost-observability
description: "YakRi 성능·지연·요청 병합·DB 쿼리 효율·Realtime 연결 및 운영비 실측 스킬. 약품 검색 요청 병합, 번들 최적화, Postgres 쿼리 튜닝, k6 로컬/QA 부하 계측 및 운영비 추정 시 활성화한다."
---

# YakRi Cost & Observability (`yakri-cost-observability`)

## 적용 조건 및 활성화 대상
- 웹 번들/코드 스플리팅(`apps/pharmacy_portal/src/App.tsx`), 동일 브라우저 약품 검색 요청 병합(`patientRepository.ts`), DB 쿼리 인덱스/EXPLAIN 최적화(`backend/supabase/`), Realtime 연결 관리, 로컬/승인 QA k6 성능 실험 및 실제 사용량 기반 운영비 산정 시 활성화합니다.
- 함께 참고할 공식 스킬: `.agents/skills/supabase-postgres-best-practices/SKILL.md`, `.agents/skills/react-best-practices/SKILL.md` *(Vite SPA 적용 규칙 한정)*.

## 필수 참조 문서 (SSOT)
- 검색 요청 병합 구현: [`apps/pharmacy_portal/src/features/patient/patientRepository.ts`](../../../apps/pharmacy_portal/src/features/patient/patientRepository.ts#L47-L63)
- 운영비 가설 및 미측정 경계: [`docs/reports/PROFESSOR_FEEDBACK_ACTION_REPORT.md`](../../../docs/reports/PROFESSOR_FEEDBACK_ACTION_REPORT.md#웹-도우미와-생활케어-후속)
- 과거 쿼리 타임아웃 해결 기록: [`docs/reports/STAFF_LISTING_TIMEOUT_FIX_2026-10-15.md`](../../../docs/reports/STAFF_LISTING_TIMEOUT_FIX_2026-10-15.md)

## 업무 절차
1. **기존 최적화 보존:** `SupabasePatientRepository.searches` Map 기반 **동일 브라우저 내 약품 검색 동시 요청 병합**과 웹 화면 지연 로딩(`lazy`), 숨김 탭·백그라운드 폴링 중지 로직을 훼손하지 않습니다.
2. **지표 분리 계측:** 성능·비용 측정 시 아래 지표를 분리 기록합니다.
   - 공개 조회 요청량 (`search_medicines`, `list_nearby_participating_pharmacies`, `list_pharmacy_regions`)
   - 인증 및 문의·응답 쓰기 요청량 (`demo_inquiries`, `inventory_commit` 등)
   - `P50 / P95 / P99` 응답 지연 및 오류율
   - 중복 요청 감소율(동시 검색 병합 효과) 및 캐시 효율
   - DB `EXPLAIN (ANALYZE, BUFFERS)` 쿼리 실행 시간
   - Realtime 동시 연결 수 및 폴링 주기 영향
   - 실제 측정 호출량 기준 Supabase / Cloudflare Pages·Workers 운영비 추정
3. **안전한 부하 실험 경계:** 부하·성능 스크립트(k6 등)는 반드시 **로컬 Docker Supabase 또는 별도 승인된 전용 QA 환경**에서만 실행합니다.
4. **변경 정당화:** 새 캐시 계층(Redis 등), 상태 관리 라이브러리, 유료 플랜 증설은 실측 병목과 기존 구조의 한계가 입증될 때만 제안합니다.

## 프로젝트별 불변 조건
- 실제 측정 원자료 없이 성능 향상률, 지연 단축률, 비용 절감률(%)을 주장하지 않습니다.
- 동일 브라우저 요청 병합의 범위(단일 브라우저 세션 내 동시 중복 감소)를 전체 서버 캐시나 피크 트래픽 해결로 과장하지 않습니다.

## 금지 사항
- **운영(Production) 서버 또는 공개 배포본(`yakri-demo.pages.dev` 및 운영 Supabase)을 대상으로 부하 테스트(k6 등)를 절대 수행하지 않습니다.**
- 사전 승인 없이 유료 모니터링/APM/인프라 증설 과금을 발생시키지 않습니다.

## 검증 방법
- 요청 병합 단위 테스트: `apps/pharmacy_portal/src/features/patient/patientRepository.test.ts`
- 번들 크기 확인: `apps/pharmacy_portal` `npm run build` 청크 출력 비교
- 로컬 DB 쿼리: `EXPLAIN (ANALYZE, BUFFERS)` on `search_medicines`, `list_nearby_participating_pharmacies`, 담당자 문의 목록 RPC
- 부하 계측(승인된 로컬/QA): `k6` 시나리오 실행 결과 JSON 저장

## 완료 기준
- 모든 성능·비용 주장이 실제 실행 환경·명령·원자료 수치와 함께 기록되었고, 기존 요청 병합 및 폴링 절제 회귀 테스트가 `PASS`했습니다.
