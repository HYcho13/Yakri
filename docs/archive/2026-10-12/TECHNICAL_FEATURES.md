> 보관 시점: 2026-10-12 문서 정리 전 작업 사본. 당시 판단·실패·수치를 보존한 기록이며 현재 상태는 [문서 안내](../../README.md)를 따른다. 상대 링크만 새 위치에 맞게 조정했다.

# YakRi 주요 기술 특징과 데이터 근거

## 최신 구현과 기록의 범위 (2026-10-05 문서 대조)

- 아래 22,045약품·25,820약국 수치는 09월 원천/DB 검증 기록이며 10-05 원격 재조회 결과가 아니다. 낱알 사진은 별도 [전수 사진 보고서](../../reports/MEDICINE_PHOTO_AUDIT_2026-09-26.md)의 27,411품목 스냅샷을 사용한다.
- 앱 OCR은 iOS Apple Vision·Android ML Kit 한국어, 지도는 Kakao 네이티브 기본·OSM 대체다. 앱 공개 약국 지도는 반경당 최대 50곳, 아래 웹 목록은 최대 30곳으로 대상 화면이 다르다.
- 증상 검색은 10-01 이후 잠정 중단이다. 낱알 사진 연결을 상품 포장 사진 확보로 계산하지 않는다. 공통 포장 manifest는 0품목이며 [제공처 검토](../../reports/MEDICINE_PACKAGE_PHOTO_BULK_REVIEW.md)의 사용 조건을 먼저 확인한다.
- 웹 배포 방식은 초기 대시보드 ZIP 업로드 이후 Wrangler Direct Upload로 이어졌다. 10-01 최종 기록은 서비스 워커 v18·웹 72개 검사와 `22a31e47.yakri-demo.pages.dev` 배포다. 실제 현재 공개 버전은 재조회하지 않았다.
- 웹 약관은 내부 JSON 렌더, 환자 검색은 로그인·현재 필수 동의 확인 후 표시한다. 날짜별 근거는 [완료 상세 기록](../AI_HANDOFF_COMPLETED_2026-09-17_2026-10-02.md), 미완료 QA는 [출시 체크리스트](../../RELEASE_CHECKLIST.md)에 있다.


> 데이터 확보량 기준일: 2026-09-22. 아래 건수는 이 날짜의 YakRi 연결 DB 조회 결과이며, 전국의 모든 의약품·약국을 보유한다는 뜻이 아니다. 웹 배포 기록 기준일은 2026-09-24다.

## 서비스 구조

| 영역 | 구현과 역할 |
| --- | --- |
| 환자 앱 | Flutter로 iOS·Android 화면을 공유한다. 처방전 인식은 기기 내 OCR을 우선 사용하고, 사용자가 인식 결과를 확인한다. |
| 웹 | React·TypeScript·Vite로 서비스 소개, 환자용 검색, 약국 포털을 제공한다. 설치형 PWA 리소스와 반응형 레이아웃을 포함한다. 정적 웹은 Cloudflare Pages `yakri-demo`에 배포한다. |
| 백엔드 | Supabase PostgreSQL·PostGIS로 약품/약국/문의 데이터를 관리하고, Auth·RLS로 접근을 제한한다. 문의·응답에 Realtime과 Edge Functions를 사용한다. 공개 검색 RPC는 호출자 권한으로 실행한다. |
| 위치 검색 | 브라우저 위치 또는 선택한 지역 중심을 기준으로 주변 약국을 거리순으로 조회한다. 화면은 최대 30곳을 보여준다. 거리는 직선거리이며 재고·영업 상태의 증거가 아니다. |
| 디자인·모션 | 공유 토큰과 재사용 컴포넌트를 사용한다. 웹의 화면 전환·결과 등장·버튼 피드백은 CSS로 구현하고 `prefers-reduced-motion`을 존중한다. |

## Cloudflare Pages를 선택한 이유와 실제 작업

