-- 데모 전용: 전국 약국을 시연용 목록에 표시한다.
--
-- 목적
--   실제 가입 약국이 없는 동안 해커톤 시연에서 주변 약국 목록을 보여준다.
--   사용자는 시연 표식을 향후 해커톤에도 유지하기로 결정했다.
--
-- 경고
--   이 표식은 실제 가입·응답 가능 여부가 아니다. 20260923023112 마이그레이션부터
--   환자 앱의 참여 약국 수와 실제 문의 대상은 활성 약국 멤버가 있는 정식 검증 약국만 포함한다.
--   웹의 시연 목록은 별도 RPC로 계속 표시한다.
--
-- 되돌리기 안전장치
--   `verified_at`에 고정 센티넬 시각을 찍어 시연 행을 구분한다. 실제 약국이
--   정식 검증되면 이 값을 실제 검증 시각으로 교체하고 활성 멤버십을 연결한다.
--   아래 REVERT는 시연 데이터를 종료하기로 결정한 경우에만 사용한다.
--
-- 실행 위치
--   Supabase Dashboard > SQL Editor (service-role 키를 로컬에 두지 않기 위함)

-- ---------------------------------------------------------------------------
-- 1) APPLY — 전부 참여로 전환
-- ---------------------------------------------------------------------------

begin;

update public.pharmacies
set
  is_participating = true,
  verified_at = timestamptz '2026-09-21 00:00:00+00',  -- 데모 센티넬
  updated_at = now()
where discontinued_at is null
  and is_participating = false
  and verified_at is null;

-- 전환된 행 수를 확인한 뒤 commit 한다. (기대값: 25,820)
select count(*) as demo_participating
from public.pharmacies
where verified_at = timestamptz '2026-09-21 00:00:00+00';

commit;

-- ---------------------------------------------------------------------------
-- 2) VERIFY — 시연 목록과 실제 문의 대상을 따로 확인
-- ---------------------------------------------------------------------------

-- 활성 담당자가 있는 실제 문의 대상 수 (가입 약국이 없으면 0)
select public.count_nearby_participating_pharmacies(37.5663, 126.9779, 3000)
  as seoul_city_hall_3km;

-- 서울시청 반경 3km 시연용 웹 목록 (0이 아니어야 한다)
select count(*) as seoul_demo_directory
from public.list_nearby_participating_pharmacies(37.5663, 126.9779, 3000, 30);

-- ---------------------------------------------------------------------------
-- 3) OPTIONAL REVERT — 시연 목록을 끝내기로 결정한 경우에만 실행
-- ---------------------------------------------------------------------------

-- begin;
--
-- update public.pharmacies
-- set
--   is_participating = false,
--   verified_at = null,
--   updated_at = now()
-- where verified_at = timestamptz '2026-09-21 00:00:00+00';
--
-- -- 0이어야 한다.
-- select count(*) as still_demo_participating
-- from public.pharmacies
-- where verified_at = timestamptz '2026-09-21 00:00:00+00';
--
-- commit;
