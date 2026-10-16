# 형우 iPhone 문의함 조회 실패 — 서버 원인 및 수정

## 실제 원인

1.0.0(8) 설치 후 사용자가 ‘문의함에 연결하지 못했어요’ 화면을 제보했다. 기존 앱 수정은 통신 실패를 권한 취소로 오판하는 UI를 고쳤지만 서버 조회 지연 원인은 남아 있었다.

저장된 QA 프로젝트 담당자 계정으로 운영 API를 조회했다. 권한 문맥은 can_respond=true, 약국 목록 조회는 **12.156초 후 HTTP500 / PostgreSQL57014(쿼리 취소/시간 제한)** 실패. 해당 기기의 계정·로그 자체를 추출한 검사는 아니며 동일 API의 운영 실패를 재현한 결과다.

운영 공공 약국25,822건·문의14건. 기존 함수는 전체 약국을 조인하면서 can_handle_pharmacy를 반복 평가할 수 있었다.

## 수정과 운영 반영

`list_demo_operator_pharmacies()`에서 문의가 있는 약국 ID와 프로젝트 약국 ID를 materialized CTE로 먼저 제한한 다음 기존 can_handle_pharmacy 권한 검사를 적용했다. require_demo_operator, 승인/소속/운영 상태·폐업 제외, 대기 건수·정렬·최대100건 계약은 유지한다. 새 인덱스·스키마·계정/문의 데이터 변경 없음.

운영 마이그레이션 `20261015043905_bound_staff_pharmacy_listing` 적용 성공. 로컬 파일도 운영 버전과 일치시켰다. link/db push/이력 repair는 하지 않았다.

## 검증

- 로컬 합성 회귀: 후보 없는1,000약국 제외, 대기 건수2건, 미승인 프로젝트 약국 비노출, 폐업 약국 비노출, 미승인 계정·철회 계정 거부 통과. fixture 전부 롤백.
- 기존 project_pharmacy_link.sql은 최신 의약품 fixture가 invalid_medicine_item으로 중단돼 전체 통과로 기록하지 않는다. 해당 실패와 별개로 이번 목록 전용 검사를 추가했다.
- 운영 수정 후 동일 QA 계정: 권한1.090초 정상, **업무 약국 목록3건/3.748초 정상**, 세부 문의2건/0.491초 정상.
- 시간은 각1회 클라이언트 측 관측값이며 평균/상위 백분위/형우 기기 성능으로 일반화하지 않는다.
- QA 접속은 검사 후 해당 요청 세션을 로그아웃했다. 계정·토큰·문의 원문을 로그에 출력하지 않았다.
- 서버 수정이므로 앱 재설치 없이 새로고침으로 적용. 형우 iPhone에서 실제 재조회는 사용자 확인 대기.

## 경로

- `backend/supabase/migrations/20261015043905_bound_staff_pharmacy_listing.sql`
- `backend/supabase/tests/staff_pharmacy_listing_bound.sql`
- 운영 조회 검사 도구는 개인 QA 자격 자료를 읽으므로 `/private/tmp/yakri-staff-read-probe.py`에 두고 커밋하지 않음.
