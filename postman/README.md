# Yakri Postman QA

## 가져오기

Postman에서 다음 두 파일을 Import한다.

1. `Yakri.supabase.postman_collection.json`
2. `Yakri.local.postman_environment.json`

환경을 `Yakri Local QA`로 선택하고 `supabase_url`, `publishable_key`를 입력한다. 인증이 필요한 요청은 Supabase Auth에서 발급한 환자·약국 테스트 계정 JWT를 각각 `patient_access_token`, `pharmacy_access_token`에 넣는다.

`service_role` 키는 Postman 환경에 저장하지 않는다. 개인의 실제 위치도 입력하지 않고 QA 좌표만 사용한다.

## 실행 순서

1. `Public reference` 폴더로 공개 검색과 좌표 비저장 계약을 확인한다.
2. `Authenticated RLS` 폴더에서 JWT 유효성, 본인 프로필 1개, 본인 동의 기록만 조회되는지 확인한다.
3. 환자 JWT를 넣고 `Create inquiry`를 실행한다. 성공 시 `test_inquiry_id`가 자동 저장된다.
4. 생성된 문의의 `inquiry_items.id`와 대상 `pharmacy_id`를 QA 데이터에서 확인해 환경 변수에 넣는다.
5. 약국 JWT로 `Submit manual response`를 실행한다.
6. 환자 JWT로 `Read pharmacy responses`를 실행한다.
7. 마지막에만 `Cancel own inquiry`를 실행한다.
8. `Negative security checks` 폴더로 무인증 생성 거부와 반경 하한 검증을 확인한다.

## 계정 삭제 파괴 테스트

`Account deletion (DESTRUCTIVE)` 요청은 컬렉션 러너에 포함하지 말고 폐기 가능한 QA 계정에서만 단독 실행한다. `delete_account_password`는 저장·내보내기하지 않은 현재 값으로 넣고, `allow_destructive_account_delete`에 정확히 `DELETE QA ACCOUNT`를 입력해야 요청이 실행된다. 성공하면 세 변수와 환자 JWT를 자동으로 환경에서 지운다.

`Validate patient JWT`가 `malformed JWT` 또는 `403`이면 이후 RLS 요청을 실행하지 말고 access token을 다시 발급한다. JWT를 저장소 파일에 직접 기록하지 않는다.

컬렉션은 현재 적용된 Supabase RPC·RLS와 원격 `delete-account` Edge Function 계약을 포함한다. 토큰 갱신은 앱의 Supabase SDK가 담당하며 Postman에는 장기 비밀정보를 저장하지 않는다.
