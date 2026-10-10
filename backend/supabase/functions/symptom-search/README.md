# 공식 효능 검색 (2026-10-01 잠정 중단)

배포 진입점은 `paused.ts`를 사용하며 GET은 `503 feature_under_review`, OPTIONS는 204를 반환한다. 인증키 조회·상위 API 호출·제품 반환은 하지 않는다. 앱 main은 debug/release 및 이전 ENABLE_SYMPTOM_SEARCH 설정과 무관하게 해당 Repository를 주입하지 않는다. 기존 설치 앱의 메뉴는 재설치 전까지 남을 수 있다. 위법 확정이 아니라 사용자 요청에 따른 공개 검토 전 임시 통제이며 DEC-006 해소와 별도 변경 전 재개하지 않는다.

아래는 보존된 검색 구현의 명세이며 현재 제공 동작이 아니다.

공식 명세: https://www.data.go.kr/data/15075057/openapi.do

- `MFDS_EASY_DRUG_SERVICE_KEY`: 해당 API 활용 승인 인증키. 서버 secret으로만
  설정한다. 저장소·앱·로그에 포함하지 않는다.
- `GET /functions/v1/symptom-search?symptom=두통`: 고정된 20개 단어만 허용한다.
- 효능 필드 검색 후 해당 단어가 실제 효능에 포함된 행만 반환한다. 최대 2,000개
  원천 행을 모두 읽고 약품명순으로 정렬한다. 전체 조회 불가·원천 오류는 503이며
  빈 결과로 바꾸지 않는다.
- 사용자 정보나 증상 이력을 저장하지 않는다. 제품 정보만 인스턴스 메모리에 최대
  1시간 캐시하며 조회 시각을 유지한다. 같은 검색의 동시 요청을 합친다. 인스턴스
  간 할당량 제한은 없으므로 공개 전 호출량 제한을 검토한다.
- 원천 JSON 응답·검색 정확도·데이터 누락·API 승인 상태는 실제 인증키 연결 후
  검증해야 한다. 테스트 데이터는 합성 fixture이며 실제 제품 자료가 아니다.
- 이전 debug/선택 release 진입점은 잠정 중단했다. 빌드 플래그만으로 재개할 수 없다.

검증: `deno test backend/supabase/functions/symptom-search/paused_test.ts backend/supabase/functions/symptom-search/search_test.ts`

## 낱알사진

선택 `imageUrl`은 원천 `itemImage`의 공식 `nedrug.mfds.go.kr` URL만 허용하며 HTTPS로 제공한다. 미제공/유효하지 않은 주소는 빈 문자열이다. 동일 품목의 사진 변형은 의료 정보 일치 시 URL 순으로 결정한다. 앱은 사진을 식별 참고로 표시하고 원본의 각인·치수·워터마크를 잘라내지 않는다.
