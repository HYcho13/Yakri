# 웹 프로젝트 약국 문의 중복 방지

2026-11-17. 기존 `create_project_inquiry` 호출을 `create_project_inquiry_v2`로 교체하고, 계정·약국·제품 요청별로 재시도 식별자를 유지한다. 이전 RPC로 자동 하향하지 않는다.

- 실제 사용자 확인(`getUser`)으로 소유자를 정하고 RPC의 `expected_owner`에 고정한다. 서버 저장 후에도 소유자를 다시 확인한다. 인증 계정 변경 이벤트 시 이전 약국 목록·결과·진행 중 요청의 화면 반영을 무효화한다.
- 계정별 Web Lock 안에서 IndexedDB에 비내보내기 AES-GCM/HMAC 키를 보관한다. 약품·약국 원문은 저장하지 않고 HMAC 지문으로 요청을 구분한다. UUID 요청 ID·무작위 토큰·접수 ID는 AES-GCM으로 암호화한다. 전송 전에 저장하며, 결과가 표시된 뒤에만 확인 기록을 제거한다.
- 같은 브라우저의 동시 탭은 같은 소유자 잠금을 공유한다. 오류·응답 유실·새로고침 후 동일 요청은 ID/토큰을 재사용한다. Web Locks·안전한 컨텍스트·IndexedDB·WebCrypto 부재나 쓰기 실패 시 전송을 중단하며 과거 RPC로 하향하지 않는다.
- 사용자가 문의 기록을 먼저 확인하고 중복 가능성에 동의하면 해당 계정/브라우저의 **미확인** 요청만 지울 수 있다. 100건 제한 도달 시에도 같은 경로를 안내한다. 결과를 표시한 후에는 자동 확인한다.
- `BrowserPendingProjectRequests.removeAccount(owner)`는 계정별 잠금을 사용하여 해당 사용자 키·레코드만 삭제한다. 저장소 미지원/오류 시 reject한다. 계정 삭제 뒤의 호출과 오류 분리는 부모 담당의 별도 통합·검사 기록을 따른다.

## 검사

- 웹 전체 `npm test`: **42파일, 258개 통과**. `npm run typecheck`, `VITE_ENABLE_INVENTORY_MYSQL_DEMO=false npm run build`, 관련 7개 파일 Deno 포맷 및 `git diff --check` 통과. build는 기존 큰 번들 경고를 출력했다. 계정 삭제 관련 두 파일의 5개 테스트는 이 전체 검사 전 이미 존재했으며 기본 Vitest 검색 대상임을 확인했다. 기본 reporter가 개별 파일명을 남기지 않아 각 파일이 포함된 증거는 별도 focused 결과와 함께 확인한다.
- `src/features/patient/pendingProjectRequests.browser.mjs`: 격리 Chrome의 실제 Web Locks·IndexedDB·WebCrypto. 새로고침 후 복원, 두 탭 동시 전송 및 접수 확인 경합, 계정 분리·변경 중 정리 차단, 계정별 삭제, 명시적 복구, 100건 제한, Web Locks 부재 시 전송 차단 통과. 실제 데이터·운영 서버는 사용하지 않았다.
- `src/features/patient/projectPharmacy.local.e2e.mjs`: 실제 로컬 GoTrue/PostgREST와 격리 Chrome, 합성 계정 2개·합성 프로젝트 약국. 서버가 접수했지만 응답이 사라진 상황에서 다른 탭으로 재시도해 동일 문의를 받았고, 두 탭 동시 요청도 동일 문의를 받았다. 다른 계정은 자기 문의만 조회했고, 서버 응답 직전 계정 A→B 전환 시 A 응답을 표시하지 않고 A 복귀 후 동일 문의를 복구했다. [비식별 결과](../../output/qa/web_project_idempotency_20261117.json). 테스트에서 실제 패널 화면은 렌더하지 않았으며, 패널의 완료 화면/복구 확인/계정 전환 보호는 React 테스트에서 별도 검사했다.
- 로컬 fixture·임시 함수·빈 키 테이블·테스트 계정·임시 비밀 파일을 정리했다. 운영 DB·웹은 이 작업에서 배포하지 않았다.

## 한계

사용자가 브라우저 저장소를 지우거나 브라우저가 데이터를 축출하면 미확인 요청 키가 사라질 수 있으며, 다른 브라우저·다른 기기에서는 같은 키를 공유하지 않는다. 이 경우 문의 이력 확인이 필요하다. Web Locks 또는 비내보내기 WebCrypto 키의 IndexedDB 보관이 지원되지 않는 브라우저에서는 전송을 차단한다. Safari·Firefox 및 운영 계정의 실제 화면 왕복은 확인하지 않았다. 비내보내기 키와 암호화는 동일 출처에서 실행되는 악성 스크립트에 대한 완전한 방어를 뜻하지 않는다.
