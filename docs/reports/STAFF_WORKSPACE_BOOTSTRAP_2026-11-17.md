# 약국 업무 새로고침 초기 로딩 안정화

2026-11-17. 사용자 제보: ‘약국포털을 불러오는 중’ → ‘계정 권한 확인 중’ → 나머지 본문 순서로 나타나며 전체 레이아웃이 아래로 밀렸다가 올라옴.

## 확인한 원인

1. App의 lazy Suspense fallback은 별도 `portalState` 카드와 로더였고, StaffWorkspacePage의 권한 확인은 본문 가운데 추가되는 paragraph였다. 두 단계의 DOM 구조·제목 크기·높이가 달랐다.
2. `allowed=true`가 약국·첫 문의 조회 완료보다 먼저 반영돼 부분 업무 화면이 보였다. 재고 권한도 별도 effect에서 나중에 확인되어 메뉴가 뒤늦게 삽입될 수 있었다.
3. StrictMode나 Auth 이벤트로 초기 요청이 겹칠 때, 기존 공유 refreshing 플래그가 첫 데이터 조회를 기다리지 않은 채 초기 로딩을 끝낼 가능성이 있었다.

## 수정

- App의 약국 업무/담당자 가입 lazy fallback과 세션·권한/첫 데이터 확인에 동일한 `StaffWorkspaceLoading`을 사용한다.
- 준비 화면과 실제 화면은 공통 `StaffWorkspaceHeading`으로 제목·설명 구조를 맞춘다. 정적인 스켈레톤을 표시하며 단계별 권한 문구를 본문에 삽입하지 않는다.
- 초기 인증·권한을 확인한 다음 첫 약국/문의 스냅샷과 재고 소속 조회를 함께 기다린다. 준비된 결과를 한 번에 state에 적용한 뒤 본문을 공개한다.
- 초기 session request 번호와 세대를 함께 확인하여 이전 StrictMode/Auth 요청의 늦은 결과가 현재 화면을 덮지 못하게 한다. 최초 null Auth 이벤트도 확인이 끝나기 전 로그인 폼을 잠깐 표시하지 않는다.
- 업무 grid를 상단 정렬·내용 높이로 고정하고 본문 최초 표시에는 짧은 opacity 전환만 사용한다. transform/height 이동을 추가하지 않으며 동작 줄이기 설정을 존중한다.
- 5초 문의 갱신·권한 철회 검사와 30초 재고 소속 재확인은 유지한다. 서버/권한 모델이나 DB 데이터는 변경하지 않았다.

## 검증·배포

- 웹 전체195개 테스트·타입/빌드, 변경 파일 format/diff 검사 통과.
- 신규 회귀3개: identity→첫 문의→재고 scope를 지연시켜도 한 로딩 구조를 유지하고 모두 준비된 뒤 표시, 이전 StrictMode 세션 응답 무시, 초기 Auth null/늦은 이전 응답으로 로그인 폼이나 보호 데이터를 잘못 표시하지 않음.
- 운영 배포 `3fc8fd4c.yakri-demo.pages.dev`, Production main·SW57. 루트/업무 JS 해시와 SW57 확인.
- 실제 Aside에서 별도 탭으로 운영 약국 업무 진입·새로고침 후 승인 업무 본문과 재고 메뉴가 정상 표시됨을 확인했다. 관찰 도구의 시간 간격 때문에 모든 중간 프레임을 영상/CLS 수치로 측정한 것은 아니다. 단계별 비동기 지연은 회귀 테스트로 검증했다.
- 느린 실제 네트워크·Safari·모바일의 정량 CLS/프레임 계측은 미실행이다. 테스트 통과를 0 CLS 또는 모든 환경의 움직임 제거로 표현하지 않는다.

수정 파일: App.tsx, StaffWorkspacePage.tsx/test, components/StaffWorkspaceLoading.tsx, components/staff-workspace-loading.css, en.json, sw.js.


## 후속 연동

[SW58 도움말 통합 기록](SERVICE_HELP_WEB_INTEGRATION_2026-11-17.md)에 초기 브라우저 스크롤 복원/smooth 동작 제어, 전체208개·후속22개 및 운영 확인을 기록했다. 첫 데이터 준비 상태 통일과 별도로 기존 깊은 스크롤 위치 복원 때문에 생기는 위치 이동도 줄이도록 처리했다. 정량 CLS/프레임 계측은 여전히 미실행이다.
