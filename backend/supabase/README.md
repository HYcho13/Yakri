# Supabase backend

## 현재 함수·권한 안내 (2026-10-05 소스 대조)

- `legal`: `documents.ts`의 단일 원문을 `?format=json`으로 제공. 웹은 내부 문서 화면, 앱은 같은 원문에서 생성한 텍스트를 사용한다.
- `symptom-search`: 10-01부터 `paused.ts` 진입점으로 잠정 중단. 앱 플래그로 재개할 수 없으며 [법 준수 기준](../../docs/LEGAL_COMPLIANCE.md)을 따른다.
- `place-search`: 서버의 Kakao Local REST 키로 주소·장소 후보를 반환. Native 지도 키와 별개이며 공개 쿼터·고지는 출시 검토 대상이다.
- 공공 약국 목록과 실제 문의 대상은 다른 조건이다. 시연 디렉터리 표시를 실제 가입·약사 자격 검증으로 해석하지 않는다.
- 마이그레이션 버전 불일치 이력은 [트러블슈팅](../../docs/TROUBLESHOOTING.md)에 남아 있다. 원격 적용 SQL·버전 대조 없이 이력 repair 또는 재적용하지 않는다.


- `migrations/`: Supabase CLI로 생성한 순차 마이그레이션만 저장합니다.
- `functions/`: 민감한 서버 로직과 공공데이터 동기화 Edge Function을 저장합니다.
- `seed/`: 개인정보가 없는 로컬 개발 데이터만 저장합니다.

원격 프로젝트 `eqbhlyewscsafabnlarc`에 연결되어 있습니다. 프로젝트 ref와 API URL은 기존 클라이언트 연결을 유지하기 위해 변경하지 않습니다. 대시보드 표시 이름은 별도로 `Yakri`로 정리합니다.

`profiles`, `user_agreements`, `medicines` 마이그레이션은 원격 프로젝트에 적용했습니다. 기존 `consent_records`는 삭제하지 않고 `private.legacy_consent_records`로 이동해 공개 Data API에서 격리했습니다. 약품 원본은 `scripts/medicine_catalog/normalize_medicines.py`로 정규화하며 저장소에는 원본·출력 데이터 파일을 커밋하지 않습니다. 원격 변경 후에는 항상 RLS 허용·차단 테스트와 Supabase 보안·성능 Advisor를 다시 실행합니다. 위 적용 이력은 기존 작업 기록이며 새 세션의 원격 재확인 결과는 아닙니다.

필수 원칙:

- 노출 테이블은 모두 RLS를 사용합니다.
- `TO authenticated`만으로 끝내지 않고 사용자 또는 약국 소유권 조건을 추가합니다.
- UPDATE 정책에는 `USING`과 `WITH CHECK`를 모두 둡니다.
- service-role 키는 앱·PWA에 절대 포함하지 않습니다.
- 실제 마이그레이션 파일은 `supabase migration new`로 생성합니다.