YakRi 웹은 Vite가 생성한 정적 파일을 제공하므로 별도 웹 서버를 운영하지 않아도 된다. 운영 도메인과 호스팅이 정해지지 않은 단계에서 즉시 공유할 수 있는 `pages.dev` 주소가 필요했고, 로컬 빌드 결과물을 ZIP으로 올리는 [Pages Direct Upload](https://developers.cloudflare.com/pages/get-started/direct-upload/)가 현재 작업 방식에 맞았다. [Cloudflare 문서](https://developers.cloudflare.com/pages/functions/pricing/)에 따르면 Functions를 호출하지 않는 정적 파일 요청은 무료·유료 플랜 모두에서 무료이며 요청 수 제한이 없다. 이 설명은 YakRi 계정의 실제 청구 내역을 확인했다는 뜻은 아니다.

| 항목 | YakRi에서 한 일 |
| --- | --- |
| 프로젝트와 주소 | Cloudflare 계정을 인증한 뒤 Pages Direct Upload 프로젝트 `yakri-demo`를 만들고 [`https://yakri-demo.pages.dev/`](https://yakri-demo.pages.dev/)를 공개 주소로 사용한다. 별도 구매 도메인은 아직 연결하지 않았다. |
| 배포 대상 | `apps/pharmacy_portal`의 React·TypeScript 웹을 `npm run build`로 `dist`에 빌드한다. 서비스 소개, 환자용 웹, 약국 포털, PWA 매니페스트와 서비스 워커를 같은 정적 배포에 포함한다. |
| 배포 방법 | 로컬 빌드 파일을 ZIP으로 묶어 Cloudflare 대시보드에서 **Production** 배포로 직접 업로드한다. 2026-09-24 소개 화면 리팩터링 배포에서는 `7/7 files uploaded`와 `Success!`를 확인했다. |
| 공개 검증 | 2026-09-24 배경 통일 배포에서 공개 `/sw.js`의 캐시 버전 `v8`, 공개 HTML의 JS·CSS 파일명과 로컬 빌드의 일치, 공개 CSS의 라이트·다크 배경값을 확인했다. 소개 화면 리팩터링 당시에는 Chrome에서 새 소개 화면도 확인했다. |
| 복구 | 변경 전 소스와 배포 ZIP을 [`design/rollback/2026-09-24-web-editorial-v1/`](../../../design/rollback/2026-09-24-web-editorial-v1)에 보관했다. Cloudflare의 [Rollbacks](https://developers.cloudflare.com/pages/configuration/rollbacks/) 기능은 성공한 이전 프로덕션 배포로 되돌릴 수 있다. |

Cloudflare의 현재 역할은 **웹 정적 파일 호스팅과 배포**다. 약품·약국·문의 데이터, 인증, 접근 정책, Edge Functions는 Supabase에서 처리한다. YakRi 서비스 워커는 웹 프로젝트의 코드이며 Cloudflare Pages Functions·Workers·KV·R2는 이 배포에 설정하지 않았다. Direct Upload 프로젝트는 같은 프로젝트를 나중에 Git 연동 방식으로 전환할 수 없으므로, 자동 배포가 필요해지면 [Wrangler를 이용한 Direct Upload 자동화](https://developers.cloudflare.com/pages/get-started/direct-upload/) 또는 새 Git 연동 프로젝트를 검토해야 한다.

## 공식 데이터 원천과 신뢰 범위

| DB 데이터 | 1차 원천과 수집 방법 | 신뢰할 수 있는 부분 | 이 데이터만으로 알 수 없는 부분 |
| --- | --- | --- | --- |
| 약품 | [건강보험심사평가원 2026-09-01 약제급여목록표](https://www.hira.or.kr/bbsDummyKR.do?pgmid=HIRAA030014050000&brdScnBltNo=4&brdBltNo=1709)의 공개용 XLSX를 정규화·적재. [컬럼 매핑과 원본 SHA-256](../../HIRA_MEDICINE_COLUMN_MAPPING.md) 기록. | 해당 시행월 급여목록의 제품명, 9자리 제품코드, 공식 주성분코드·명칭과 업체명. 원본 헤더·코드·중복을 배치 전에 검증한다. | 국내 허가 의약품 전체 목록, 현재 판매·재고·조제 가능 여부, 대체조제 적합성. 급여목록의 금액은 YakRi DB에 적재하지 않는다. |
| 약국 | [공공데이터포털의 건강보험심사평가원 약국정보서비스](https://www.data.go.kr/data/15001673/openapi.do)의 `getParmacyBasisList`를 [수집 스크립트](../../../scripts/pharmacy_directory/fetch_pharmacies.py)로 페이지별 조회·정규화. | 심평원에 신고된 약국의 기본 명칭·주소·전화번호·좌표. 출처 ID로 중복 제거하고 필수 이름·주소·좌표가 없는 항목은 제외한다. | 전화번호의 현재 연결 여부, 영업시간, 실제 참여·문의 응답, 특정 의약품 재고. 제공기관도 신고 정보를 기준으로 작성했다고 명시한다. |

공식 기관의 기준정보를 사용하므로 **원천과 코드의 추적성은 높다**. 그러나 갱신 시차, 신고 내용의 변경, 정규화 과정의 제외 조건이 있다. 앱은 약국에 방문하기 전 전화로 영업·상담 가능 여부를 확인하도록 안내한다.

## 확보량과 계산 기준

| 지표 | 분자 / 분모 | 결과 | 의미 |
| --- | ---: | ---: | --- |
| 약품 원본 행의 DB 적재 | 22,045 / 22,045 | 100.0% | **2026-09-01 급여목록 파일 내부 적재율**. DB 제품코드도 22,045개 모두 고유하며 공식 성분코드 매핑이 있다. 국내 전체 의약품 포괄률이 아니다. |
| 약국 정규화 CSV의 DB 적재 | 25,820 / 25,820 | 100.0% | **수집·정규화된 파일 내부 적재율**. API 원 응답의 `totalCount`와 제외·중복 건수는 보존되지 않아 전국 약국 포괄률과 원 응답 대비 수집 성공률은 계산할 수 없다. |
| 약국 전화번호 필드 확보 | 24,843 / 25,820 | 96.2% | 번호가 비어 있지 않은 비율. 977곳(3.8%)은 번호가 없으며, 확보된 번호도 통화 가능성을 개별 확인한 값은 아니다. |
| 약국 위치 필드 확보 | 25,820 / 25,820 | 100.0% | 정규화된 약국의 좌표 보유율. 좌표 없는 원 응답은 수집 단계에서 제외되므로 원천 API의 좌표 완전성을 뜻하지 않는다. |

약품 DB 버전은 `2026-09`, 약국 DB 버전은 `HIRA-PHARMACY-2026-09`다. 약국 데이터의 마지막 일괄 동기화 시각은 **2026-09-18 14:19:42 UTC**다. 수치는 DB의 `medicines`, `pharmacies` 건수·고유 출처 ID·비어 있지 않은 전화번호·위치 필드를 읽어 확인했다. 다음 수집 때에는 API `totalCount`, 원 응답 수, 필수값 누락 수, 중복 제외 수를 배치 로그로 보존해야 원천 대비 성공률을 계산할 수 있다.

### 시연 데이터 경계

현재 약국 25,820곳의 `is_participating` 표시는 해커톤 시연을 위해 일괄 설정한 값이다. **실제 YakRi 가입, 약국의 동의, 실시간 문의 응답을 검증한 값이 아니다.** 웹은 목록을 시연용이라고 표시한다. 이 표시는 후속 해커톤 시연을 위해 유지하되, 실제 운영 참여 수치로 인용해서는 안 된다.
