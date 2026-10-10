# 완료 상세 기록 아카이브 (2026-09-17 ~ 2026-10-02)

> 2026-10-05 인계 보드 최신화 중 분리한 기록입니다. 날짜별 검증·배포 결과와 이전 재개 메모를 보존합니다. 과거의 “현재/최신/다음”은 작성 당시 상태이며 작업 지시가 아닙니다. 현재 상태는 [인계 보드](../AI_HANDOFF.md), 출시 조건은 [출시 체크리스트](../RELEASE_CHECKLIST.md)를 따릅니다. 증상 검색은 10-01 이후 잠정 중단입니다.

## 이전 재개 메모 (작성 당시 상태)

- 2026-10-02 최신: **GreenVision은 다울의 iPhone 16 Pro Max**. 사용자 Xcode 개발자 계정 로그인 후 대상 기기 자동 등록·서명 갱신 release 빌드 성공. GreenVision 최신 앱 업데이트 설치 완료(databaseSequenceNumber3460), 앱 실행 성공. iPhone 18 Pro Simulator도 최신 debug 설치·실행 및 라이트 홈 흰색 아이콘 육안 확인 완료. GreenVision 실제 화면·홈 아이콘 육안 확인은 별도 필요.

- 2026-09-27 최신 작업: 사용자 피드백을 반영한 Splash v2(Ribbon Continuity). 첫 프레임부터 라이트/다크 분리, 벡터→PNG 교체 없이 곡선이 리본으로 성장. 1.5초 실제 Flutter 렌더 MP4와 레퍼런스 크롭·스크럽 HTML은 `design/motion/yakri-splash/`. 전체 161개 테스트·analyze·iOS/Android 빌드 통과. Simulator 설치·양쪽 테마 녹화 검증, GreenVision 실기기는 이전 빌드. 상세는 최신 완료 및 ARCHITECTURE Splash 절.

- 최신 작업은 OS 앱 표시 이름 한국어 약리·기본 YakRi 현지화다. 전체 Flutter 154개 통과. 설치 결과는 아래 최신 완료를 기준으로 읽는다.

- 최신 작업은 2026-09-27 뒤로가기 제스처·두통 사진 재확인·주소 시트 controller 오류 수정이다. GreenVision과 부팅 Simulator 모두 업데이트 설치. Simulator 사진 asset 일치까지 확인했다. 아래 최신 완료를 우선 읽는다.

- 저장 위치는 `/Users/daoule/Desktop/YakRi`, 브랜치는 `codex/feature/medicine-catalog`, 현재 HEAD는 `deb2be6`이다. 앱·웹·Supabase·문서에 미커밋 변경과 새 파일이 다수 남아 있다. 다음 대화에서는 `AGENTS.md`와 이 문서를 읽고 `git status --short`를 확인한다. 다른 작업의 변경을 `git reset`이나 일괄 커밋으로 덮거나 묶지 않는다.
- 가장 최근 사용자 요청은 iOS 앱 홈의 `약품명으로 찾기`/`처방전 사진으로 찾기` 버튼 배경·테두리 통일과 `내 활동` 카드 아래 빈 공간 축소였다. `apps/patient_app/lib/ui/features/home/views/home_screen.dart`에서 두 버튼 모두 `palette.surface`/`palette.border`를 사용하고, 화면이 높으면 활동 카드를 하단 내비게이션 위에 배치한다. 작은 화면은 스크롤한다. 대응 위젯 테스트는 `test/ui/features/home/views/home_screen_test.dart`에 있다.
- 마지막 검증: Flutter 전체 89개 테스트, `flutter analyze --no-pub`, `git diff --check` 통과. `flutter build ios --simulator --debug --dart-define-from-file=.env.auth.json`로 만든 앱을 부팅 중인 iPhone 18 Pro 시뮬레이터에 재설치·실행해 라이트 모드 홈을 육안 확인했다. 시뮬레이터에는 최신 앱 빌드가 적용됐으며 앱스토어/실기기 배포와는 별개다. 임시 캡처는 `/private/tmp/yakri-home-final.png`였으나 재시작 후에는 없어질 수 있다.
- 최근 큰 작업은 웹·앱 환자 회원정보 공유(Supabase Auth, 본인 전용 RLS, 선택적 복용약 동기화), 앱 로그인 후 홈 전환 모션, 환자 앱 팔레트 중립화다. 상세 검증·제한은 아래 2026-09-25 `최근 완료` 행에 있다. 웹 환자 화면은 Cloudflare Pages `https://yakri-demo.pages.dev/#/web`에 배포됐지만 앱 변경은 웹 배포와 무관하다. 계정 비밀번호·토큰은 이 문서에 기록하지 않는다.
- 최신 사진 작업: 두 공식 API 전체 27,411품목을 통합하고 25,432품목의 사진 주소를 연결했다. 약품명 검색·증상 검색·OCR 사진 확인·복용약 화면에 적용했으며 최종 release 39.1MB를 GreenVision에 설치·실행했다. HTTP 429로 응답 확인이 남은 사진은 미제공으로 처리하지 않는다. 아래 전체 공식 약품 사진 완료 기록과 전수 보고서를 기준으로 재개한다.
- 2026-09-26 추가 요청: 로그인·홈 하단 이동 햅틱, 처방전 개인정보 필터·임시파일 삭제 보강, 앱 내 약관·방침, 실제 동의 내역·철회, 닉네임 설정과 홈 인사를 구현했다. 증상 선택 요청을 개인별 추천으로 과도하게 해석한 판단을 수정하고, 공식 효능 검색의 앱·서버를 개발 빌드에 구현했다. 사용자 제공 키를 서버 secret에 설정했고 6개 항목의 실제 원천 결과와 앱 Repository를 검증했다. DEC-006 공개 검토는 남아 있다. 상세 검증은 아래 최신 완료 행 참조.

## 완료 상세 기록

### 2026-10-02 Codex: 점선 없는 다크 앱 아이콘 생성·Simulator 적용

- `tool/export_app_icon.dart`를 라이트/다크 양쪽 painter 렌더로 확장. 새 `assets/images/app_icon_dark.png`는 같은 완성 캡슐·다크 canvas와 민트/시안 팔레트, 점선·텍스트 없음. 기존 원본 보존. `pubspec.yaml` 다크 원본 연결, launcher generator로 iOS any/dark 및 Android 기본 재생성, Android mipmap-night5개 밀도 새 다크 원본 적용. `docs/ARCHITECTURE.md` 생성 경로 갱신.
- 검증: 아이콘 렌더2개 통과·다크 PNG 육안 확인, analyze 무결점, exporter format 변경0·diff check 통과. Simulator debug 빌드·업데이트 설치 성공; assetutil compiled icon71개에서 default/UIAppearanceDark 확인. 실제 다크 홈 아이콘 표시 QA는 Device Hub CUA timeout으로 미완. 아이콘 외관이 Light로 고정된 경우 시스템 dark와 별개이며 사용자화 Automatic/Dark 필요.
- device release61.6MB 빌드 성공. GreenVision 연결 unavailable·설치2회 오류4016로 이번 다크 아이콘 빌드 미설치. 앞선 databaseSequenceNumber3460 설치와 구분. 연결·잠금 해제 후 진행 중 행에서 재개.

### 2026-10-02 Codex: GreenVision 최신 release 설치 완료

- 사용자 Apple 개발자 계정 로그인 완료 후 GreenVision을 지정한 Xcode 자동 기기 등록·서명 갱신 release 빌드 성공. `/private/tmp/yakri-greenvision-20261002/Build/Products/Release-iphoneos/Runner.app` 업데이트 설치 성공(databaseSequenceNumber3460), `devicectl device process launch --terminate-existing` 실행 성공. 기존 인증·지도 설정과 증상 검색 중단 유지. 앱 삭제·데이터 초기화·스토어 배포 없음.
- 앞선 검증(같은 소스): format157파일 변경0, analyze 무결점, 테스트174개 통과. 이번 서명 갱신 Xcode BUILD SUCCEEDED. 실제 GreenVision 홈 아이콘·화면 육안 검증은 미확인; Simulator 라이트 흰색 아이콘 확인은 완료. 이전 서명 차단 기록은 해결 전 이력. 다음 담당 Codex·사용자: 실기기 밝은 테마 홈 아이콘 확인.

### 2026-10-02 Codex: Simulator 최신 앱·라이트 아이콘 적용, GreenVision 서명 차단

- 사용자 요청으로 기존 Git 제외 인증/지도 설정을 유지해 Simulator debug 및 device release 63.7MB 빌드. 증상 검색 잠정 중단 유지. Simulator 업데이트 설치·실행 PID20602, 밝은 홈 흰색 캡슐 아이콘 육안 확인(`/private/tmp/yakri-icon-light-20261002.png`). 어두운 시스템 테마에서도 아이콘은 흰색으로 표시돼 홈 화면 아이콘 외관 설정과 별도임을 확인; 다크 아이콘 자동 전환 완료로 기록하지 않음. Simulator는 최종 밝은 테마로 둠.
- GreenVision 연결은 available. 설치 실패0xe8008012, 로컬 profile 대상 목록에 GreenVision 없음. 기기 지정 `xcodebuild -allowProvisioningUpdates -allowProvisioningDeviceRegistration`도 No Accounts로 실패. Apple 개발자 계정 로그인 후 서명 갱신·실기기 설치/실행/홈 아이콘 확인 필요. 실기기 최신 설치 완료 아님.
- 검증: `flutter analyze --no-pub` 무결점, 전체174개 테스트 통과,157파일 format 변경0. `lib/ui/core/legal_documents.g.dart` 기존 포맷 차이만 정리. 앱 삭제·데이터 초기화·스토어 배포 없음.

### 2026-10-02 Codex: GreenVision 원격 릴리즈 설치 가능 여부·현재 상태 저장

- 사용자 요청: 휴대폰 GreenVision에 원격 release 설치가 가능한지 확인 후 현재 상황을 Markdown에 저장. 이 기록은 상태 확인 완료이며 앱 설치 완료를 뜻하지 않는다.
- 대상은 기존 YakRi 설치 이력이 있는 iPhone 16 Pro Max, UDID `00008140-000A2D820CE0801C`, bundle ID `kr.ac.daelim.yakri.yakriPatient`. 기기 상세의 개발자 모드 Enabled·페어링 paired 확인. 별도 서버나 서비스가 아니다.
- `xcrun devicectl list devices`에서는 `available (paired)`로 표시됐지만, 후속 `device info details --device ...`는 실제 연결을 수립하지 못했다는 경고와 `Device State: unavailable`을 반환했다. 목록 표시만으로 설치 가능 상태라 판단하지 않는다.
- [Apple 공식 연결 안내](https://developer.apple.com/documentation/xcode/pairing-your-devices-with-your-mac): 페어링된 기기는 Mac과 같은 네트워크에서 Wi-Fi로 앱 설치·실행 가능. 인터넷으로 떨어진 장소의 기기에 직접 설치 가능한 상태까지 확인한 것은 아니다. 같은 Wi-Fi 연결·잠금 해제 후 실제 연결을 다시 확인하고, 실패하면 USB 연결로 재시도한다.
- 최신 변경: 10/01 라이트 Splash 알약 아이콘 추가, 기존 다크 아이콘 보존. 전체 Flutter 174개 테스트·analyze 및 iOS Simulator debug/Android debug 빌드 통과 기록은 아래 완료 항목 참조. 이번 확인에서는 새 release 빌드·설치·실행, 앱 삭제·데이터 초기화, TestFlight/App Store 배포를 진행하지 않았다. GreenVision에 최신 아이콘·홈 변경 적용 여부는 미확인이다.
- 다음 담당 Codex·다울: 기기 연결 복구 후 설치 요청에 따라 최신 소스와 기존 Git 제외 `.env.auth.json`으로 서명된 release 빌드·업데이트 설치·실행 검증. 증상 검색 잠정 중단 정책(DEC-006)은 유지하며 과거 활성화 플래그 기록을 재개 승인으로 취급하지 않는다. 실제 홈 화면·아이콘·지도 표시 검증은 설치 성공과 별도로 기록한다.

### 2026-10-01 Codex: 화이트 Splash 알약 기반 라이트 앱 아이콘

- 요청대로 화이트 Splash 가운데 알약만 렌더한 1024px `apps/patient_app/assets/images/app_icon_light.png` 추가. 현재 Splash의 캡슐 painter를 `YakriCapsulePainter`로 공유하며 모양·색·애니메이션은 미변경. 재생성은 환자 앱에서 `flutter test tool/export_app_icon.dart` → `dart run flutter_launcher_icons`.
- `pubspec.yaml` 런처 설정·iOS AppIcon any/dark·Android 기본/night 5개 밀도 반영. 기존 `app_icon_source.png` 다크 원본 보존. 변경 전 아이콘은 `design/rollback/2026-10-01-before-light-app-icon/`에 보관, 재생성/롤백/테마 선택 제한을 `ARCHITECTURE.md`와 백업 README에 기록.
- 검증: exporter 1개·Flutter 전체 174개 테스트, format·analyze 통과. iOS Simulator debug·Android debug APK 빌드 성공. iOS 카탈로그 33개 항목의 이미지 크기/불투명도, Android 5개 기본 밀도 크기 및 야간 파일의 원본 일치 확인. 기존 CocoaPods/SwiftPM·Android SDK XML 경고는 빌드 실패 없이 유지.
- 실기기/시뮬레이터 설치·스토어 배포 및 실제 홈 화면 테마 전환은 미실행. 런처 아이콘은 OS/런처 외관 설정을 따르며 앱 테마와 항상 함께 바뀐다고 보장하지 않음. 현재 설치 앱 반영에는 새 빌드 설치 필요. 다음 담당: Codex·다울(설치 후 홈 화면 확인).


### 2026-10-01 Codex: 주변 약국 바로 찾기·OCR 주소 오검출 보강·가입 서버 점검

- 홈의 증상 진입을 `주변 약국 빠르게 찾기`로 교체. `InquirySetupScreen.browse`는 약품 확인 없이 위치 단계에서 시작하고 공공 약국 위치를 탐색한다. 참여 약국 수 조회와 문의 전송은 실행하지 않으며 관련 안내·CTA도 숨긴다. 위치 재설정·오류 경로 유지. `PROJECT_PLAN.md`의 기능 흐름 갱신. 증상 검색 법률 검토 중단은 유지.
- `PrescriptionTextSanitizer`에서 주소 라벨 없는 도로명·지번·동호수·건물명을 제외하고, 단위 글자(g/mg) 또는 단어 중간의 정/주만으로 후보를 선택하지 않도록 제형 경계를 좁혔다. iOS는 Apple Vision accurate 한국어/영어, Android는 ML Kit 한국어 온디바이스 OCR이며 LLM이 아니다. 실제 이미지의 기울기·흐림·표 구조 정확도 개선을 완료한 것은 아니며, 후보 누락 가능성과 사용자 확인·수정 필요는 유지한다.
- Supabase 프로젝트 상태 `ACTIVE_HEALTHY`; `/auth/v1/settings` HTTP 200, `disable_signup=false`, 이메일 가입 활성화, 이메일 확인 필수 확인. 서버 재시작·계정 생성·비밀번호 변경 없이 읽기 전용 점검. 가입 이메일 발송→확인 링크까지 실제 E2E는 미수행.
- 검증: 수정 Dart 파일 format, `flutter analyze --no-pub` 무결점, 전체 Flutter 174개 테스트 통과. 주소 오검출, 홈 진입/복귀·큰 글자·햅틱, 주소 검색→주변 약국·문의 미생성 회귀 테스트 포함. iOS Simulator debug 인증 설정 포함 빌드 성공, iPhone 18 Pro 설치·실행 PID 72183 및 라이트 홈 화면 육안 확인. `/private/tmp/yakri-nearby-20261001.png`. 현재 실기기에는 이번 변경을 설치하지 않았다.
- 남은 작업: 카카오 지도 Native 키가 `.env.auth.json`에 없어 여전히 OSM 대체 지도를 사용한다. 사용자에게 로컬 `KAKAO_NATIVE_APP_KEY` 및 iOS bundle 등록을 요청했다. 키/플랫폼 설정 이후 실제 Kakao 지도 렌더링 QA는 위 진행 중 항목에서 이어간다. REST 주소 검색 키와 지도 Native 키는 별개. 다음 담당 다울·Codex.

### 2026-10-01 Codex: 약사법·의료법 전 조문 대조 및 증상 검색 잠정 중단

- 사용자 요청 범위: 약사법 전체 감사에 의료법(“의사법”) 및 위험 기능 제거 추가. [감사 보고서](../reports/2026-10-01-law-audit/README.md)·전 조문 적용표·전체 본문·공식 URL/해시 보존. 약사법 216/의료법 148개 본문 항목(가지·삭제 포함) 적용 범위 분류, 관련 하위법령·광고 별표 7 PDF 대조. 위반 확정이나 전 서비스 준수 인증은 아님.
- `LEGAL_COMPLIANCE.md`를 선갱신하고 `apps/patient_app/lib/main.dart`의 증상 Repository 주입 제거. debug/release와 이전 ENABLE_SYMPTOM_SEARCH 플래그로 열리지 않음. 검색 구현/검증 fixture는 보존. `symptom-search/index.ts`·`paused.ts`·차단 테스트·README 및 `contracts/openapi.yaml` 반영.
- Supabase 운영 `symptom-search` v10 배포. 무인증 두통 GET은 제품 없이 503 feature_under_review, OPTIONS 204 확인(배포 전 동일 요청 200/728품목). 키 읽기·원천 조회 안 함, 기존 verify_jwt=false 유지. 공개 API 차단이 기존 설치 앱의 새 검색에도 적용되지만 메뉴·이미 열린 결과는 앱 재설치/종료 전 남을 수 있음. 다른 API/DB/약관 동의·Pages 배포 변경 없음.
- 검증: Deno 10개·Flutter 전체 172개 테스트, format·analyze 통과. iOS Simulator debug·Android debug APK 빌드 성공. SDK XML 버전 차이와 CocoaPods/SwiftPM 전환 기존 경고 있음; 빌드는 통과. 실기기 재설치·스토어 배포·양쪽 OS 실제 홈 화면 확인 미실행.
- 원격 읽기 확인: 활성 약국 멤버0, 승인claim0, 시연 목록 포함 참여/verified 플래그25820행. 목록 조회와 실제 문의 대상 필터는 다름. 응답은 owner/staff 소속만 확인하며 면허별 전문 권한 모델 미완. 실제 계정 승인 전 자격/소속 검증·서버 전문 권한, 광고/의료행위 법률 검토, 알선 대가 없는 계약, 불법 판매 신고 운영 확정 필요. 신규 계정 임의 승인 안 함. 다음 담당: Codex·다울·약사/법률 검토.


### 2026-10-01 Codex: 필수 약관 동의 완료 계정에만 웹 검색 표시

- `apps/pharmacy_portal/src/features/patient/PatientAccountPanel.tsx`: 필수 동의 조회를 프로필/복용약 조회와 분리. 계정 식별 정보는 먼저 표시하고 동의 확인 중에는 확인 안내만 표시. 확인 실패 시 재시도 제공. 미동의 계정은 필수 체크박스·저장 버튼 표시, 저장 후 서버 내역을 다시 조회해 확인된 경우에만 검색 허용. 기존 최신 서버 문서 버전·미철회 동의 판정 유지(이미 동의한 동일 버전은 재동의 불필요).
- `src/pages/PatientWebPage.tsx`: 검색 폼·결과·주변 약국을 별도 `PatientSearchContent`로 분리해 허용 계정 ID가 있을 때만 마운트. 비로그인/동의 확인 중/미동의/오류에서는 검색 미표시. 로그아웃·계정 변경 시 컴포넌트 제거로 이전 검색·위치·결과 초기화 및 effect 정리. 계정 연결 설정 누락 시에도 검색을 열지 않는다. 계정 배치·히어로·배경 스타일 유지. 서버 공개 약품 API의 권한/계약을 변경한 작업은 아니며 웹 화면 진입 제한이다.
- 검증: 웹 72개 테스트·typecheck·build·diff 검사 통과. 동의 조회 지연, 체크박스만 선택, 저장 지연/실패, 조회 실패/재시도, 기존 동의, 계정 변경/로그아웃 및 오래된 동의 응답 무시 검증. format/lint 스크립트는 기존 package.json에 없어 별도 실행하지 않음. `public/sw.js` 캐시 v18.
- Cloudflare 운영 배포 `https://22a31e47.yakri-demo.pages.dev`, 운영 `https://yakri-demo.pages.dev/#/web`의 최신 JS 번들 확인. Chrome 육안 검증 시도는 사용자의 동시 브라우저 조작 감지로 중단. 실제 사용자 계정 동의 제출 미수행, Safari/모바일 육안 확인 미실행. 다음 담당: Codex.

### 2026-10-01 Codex: 웹으로 찾기 로그인 정보 표시 지연 수정

- `apps/pharmacy_portal/src/features/patient/patientAccountRepository.ts`: 화면의 계정 식별 정보는 저장된 세션을 읽는 `getSession()`으로 먼저 표시. 보호된 회원정보 조회·저장은 기존 `requireUser()`의 서버 `getUser()` 검증 유지.
- `PatientAccountPanel.tsx`: 인증 이벤트가 도착하면 로딩을 즉시 종료하고 계정 표시. 이벤트 이후 늦게 도착한 초기 조회 결과·오류가 최신 로그인/로그아웃 상태를 덮어쓰지 않도록 처리. 기존 계정 디자인 유지.
- 검증: 웹 68개 테스트·typecheck·build·diff 검사 통과. 저장된 세션 표시, 서버 조회를 기다리지 않는 표시 경로, 지연 조회와 로그아웃 경합 회귀 테스트 추가. `public/sw.js` 캐시 v17.
- Cloudflare 운영 배포 `https://32ff57f0.yakri-demo.pages.dev`, 공개 `https://yakri-demo.pages.dev/#/web`의 최신 번들 확인. Chrome에서 최신 배포 새로고침 후 상단 `웹으로 찾기` 클릭 직후 로그인 이메일·로그아웃 버튼 표시 확인. 밀리초 지연 측정 및 Safari/모바일 육안 검증은 미실행. 다음 담당: Codex.

### 2026-10-01 Codex: 약관 문서 가독성 UI 개선

- `LegalDocumentPage.tsx`·`legal-document.css`: 중복 `웹으로 찾기` 링크 제거. 약관/방침 전환을 밑줄 탭으로 표시, 제목·시행일·버전 정보 분리, 중요 안내 영역과 번호·제목·구분선 중심 조항 레이아웃 구성. 원문과 버전은 기존 서버 API 그대로 읽는다.
- 서버 조항에서 실제 목차를 생성. 데스크톱 왼쪽 고정 목차, 900px 이하 본문 위 2열 목차. 클릭 시 조항으로 스크롤하고 제목에 포커스 이동. 해시 라우팅은 유지하고 동작 줄이기 설정 시 즉시 이동. 읽기 폭·행간·문단/목록 간격 및 좁은 화면 스타일 적용.
- 검증: 웹 66개 테스트·typecheck·build·diff 검사 통과. 목차 이동/포커스 및 중복 링크 제거 회귀 검증 추가. `public/sw.js` 캐시 v16. 운영 배포 `https://eb90b46e.yakri-demo.pages.dev`, `https://yakri-demo.pages.dev/#/legal/terms`.
- Chrome 공개 계정 링크에서 이용약관을 열어 탭·왼쪽 목차·안내 영역·조항 구분을 스크린샷으로 확인. `약국 응답` 목차 클릭 후 실제 제목 포커스 이동 확인. 다음 담당: Codex. Safari 및 모바일 육안 검증은 미실행.

### 2026-10-01 Codex: 약관 링크 HTML 소스·한글 깨짐 수정

- 원인·대응: [`TROUBLESHOOTING.md`](../TROUBLESHOOTING.md#2026-10-01--웹-약관-링크가-html-소스와-깨진-한글로-표시). 약관 문서는 서버 `backend/supabase/functions/legal/documents.ts` 한 곳에서 관리. 기존 본문·버전 유지, UTF-8 JSON API 추가. `handler.ts`가 문단·목록과 시행일·버전을 제공. 공개 읽기용 CORS/GET·OPTIONS, `no-store`; 기존 `verify_jwt=false` 유지. 인증·DB 권한 변경 없음.
- 웹 `legalDocumentRepository.ts`, `LegalDocumentPage.tsx`, `legal-document.css`, `App.tsx`/`main.tsx`로 `#/legal/terms`·`#/legal/privacy` 구현. 계정 Repository 링크를 내부 문서로 연결하고 고정 동의 버전 제거: 서버 문서 버전으로 동의 상태 조회·저장. API 실패 시 동의 기록 저장을 진행하지 않는다. HTML 주입 없이 React 텍스트·목록 렌더링, 로딩·실패·재시도·요청 취소 처리. 계약: `contracts/openapi.yaml`.
- Flutter `tool/sync_legal_documents.dart` 원문 경로를 새 서버 문서 파일로 조정. 생성 실행 결과 기존 `legal_documents.g.dart` 내용 동일(앱 기능/빌드 변경 없음).
- 검증: 웹 65개·서버 2개 테스트, typecheck·build·Deno format/lint·diff 검사 통과. 서버 실제 JSON에서 약관 6절·방침 7절 및 한글·버전 확인. Supabase `legal` v5 배포, Cloudflare Production `https://c9f50dec.yakri-demo.pages.dev`/운영 `https://yakri-demo.pages.dev` 배포. 서비스 워커 v15.
- Chrome 운영 계정 화면의 링크를 클릭해 내부 개인정보 처리방침 표시 및 이용약관 전환 확인. 한글 제목·본문·목록·서버 버전 정상 표시를 AX/스크린샷으로 검증. 실제 사용자의 약관 동의 제출은 수행하지 않음. 다음 담당: Codex. Safari/모바일 육안 검증은 미실행.

### 2026-10-01 Codex: 사용자 요청 범위로 웹 디자인 복원(최신 기준)

- 앞선 배포에서 기존 미배포 레이아웃을 함께 반영해 요청 범위를 초과했다. 사용자 요청은 기존 디자인에서 녹색 박스 제거와 오른쪽 안내문 문단 분리다. 이전 10-01 개편 기록 대신 이 항목을 현재 UI 기준으로 삼는다.
- `PatientWebPage.tsx`: 기존 `webIntro`/`productHeroBody` 히어로와 상시 `PatientAccountPanel`, 좌측 검색·우측 결과 배치 복원. `patientAccountDisclosure` 및 별도 로그인 진입 화면 제거. 안내는 히어로 오른쪽 두 문단. 검색·인증·회원정보·약품 사진 기능 유지.
- `patient-search.css`: `patientLegacyPage` 범위에 배경·외곽선 제거와 단어 중간 줄바꿈 방지 적용. 복원 전 로컬 파일은 `design/rollback/2026-10-01-web-before-layout-correction/`에 보관. 테스트는 로그인과 검색 동시 표시, 계정 접기 없음, 히어로 문단 구조를 검증하도록 갱신. `public/sw.js` 캐시 v14.
- 웹 60개 테스트·typecheck·production build·diff 검사 통과. 운영 배포 `https://427290fb.yakri-demo.pages.dev` 및 `https://yakri-demo.pages.dev/#/web`. Chrome 네이티브 UI로 공개 사이트에서 오른쪽 두 문단·상시 내 계정·투명 배경·기존 검색 배치 육안 확인. 브라우저 API 연결은 없지만 네이티브 `cua.getApp`은 사용 가능하다.
- 다음 담당자: Codex. 기존 UI의 좁은 CSS 요청에 미배포 레이아웃을 묶지 않으며, 배포 전 사용자 기준 화면과 현재 소스 차이를 확인한다. Safari 및 모바일 육안 검증은 미실행.

### 2026-10-01 Codex: 웹 안내문 문단 정리 및 인계 프로세스 명시

- `PatientWebPage.tsx`: 공식 데이터 안내와 시연 약국 안내를 별도 문단으로 분리. 스크린샷의 이전 `productHeroBody`는 기존 미배포 변경에서 검색 헤더로 개편돼 있어 현재 헤더에 `productHeroDescription`으로 반영했다. `patient-search.css`: 문단 간격·최대 폭, `word-break: keep-all`로 한국어 단어 중간 줄바꿈 방지. `public/sw.js`: 캐시 v13.
- 테스트 60개·typecheck·production build·diff 검사 통과. Production 배포 `https://51c101a4.yakri-demo.pages.dev`; 운영 `https://yakri-demo.pages.dev/#/web`. 공개 HTML·CSS·서비스 워커를 로컬 빌드와 바이트 단위 비교 확인. 실제 브라우저 육안 확인은 자동화 연결 미제공으로 미실행.
- 사용자 요청으로 공통 사용법에 매 작업 전 인계 문서 읽기, 완료 후 수정·검증·배포·잔여 사항 기록을 명시했다. 다음 담당자: Codex. 기존 탭이 과거 화면이면 새로고침 후 최신 헤더 및 투명 배경 확인.

### 2026-10-01 Codex: 웹 녹색 박스 제거 운영 배포

- 사용자 요청으로 현재 웹 빌드(기존 미배포 웹 변경 포함)를 `yakri-demo`의 Production(`main`)에 Wrangler로 업로드했다. 배포: `https://2fb4d28d.yakri-demo.pages.dev`, 운영 주소: `https://yakri-demo.pages.dev/#/web`.
- `public/sw.js` 캐시 v12로 갱신. 웹 테스트 60개·typecheck·build 통과. 공개 HTML의 JS/CSS 파일명이 로컬 최신 빌드와 일치하고 공개 CSS를 `cmp`로 바이트 일치 확인. 공개 서비스 워커 v12 확인. Chrome 자동화 연결이 제공되지 않아 브라우저 육안 검증은 미실행.
- 다음 담당자: Codex. 기존 탭에서 이전 화면이 남으면 새로고침 후 확인한다.

### 2026-10-01 Codex: GreenVision 증상 검색 버튼 복구

- 앞선 실기기 release 명령에서 `ENABLE_SYMPTOM_SEARCH=true`가 누락되어 라이트·다크 모두 버튼이 숨겨졌다. 팀 검증용 플래그를 포함해 release 62.2MB를 재빌드·GreenVision 업데이트 설치(databaseSequenceNumber 3364) 및 실행 성공. Simulator debug에는 이미 기능이 활성화되어 있고 라이트·다크 캡처에서 버튼 표시를 확인했다. 시스템 테마는 원래 dark로 복원했다.
- Dart 코드 변경 없음. 직전 전체 172개 테스트·analyze 결과 유지. README에 검증용 명령을 기록하고 원인·재발 방지는 [`TROUBLESHOOTING.md`](../TROUBLESHOOTING.md)에 기록했다. 공개 출시 기본값과 DEC-006 유지. 실기기 양쪽 테마 버튼 탭·검색은 사용자 확인 필요.

### 2026-10-01 Codex: 웹으로 찾기 녹색 박스 제거

- `apps/pharmacy_portal/src/styles/patient-search.css`: 웹 검색 화면에 한정해 계정 카드, 안내문, 개인정보 안내, 검색·빈 결과 아이콘의 박스 배경과 외곽선을 제거했다. 계정 카드의 중립색 배경도 투명하게 바꿨다.
- 검증: 웹 테스트 60개, typecheck, production build, `git diff --check` 통과. format/lint 스크립트는 현재 프로젝트에 없다. 실제 브라우저 육안 확인 및 공개 사이트 배포는 미실행.
- 다음 담당자: Codex. 공개 사이트 반영이 필요하면 기존 미배포 변경을 함께 검토한 뒤 배포한다.

### 2026-10-01 Codex: 최신 iOS 빌드·두 기기 업데이트 설치

- 사용자 요청으로 현재 소스와 기존 `.env.auth.json` 설정을 사용해 iPhone 18 Pro simulator debug 및 GreenVision device release(62.1MB)를 빌드했다. 기존 개발자 서명 유지. 앱 삭제·데이터 초기화 없이 두 기기에 업데이트 설치했다.
- 검증: Dart format 157파일 변경 없음, `flutter analyze --no-pub` 무결점, Flutter 전체 172개 테스트 및 `git diff --check` 통과. Simulator 실행 PID 53677 및 다크 홈 캡처 육안 확인(`/private/tmp/yakri-latest-ios-20261001.png`). GreenVision 설치 databaseSequenceNumber 3356, 앱 실행 명령 성공. 실기기 화면·상호작용 육안 확인은 사용자 확인 필요.
- 현재 설치 버전 표기는 기존과 같은 1.0.0+1이지만 이번 현재 소스 빌드로 교체 완료. 카카오 Native app key 미설정이므로 OSM 대체 지도를 사용한다. 다음 담당 다울·Codex: 로컬 키·플랫폼 등록 후 실제 Kakao 지도 렌더링 QA(진행 중 항목 참조).

### 2026-10-01 Codex: 약국 지도 Kakao Maps SDK 연결 코드

- `apps/patient_app`에 `kakao_map_sdk` 네이티브 플러그인을 추가하고 `KAKAO_NATIVE_APP_KEY` 빌드 설정이 있으면 지도 초기화·핀 그룹/선택·카메라 맞춤을 카카오 지도로 전환했다. 지도 SDK 오류나 키 미설정 시 기존 OSM 지도와 약국 상세·전화 동작을 유지한다. 네이티브 지도 접근성 대안으로 약국 목록 선택 버튼을 제공한다. REST 장소 검색·문의 가능 약국 판정은 변경하지 않았다.
- 변경: `pubspec.yaml`/lock, `main.dart`, `ui/core/map/kakao_map_availability.dart`, `ui/features/search/widgets/{kakao_pharmacy_map,pharmacy_response_map}.dart`, Android Maven/ProGuard 설정, 공급자 선택 단위 테스트, [`ARCHITECTURE.md`](../ARCHITECTURE.md), [`LEGAL_COMPLIANCE.md`](../LEGAL_COMPLIANCE.md).
- 검증: `dart format`, `flutter analyze --no-pub` 무결점, Flutter 172개 테스트, iOS simulator debug build, Android debug APK build, `git diff --check` 통과. 네이티브 키 없이 빌드한 것이므로 **실제 카카오 지도 렌더링은 아직 확인하지 못했다**. 다음은 다울의 로컬 Native app key 및 iOS/Android 플랫폼 등록 후 기기 E2E.

### 2026-09-30 Codex: 약국 포털·웹 계정 카드 배경 정리

- `apps/pharmacy_portal/src/styles/product.css`: 약국 연결 요청 폼과 웹 `내 계정`의 큰 녹색 카드 배경을 없애고 배경 없는 선·간격 중심 레이아웃으로 조정했다. 인증·데이터 동작은 변경하지 않았다.
- 검증: 웹 테스트 60개, typecheck, production build, `git diff --check` 통과. 로컬 코드만 수정했으며 공개 Cloudflare 사이트에는 아직 배포하지 않았다. 모바일·실제 브라우저 육안 검증은 남았다.
- 다음: 팀 테스트 계정 가입 및 명시적 테스트 약국 연결 후 iPhone 18 Pro에서 일반 문의 흐름 E2E 검증. 현재 0곳은 미연결 상태와 일치한다.

### 2026-09-30 Codex: 다크 Splash 내부 길 표시 제거

- 사용자 피드백에 따라 다크 테마도 라이트처럼 캡슐 내부 점선·이동빛을 제거했다. 리본 연결·색상·1.5초 타이밍·문구·동작 줄이기는 유지하고, 앱 런처 아이콘은 변경하지 않았다.
- 실제 Flutter 라이트/다크 91프레임을 다시 출력했다. 라이트 완성 화면은 직전 렌더와 픽셀 동일하며, 다크 완성 화면·MP4·atlas를 `design/motion/yakri-splash/dark-clean.*`, `frames/dark-clean.png`로 저장했다. `compare.html`의 현재 다크/라이트 B안을 모두 점선 없는 화면으로 갱신했다. 이전 `road-dark.*`는 보관한다.
- 검증: Splash 위젯 테스트 11개, Flutter 전체 170개, `flutter analyze --no-pub`, 리뷰 플레이어 3개 테스트, `git diff --check` 통과. 기기 재설치는 이번 작업에서 하지 않았다.

### 2026-09-30 Codex: 라이트 Splash 내부 길 표시 제거

- 라이트 테마에서 캡슐 내부 이동빛·점선만 숨겨 깔끔한 아이콘 스타일로 맞췄다. 리본 드로잉, 문구, 1.5초 타이밍과 다크 테마 길빛은 유지했다. 동작 줄이기에도 같은 라이트 완성형을 사용한다. 앱 런처 아이콘은 변경하지 않았다.
- 실제 Flutter 렌더 91프레임을 라이트·다크 각각 확인하고, 현재 라이트 정지 이미지·MP4·비교 플레이어 atlas를 `design/motion/yakri-splash/light-clean.*`, `frames/light-clean.png`로 저장했다. 이전 `road-light.*`는 보관한다.
- 검증: Splash 위젯 테스트 13개, Flutter 전체 171개, `flutter analyze --no-pub`, 리뷰 플레이어 3개 테스트, `git diff --check` 통과. 기기 재설치는 이번 작업에서 하지 않았다.

### 2026-09-30 Codex: Kakao Local 개발 프로젝트 실연결

- 다울이 Yakri Supabase Edge Function Secrets에 `KAKAO_REST_API_KEY`를 저장했다. CLI로 **존재만** 확인했으며 값·해시를 출력하거나 파일에 기록하지 않았다. `backend/supabase/functions/place-search/`의 기존 코드를 원격 프로젝트에 배포했다. 배포 코드 자체의 변경은 없다.
- 실 응답: `은행동` 20건(성남·시흥·대전 등 동명 지역), `역삼역` 15건, `롯데월드타워` 15건, 결과 없는 검색어 0건. 모두 HTTP 200. 키워드 검색에는 관련성이 낮은 후보도 섞이므로 전체 주소를 보여주고 사용자에게 선택을 맡기는 기존 UI 원칙을 유지한다.
- 검증: Edge Deno 테스트 2개 통과, 실제 Kakao 요청 4건 확인. 수정 문서: [`ARCHITECTURE.md`](../ARCHITECTURE.md), 이 인계 문서. iOS/Android 앱에서 주소 선택→거리 계산 흐름, 원천 장애·쿼터 초과 오류는 미검증.
- 남은 위험/다음 담당 다울·형우: 현재 `place-search`는 비회원 검색을 위해 JWT 검증이 꺼진 개발 프로젝트 엔드포인트다. 외부 검색어 전송 고지·개인정보 처리 판단과 호출 남용/쿼터·과금 통제를 DEC-007에 따라 검토한 뒤 공개 출시한다. 키를 앱·Git·문서에 넣지 않는다.

### 2026-09-30 Codex: 250KB 이하 아이콘 등록용 PNG

- 원본 `source/YakRi_app_icon.png`(1254×1254, 978,253바이트)은 그대로 두고, 등록용 [`source/YakRi_app_icon_250kb.png`](../../source/YakRi_app_icon_250kb.png)을 512×512 RGB PNG, 233,498바이트로 제작했다. `sips` 비율 유지 축소만 사용했고 등록용 파일을 육안 확인했다.
- `.gitignore`는 등록용 PNG만 추가 예외로 두고 다른 `source/*.png` 보호를 유지한다. 앱 런처·빌드 설정은 변경하지 않았다. 파일 유형·크기·Git 추적 가능 상태 및 `git diff --check` 확인. 이미지 파생본만 추가하여 앱 테스트는 재실행하지 않았다.

### 2026-09-30 Codex: 앱 아이콘 원본 `source/` 보관

- `apps/patient_app/pubspec.yaml`의 `flutter_launcher_icons.image_path`가 참조하는 1254×1254 PNG를 [`source/YakRi_app_icon.png`](../../source/YakRi_app_icon.png)에 원본 그대로 복사했다. SHA-256 일치 확인. iOS·Android 설치 아이콘과 앱 코드는 변경하지 않았다.
- `source/`의 다른 PNG는 인증키 노출 방지 때문에 계속 Git 제외하고, 검증된 이 아이콘 파일만 `.gitignore`에 예외로 두었다. `git diff --check` 통과. 이미지 복사만 수행하여 앱 테스트는 재실행하지 않았다.

### 2026-09-30 Codex: Kakao 장소 후보 검색과 API 원장

- 주소 시트가 기기 지오코더의 첫 결과를 즉시 선택하던 문제를 교정했다. Kakao Local 주소·키워드 검색을 Supabase `place-search` Edge Function으로 통합하고, 동명이면 전체 주소·분류를 나란히 보여준 뒤 한 후보를 명시적으로 선택한다. 역·건물·아파트 이름 검색도 같은 흐름이다. 정확 좌표는 선택 후 거리 조회에만 쓰고, 검색어는 Kakao로 전달됨을 화면에 고지한다.
- 변경 경로: `backend/supabase/functions/place-search/`, `backend/supabase/config.toml`, `apps/patient_app/lib/data/repositories/{location_repository,device_location_repository,unavailable_location_repository,kakao_location_repository}.dart`, `apps/patient_app/lib/main.dart`, `apps/patient_app/lib/ui/features/search/views/inquiry_setup_screen.dart`, 해당 위젯 테스트 2개 파일, `docs/ARCHITECTURE.md`. 기존 약국 지도는 Google이 아닌 flutter_map/OpenStreetMap 타일이고 Kakao는 검색에만 추가했다. 사용 API 원장은 ARCHITECTURE 2절에 기록했다.
- 검증: Dart format·`flutter analyze --no-pub` 무결점, Flutter 전체 170개·Edge Deno 2개 테스트 통과, `git diff --check` 통과. 동일 이름의 지역 2개 중 선택을 요구하는 위젯 테스트 포함. 실제 Kakao 응답·iOS/Android 실기기 화면은 미검증.
- 다음 담당 다울/형우: Kakao Developers REST API 키를 Supabase secret `KAKAO_REST_API_KEY`로 설정하고 `place-search` 함수를 배포한 뒤 실제 `은행동`, 역·아파트/건물 검색과 제공 범위·쿼터를 확인. 키는 앱·문서·로그에 적지 않는다. 공개 검색의 할당량/남용 대응과 출시용 지도 타일 공급자는 출시 전에 결정한다.
- 검색어에 정확한 주소가 들어갈 수 있는 외부 서비스 연동이므로 [`LEGAL_COMPLIANCE.md`](../LEGAL_COMPLIANCE.md) 4.2절과 DEC-007의 개인정보·고지 검토가 끝나기 전 공개 배포하지 않는다.

### 2026-09-29 Codex worker_b: 약학정보원 회신 반영

- 사용자 전달 회신: 약학정보원은 식약처 공개 데이터 활용을 추천했고 자체 자료는 별도 유료 계약으로만 제공 가능하다고 안내. [확보 계획](../reports/MEDICINE_PACKAGE_PHOTO_ACQUISITION_PLAN.md)과 [제공처 검토](../reports/MEDICINE_PACKAGE_PHOTO_BULK_REVIEW.md)에 무상 확보 경로 제외·유료 조건 미확인·다음 대조 기준을 반영했다.
- 식약처 e약은요 공개 API의 `itemImage`는 낱알이미지다. 포장 사진 95% 확보 또는 DIK 사진 사용 허락으로 확대 해석하지 않는다. 사진 등록·계약·결제·추가 발신 없음. 문서 diff 검사 통과. 다음: 제조사 허용 원본/직접 촬영의 실제 품목 커버리지 대조, 유료 DB는 가격·코드별 포장 보유 목록·사용 범위 확인 후 판단.

### 2026-09-28 Codex worker_b: 웹 로그인 우선 진입·약국포털 로그인 배경 정리

- `apps/pharmacy_portal/src/pages/PatientWebPage.tsx`와 `src/styles/patient-search.css`: `#/web`에서 계정 연결 시 로그인 폼을 첫 화면으로 표시. 로그인 상태면 검색에 바로 진입하고, `비회원으로 찾기`를 누르면 220ms 전환 후 검색에 진입한다. 등장·퇴장 모션과 동작 줄이기 대응을 추가했다. 계정 연결이 없으면 기존 검색 접근을 유지한다.
- 약국포털 로그인 폼의 연녹색 카드 배경·테두리를 제거했다. 기존 검색·다른 작업자의 코드 변경은 보존했다.
- 검증: `npm run typecheck`, 웹 테스트 60개, `npm run build`, `git diff --check` 통과. 실제 Chrome에서 웹 로그인/비회원 전환을 데스크톱·모바일 라이트·다크 4조합으로 확인(가로 넘침 없음). 약국포털 로그인 배경 투명과 가로 넘침 없음을 데스크톱 라이트·모바일 다크에서 확인. 로컬 변경만 적용, 공개 배포 없음.

### 2026-09-27 Codex: 포장 사진 대량 제공처·실서비스 범위 검토

- 사용자 제보 정정: DIK 소개 페이지 실제 HTML 상단에 다운로드 대한약사회 이관 안내와 JS 이동 확인. 검색 도구 본문은 이를 놓쳤음. 확보 계획·검토 보고서·미발송 문의 초안에서 현재 다운로드 경로와 사진 DB 담당 확인을 구분해 수정.

- [검토 보고서](../reports/MEDICINE_PACKAGE_PHOTO_BULK_REVIEW.md): DIK 포장이미지·제휴 경로와 KIMS 콘텐츠 제휴 확인, 실제 포장 보유율·라이선스·비용 미확정. 미발송 문의 초안 구체화.
- Supabase SELECT로 현재 활성 검색 DB 22,045코드를 추출. 기존 사진 색인·e약은요 전일 스냅샷 대조: 식별 가능한 합집합20,198품목, 코드 미연결5,912행을 분모에서 제외하지 않음. `service_scope.py`와 최소 제품정보 스냅샷으로 재현 가능. 사용자 데이터 조회 없음.
- 추가 확인: 원본 낱알식별 EDI_CODE 재대조로 미연결5,912개 중 추가 연결0개. 제공처용 코드 대조 CSV26,130행 준비(동일품목 복수 보험코드 포함; 확보율 분모 아님). 공개 포장 사진 API·가격·95% 보유 근거는 미확인.
- 검증: 조사 도구 단위 테스트8개 통과. 외부 전송·계약·사진 공개 등록 없음. 다음: 최신 대상 목록 및 제공처 코드 연결표·포장 사진 유무/사용 조건 확인.

### 2026-09-27 — 포장 사진 확보 전략을 대량 제공 우선으로 전환

- 사용자 요청: 전체 상품 포장 사진 최소95%; 개별 검색의 비효율 개선. 현재 크롤링 프로세스를 중단하고 [확보 계획](../reports/MEDICINE_PACKAGE_PHOTO_ACQUISITION_PLAN.md)에 대량 DB→제조사 자료→부족 품목 보완→일괄 검수/크롭 순서와 통과 조건 기록. 약학정보원 DIK의 포장이미지 수록은 공식 소개로 확인했으나 사진 보유율·YakRi 라이선스·비용은 미확인. 업체 연락/계약/결제 없음.
- 현재 임시 분모27,411품목·목표26,041. 품목명 연결 후보191개, 실제 포장 육안 확인57개(함량·포장수량·사용 조건 미완료), 공개 manifest0건. 실제 서비스 대상과 임시 색인 대조가 남아 있음. 제조사 상위50개 품목비중48.29%, 상위169개95.06%는 잠재 범위이며 확보율이 아님.
- audit 재개상한·중복 후보 보존·사이트별 제품 링크/목록 제목·대원 필터 중복 처리, coverage.py·coverage_items.csv·manufacturer_priority.csv 추가. 원본 후보·사용자 변경 보존. 새137사진 참조 브라우저 검수14정상/123실패 보존; 실패 전부를 미제공/404로 단정하지 않음. Python6개 테스트·구문 검사·diff check 통과. 앱/웹 사진 등록·빌드·배포 변경 없음. 다음 담당 Codex: 계획 A/B를 먼저 수행.


### 2026-09-27 — 웹 소개 히어로·하단 제목 마침표 렌더 수정 (Claude)

- 사용자 캡처 피드백 2건 처리. ① 히어로 "약을 찾는 길, 이제 확인부터."의 마지막 마침표 오른쪽 절반이 잘리던 문제: 원인은 글자별 애니메이션 `@keyframes introCharReveal`의 최종 상태 `clip-path: inset(0 0 0 0)`이 `both` fill로 남아 마침표를 글자 박스 경계로 클리핑한 것. `to` 상태를 음수 inset `inset(-0.05em -0.35em -0.1em -0.05em)`으로 바꿔 clip 영역을 박스 밖으로 확장(padding·overflow는 clip-path에 무효라 안 먹혔음). ② 하단 4개 제목("되지 않도록."/"간단하게."·"약사에게."/"정보만."·"책임으로."/"보세요.")의 마침표가 음수 자간 -0.075em으로 앞 글자에 붙어 답답하던 문제: JSX에서 각 끝 마침표를 `<span class="introStop">`으로 감싸고 `margin-left: 0.1em` 적용해 상쇄. 사용자 선택은 "마침표만 살짝 띄우기"(자간 자체는 유지).
- 변경 경로: `apps/pharmacy_portal/src/styles/intro.css`, `apps/pharmacy_portal/src/pages/IntroPage.tsx` 2개만. Codex의 다른 미커밋 웹 변경(사진 프레임 등)과 분리해 별도 커밋 `80d0019`로 격리. 기존 변경 보존, 코드·설정 그 외 미수정.
- 검증: 웹 `tsc --noEmit` 무결점. `npm test`는 8개 파일 중 `PatientWebPage.test.tsx` 1건 실패하나 이는 Codex 진행 중 작업(앱 `patient_app/assets/medicine_photos.json?url`를 Vite가 프로젝트 밖 경로로 거부)로 이번 마침표 수정과 무관(나머지 42개 통과). 내가 만진 IntroPage/intro.css 관련 테스트는 정상.
- 배포: `wrangler pages deploy dist --project-name=yakri-demo`로 `https://yakri-demo.pages.dev/`에 반영, 운영 CSS에 `clip-path: inset(-0.05em -0.35em...)`·`.introStop{margin-left:.1em}` 포함 확인. (wrangler 로그인 `<관리자 이메일(비공개)>` OAuth 유효.) 실제 마침표 시각 최종 확인은 사용자 하드새로고침 후 육안 필요.
- 주의/다음: 이 배포 방식은 Direct Upload 수동 업로드라 git push 자동배포 아님. Codex의 미커밋 대량 변경(수정 78·신규 73)은 그대로 두었고 `PatientWebPage.test.tsx` 실패는 Codex가 마무리. 다음 담당 Codex/사용자.

### 2026-09-27 — 웹 사진 프레임 배경 중립화

- 사용자 캡처의 초록 사각형 피드백에 따라 medicinePhotoFrame 배경을 intro-soft→intro-bg로 변경. 양 테마에서 페이지 배경과 통일, 얇은 기존 테두리 유지. 원본 사진의 파란 배경·약 모양·각인·색상은 변경하지 않음.
- TypeScript 포함 build·diff check 통과. 스타일 1값 변경으로 추가 테스트 미작성. 로컬4174만 반영, 공개 미배포. 다음 담당 Codex.

### 2026-09-27 — 웹 선택 약품 사진 2종 영역

- 신규 medicinePhotoRepository.ts·MedicinePhotos.tsx: 앱의 공식 사진 JSON/박스 검증 manifest를 Vite URL asset로 재사용. 최초 약 선택 때만 fetch/cache, 보험/품목 코드 유일 매칭, 이름 추측 없음. 박스 권리·품목·crop 검증, 비율 유지·이미지 오류 상태·테마 프레임. PatientWebPage 상세에 낱알/박스 영역 표시.
- 박스 manifest는 현재 0건이므로 실사진 대신 준비 중을 표시한다. 낱알 원본은 색상 변경하지 않는다. Vite fs allow는 웹 루트와 앱 공개 data 폴더만 허용(환경 파일 포함 안 함). 사진 JSON은 별도6.65MB asset이며 초기 JS에 넣지 않고 선택 시 조회; 추후 크기 최적화 여지 있음.
- 검증: 웹58개·최종 build·diff check. Chrome390/1440px에서 검색 RPC만 fixture로 대체 후 실제 공통 manifest 코드 매칭·공식 URL 이미지 렌더·박스 미제공·가로 overflow 검사. /private/tmp/yakri-web-photos-1440.png 육안 확인. 실제 DB 검색 서버 응답은 이번 브라우저 QA에서 미검증. 로컬4174만 반영, 공개 미배포.

### 2026-09-27 — 앱 버튼 selectionClick 햅틱 통일

- 사용자 요청대로 하단 메인 버튼의 `selectionClick`을 활성 버튼의 실제 콜백 경계에 공통 적용. 텍스트/아이콘/확인/재시도·선택 칩·메뉴·버튼형 홈/설정 행·약국 핀·상단 뒤로가기/닫기 포함. null 콜백은 그대로 유지. 일반 영역·입력·스크롤·지도 배경·체크박스·스위치에는 추가하지 않음. 로그인 완료의 자동 lightImpact 제거로 버튼 외 자동 진동 및 로그인 버튼 중복 방지. 상세 구조는 ARCHITECTURE 버튼 햅틱 절.
- 변경 경로: 신규 `lib/ui/core/interaction/yakri_button_haptics.dart`, `lib/ui/core/theme/yakri_theme.dart`, 공통 `yakri_app_bar.dart`/`yakri_editorial.dart`/`medicine_photo_reference.dart`, 각 기능의 버튼 콜백(홈·인증·온보딩·검색/처방전·문의/방문·기록·복용약·설정·피드백 및 preview), 신규 `test/ui/core/widgets/yakri_button_haptics_test.dart`, 로그인 햅틱 기대값 `test/widget_test.dart`, 이 문서·ARCHITECTURE. 기존 Splash 모션·사용자 변경 보존.
- 검증: format·analyze 무결점, 전체 Flutter **169개 통과**, diff check 통과. 신규 3개 테스트에서 플랫폼 채널을 검사해 텍스트/아이콘/칩 각각 selectionClick 1회, 비활성·입력·스크롤 0회, 실제 홈 버튼/하단 설정 메뉴/공통 뒤로가기 1회 및 이동 정상 확인. 기존 로그인·하단 메뉴 회귀 통과. 진동의 실제 촉감은 도구로 확인하지 못하며 실기기 사용자 확인 필요.
- 기존 설정·서명 유지 iOS Simulator debug 및 device release **39.7MB** 빌드 성공. 사용자 지정 기기 유지: iPhone 18 Pro `90702C37-ABCF-4D77-B4DF-65E1AE024B0A` 업데이트 설치·실행 PID**76003**, 다크 홈 캡처 육안 정상(`/private/tmp/yakri-button-haptics-home.png`). GreenVision `00008140-000A2D820CE0801C` release 업데이트 설치 성공(databaseSequenceNumber **3048**). 앱 삭제·데이터 초기화·아이콘 교체·공개 배포·push 없음.
- GreenVision `devicectl device process launch --terminate-existing` 정상 실행 성공(exit 0). 다음 담당 Codex/사용자: GreenVision에서 홈·뒤로가기·확인 버튼의 진동 감각 확인.

### 2026-09-27 — 제공 HAR 분석·소개와 구분한 웹 검색 제목

- HAR 전체39entry/36본문 해독·분류. 실제8열·간격·Out easing·duration 값을 검색 화면 CSS로 재해석. 사용자 후속 피드백에 따라 소개와 반복되는 2행 들여쓰기 제거, 단일 36–64px 제목으로 변경. 분석 근거·적용/제외 값은 [design-web-search-reference.md](../design-web-search-reference.md).
- 웹55개·최종 TypeScript 포함 build·diff check, Chrome/WebKit 12조건 계정 펼침·첫 화면 검색 노출·overflow 확인. 다크 캡처 육안 확인. 애니메이션 타이밍은 소스 기반 구현이며 이번 QA는 모션 감소 상태 배치 검사. 로컬4174 반영, 공개 미배포. 다음 담당 Codex.

### 2026-09-27 — 두 디자인 레퍼런스 기반 웹 검색 구성

- bleibtgleich.dev 현행 HTML 및 로컬 보관 HTML, Obscura 보관 source(site.css의 12열 그리드·app.js slide reveal) 확인. Obscura 경로는 `/Users/daoule/Desktop/학생 마켓/reference/obscura/`. 원본 폰트·자산·스크립트를 앱에 복사하지 않고 기존 YakRi 팔레트와 CSS로 재해석.
- 앞선 웹 검색 CSS 두 블록을 정리하고 2행 대형 타이포·비대칭 검색/지원 안내·얇은 구분선·제목 슬라이드 등장(동작 줄이기 대응) 적용. 검색 결과는 아래, 계정은 접힌 상태 유지. 공개 배포 없음.
- 웹55개·TypeScript 포함 build·diff check, Chrome/WebKit 390/768/1440×2테마 12조건 및 계정 열기/닫기 확인. 다크 데스크톱 실제 캡처 육안 확인. 사용자 디자인 최종 확인 대기; 기능 테스트 통과를 미적 만족으로 판단하지 않음. 다음 담당 Codex.

### 2026-09-27 — CLI Road Light 최신 빌드·설치 결과

- 승인된 Splash와 다른 미커밋 변경 보존. 앱 소스·아이콘·서명 설정 변경, 앱 삭제·데이터 초기화, 공개 배포·push 없음. 변경 경로: 이 문서와 `design/motion/yakri-splash/qa-20260927-cli/` 녹화·캡처.
- 이번 재검증: Splash 관련 Dart 6파일 format 0변경, analyze 무결점, Flutter 전체 **166개**, Node 플레이어 **3개** 통과, diff check 통과. 첫 테스트는 샌드박스 localhost socket 제한으로 실패, 권한 부여 후 전체 재실행 성공. 실제 painter 픽셀 테스트에서 이동빛·중앙 bridge 가림·점선 4개·동작 줄이기 고정 형상 검증. 라이트/다크·완료 콜백 1회·재빌드 재생 방지·시작 분기 회귀 통과.
- 기존 `.env.auth.json`을 출력 없이 사용해 iOS simulator debug와 기존 서명 device release(39.7MB) 최신 빌드 성공. CocoaPods/Swift Package 혼용 안내는 출력됐으나 빌드 통과; 의존성 구조 변경 없음.
- 사용자 선택 **GreenVision + iPhone 18 Pro Simulator**. Simulator `90702C37-ABCF-4D77-B4DF-65E1AE024B0A` 업데이트 설치 성공, dark PID70018/light PID70107 실행. 녹화 접촉시트 육안 검수에서 네이티브 테마 배경→리본 성장·길빛·점선→로고 퇴장→기존 홈 확인, 화면 겹침 없음. 라이트 재실행 정상. 시스템 테마 원래 dark로 복원.
- GreenVision `00008140-000A2D820CE0801C` release 업데이트 설치 성공(databaseSequenceNumber **3040**), `devicectl device process launch --terminate-existing` 실행 성공(exit 0). iPad 미설치. 실기기 화면 육안 검수·프레임 성능은 미확인으로 실행 성공과 구분한다.
- 동작 줄이기는 Flutter 실제 painter/280ms 완료 위젯 테스트 통과. OS 설정을 켠 기기 실행은 미확인: Computer Use에서 Simulator 이름/경로 모두 Invalid app, 앱 목록에도 없어 설정 UI 제어 불가. 접근성 설정은 변경하지 않음. 다음 담당 Codex/사용자: GreenVision 육안 검수 및 OS 동작 줄이기 실행 확인. 재설계 불필요.
- 증거: `design/motion/yakri-splash/qa-20260927-cli/yakri-road-{dark,light}.mov`, 각 `-contact.png`, `yakri-road-light-home.png`. 기존 saved-v2/slim/원본 tar.gz 보존.

### 2026-09-27 — 웹 검색 가독성 피드백 재수정

- 사용자가 이전 중앙 검색 배치의 가독성 저하를 지적. 제목·검색·안내를 1040px 공통 읽기 축으로 통일, 검색 카드 배경과 입력 배경 분리, 본문 14–17px, 제목 크기·자간 완화. 검색 결과는 아래에 표시해 검색창이 검색 후 옆으로 이동하지 않도록 변경.
- 검증: 웹55개·build(TypeScript 포함)·diff check, Chrome/WebKit 3크기×2테마 12조건 및 계정 펼침 확인. 로컬4174 반영, 공개 미배포. 앞선 가독성 완료 판단은 사용자 피드백으로 수정됨. 다음 담당 Codex.

### 2026-09-27 — CLI GPT-6 Sol 인계: 승인된 Splash 빌드·설치

- 사용자 요청: 실제 앱 적용/설치는 CLI에서 이어간다. Desktop에서는 이번 인계만 작성했으며 빌드·기기 설치를 실행하지 않았다.
- 시작 위치 `/Users/daoule/Desktop/YakRi`, 현재 브랜치 `codex/feature/medicine-catalog`. AGENTS.md와 이 절, 아래 Road Light 완료 기록, ARCHITECTURE의 Splash 절을 먼저 읽는다. 전체 저장소 재탐색 대신 Splash 관련 경로부터 확인한다. 미커밋·동시 작업 변경이 많으므로 reset/일괄 되돌리기/일괄 커밋 금지.
- 이미 반영됨: `apps/patient_app/lib/ui/features/splash/widgets/yakri_splash_stage.dart` 기본 폭 28, 길빛 1회→점선 4개, bridge 뒤 가림. `yakri_splash_style.dart`·tokens·preview·exporter·테스트까지 구현됨. 새로 제작하거나 MP4를 앱에 삽입하지 않는다. 정확한 타임라인은 ARCHITECTURE를 따른다.
- CLI 할 일: (1) 진행 중 표에 빌드·설치 범위를 등록하고 최신 변경 확인 (2) 기존 실행/환경설정 문서를 확인해 비밀값 출력 없이 설정 사용 (3) format/analyze/flutter test 재검증 (4) 연결 기기 목록을 조회하고 사용자가 지정한 대상에 빌드·설치·실행. 대상이 불분명하면 설치 전에 물으며, 과거 기기 ID를 그대로 신뢰하지 않는다. 앱 삭제/데이터 초기화하지 않는다. 시뮬레이터는 지원되는 debug 모드, 실기기 release는 기존 서명 설정을 유지한다.
- 실행 확인: 네이티브 첫 배경→Flutter Splash→현재 시작 분기 화면의 연속성, 라이트/다크 가독성, 점선 4개·중앙 가림, 종료 콜백 1회·화면 겹침 없음, 동작 줄이기, 재실행을 점검. 네트워크/로그인/권한 설계나 다른 화면 UI는 이번 범위에서 변경하지 않는다. 테스트용 시스템 설정을 바꿨다면 원래 상태로 복원한다.
- 유지: 1500ms, 정제 로고 모티프, 현재 앱 런처 아이콘, 기존 `saved-v2`·slim 파일·`concepts/pre-road-motion-source.tar.gz`. 재설계·아이콘 교체·공개 배포·스토어 제출·Git push는 이번 요청에 포함하지 않는다.
- 완료 보고: 실제 설치한 기기/빌드 모드/실행 결과/테스트 수/미확인 사항을 이 문서에 남긴다. Desktop 기준 Flutter 166개·analyze·플레이어 3개 통과는 이전 검증이며 CLI에서 다시 실행한 결과와 구분한다.


### 2026-09-27 — Splash Road Light 적용

- 사용자 승인대로 앱 Stage 기본 폭 28, 광택/외곽 glow 제거, 길 위 빛 1회 이동 후 고정 점선 4개, 중앙 리본 뒤 가림을 구현했다. 토큰·Style·IDE preview·exporter 동기화. 1500ms·콜백·테마 배경·다음 화면 마운트 경계 유지. 앱 아이콘은 미교체.
- 기존 `saved-v2`·slim 영상 보존. 직전 소스는 `design/motion/yakri-splash/concepts/pre-road-motion-source.tar.gz`. 실제 Flutter 라이트/다크 91프레임씩 내보내 `road-*.mp4/png`와 `frames/road-*.png` 생성, `compare.html` B를 새 모션으로 갱신. `road-review.png`는 실제 웹뷰 완료 화면 캡처.
- 검증: Flutter 전체 166개 통과(실제 painter 픽셀로 점선 4개·이동·가림·감소 모션 추가 검증), analyze 무결점, dart format·diff check, Node 플레이어 3개 통과. 중간 라이트/완성 다크 렌더 육안 확인, 웹뷰 재생 후 1050ms 복귀 및 새 로고 표시 확인.
- 이번에는 소스와 로컬 리뷰만 갱신했다. iOS/Android 재빌드·기기 재설치·실기 성능은 미검증. 다음 담당 Codex: 다울 모션 검토 후 설치 요청 시 최신 빌드. 상세 모션 명세는 ARCHITECTURE Splash 절.

### 2026-09-27 — 웹 검색 첫 화면 위계 정리

- PatientWebPage: 검색 우선 헤더·로그인 불필요 안내, 계정 패널을 기본 닫힌 native details로 이동(계정 상태 유지), 초기 빈 결과 열 제거 후 검색 시 두 열 표시. 약품명 라벨 통일, 동작 없는 앱 전용 촬영 버튼은 안내로 변경. 시연·가입/응답 제한 안내는 하단에 보존.
- product.css: 기존 소개 팔레트·토큰을 이용한 중앙 검색 영역과 모바일 계정 패널. 인증 Repository·API·권한은 변경하지 않음.
- 검증: typecheck·웹55개 테스트·build·diff check 통과. Chrome/WebKit 390/768/1440px×라이트/다크 12조건에서 첫 화면 검색 입력 노출, 가로 overflow 없음, 계정 열기/닫기 확인. 캡처 `/private/tmp/yakri-search-after.png` 육안 확인. format/lint 스크립트는 package.json에 없음; 기존 스타일 유지.
- 로컬 `http://127.0.0.1:4174/#/web` 반영, 공개 배포 미수행. 실제 계정 로그인 서버 요청은 이번 QA에서 실행하지 않음. 다음 담당 Codex: 사용자 추가 화면 피드백에 이어 진행.

### 2026-09-27 — 소개 히어로 마침표 폭 보강

- Claude 수정 완료 확인 후 IntroPage.tsx의 마침표에 전용 클래스, intro.css에서 점의 음수 자간 해제와 오른쪽 여유 폭 추가. 기존 글자 clip 보강·한글 자간·들여쓰기·모션 보존. 최신 로컬은 이미 전체 점을 표시했으나 더 좁은 glyph 요소 폭을 보강. 상세 관찰과 수치는 TROUBLESHOOTING 참조.
- 검증: 웹54개·typecheck·build·diff check, Chrome/WebKit 6개 크기×2테마 총24조건, strict clip glyph 폭/수평 overflow 검사 통과. /private/tmp/yakri-title-webkit-after.png 육안 확인. 로컬 개발 서버 127.0.0.1:4174 실행. 공개 배포하지 않음. 다음 담당 Codex.

### 2026-09-27 — 알약+길 로고 정제 시안

- 기존 `yakri-brandmark.png`를 입력으로 이미지 생성 도구에서 얇은 외곽 리본, 넓은 내부 여백, 점선 4개, 절제된 민트→시안 그라데이션 시안을 제작했다. 대각선 캡슐과 중앙 교차부 유지 여부를 생성 이미지에서 육안 확인했다.
- 결과: `design/motion/yakri-splash/concepts/capsule-road-refined-v1.png`; 재현 프롬프트·원본·상태는 동명 JSON. 기존 로고와 Splash 및 앱 소스는 미수정.
- PNG 콘셉트이며 편집 가능한 벡터/배포용 아이콘 세트가 아니다. 소형 크기 실기 검증 및 Splash 최종 실루엣 일치는 선택 확정 후 진행한다. 코드 변경이 없어 앱 테스트는 미실행.

### 2026-09-27 — Splash 리뷰 플레이어 검은 화면 수정

- 실제 웹뷰에서 video readyState=4/currentTime 정상인데 1050ms 로고·라이트 배경까지 안 보이는 현상 재현. 내부 디코더/합성기 원인은 미확정. 기존 메타데이터 검사만으로 정상 판정한 한계 인정.
- 비교/기본 리뷰 페이지를 실제 Flutter 프레임 Canvas 재생으로 교체(`frame-player.js`, `frames/`). 동시 재생·감속·정지·탐색, 종료 시 완성 로고 복귀 및 상태 안내. 원본 보관 디렉토리·영상·Flutter 앱 미수정.
- node 문법·3개 플레이어 회귀 테스트·diff check 통과. 웹뷰 새로고침 후 실제 로고/라이트 배경 표시 및 종료 복귀 확인. detailed 근거는 TROUBLESHOOTING, atlas 재생 구조는 ARCHITECTURE.
- 다음 담당 Codex: 사용자 동일 페이지 재생 확인. 이번 변경은 로컬 미리보기만이며 앱 재빌드/재설치 불필요.

### 2026-09-27 — Splash 원본 보관·슬림 비교안·Open Link 아이콘 탐색

- 사용자 요청 순서대로 v2 원본을 `design/motion/yakri-splash/saved-v2/`에 보관한 뒤 두께 40→32(20% 축소) 비교안을 제작했다. 원본 HTML/PNG/MP4와 수정 전 편집 소스 tar.gz 보존, 원본 영상 복사 일치 확인. 전체 저장소 백업이나 Git 커밋은 아님.
- Splash Stage에 너비 파라미터, Style/토큰에 원본·슬림 값, IDE 네 가지 미리보기, exporter의 SPLASH_SLIM 옵션. 앱 기본값은 원본 유지, 기기 재설치/로고 교체 없음. 재현·복원 경계는 ARCHITECTURE Splash 절 참조.
- `compare.html`에서 원본/슬림 × dark/light 네 영상을 동시 재생·탐색. 라이트·다크 각 91프레임에서 슬림 MP4/PNG 생성, 정지 비교 육안 확인. 브라우저 네 영상 모두 650ms 탐색 및 로딩 정상 확인. analyze 무결점, 전체 Flutter 163개 테스트 통과(기본값 유지·슬림 너비·워드마크 위치 고정 회귀 추가).
- 후속 요청으로 캡슐·점선에서 벗어난 별도 이미지 시안 Open Link 생성. `concepts/open-link-v1.png` 및 같은 이름 JSON에 built-in image_gen 사용·전체 프롬프트·초안 상태 기록. 두 리본 사이 열린 Y형 공간으로 연결을 표현. 비교 페이지 하단에 표시. 생성형 래스터이며 SVG/앱 아이콘/모션 적용은 미수행, 상표 유사성·소형 가독성 최종 검토 전.
- 다음 담당 Codex: 다울이 원본/슬림 및 새 방향을 선택한 뒤에만 앱 기본안·아이콘 변경. 원본 보관 폴더는 덮어쓰지 않는다.

### 2026-09-27 — Splash v2 · 라이트/다크 분리와 연속 리본

- 사용자 지적의 원인: v1은 두 모드 모두 navy로 시작하고 마지막 배경만 전환했으며, 단순 벡터와 원본 PNG의 다른 윤곽을 교차 페이드했다. 같은 경로가 가늘게 시작해 리본으로 넓어지는 방식으로 교체. 원본 아이콘 파일은 유지하며 Splash의 캡슐·도로·S리본만 벡터 재구성. 색상·타임라인·배포 경계는 ARCHITECTURE Splash 절 참조.
- 변경: Splash Stage/Style 및 토큰, 테스트·프레임 exporter, iOS SplashCanvas.colorset/LaunchScreen, Android 테마 색상·launch_background·API31 스타일. 기존 다른 작업 보존. HTML·두 MP4·테마별 poster/comparison·실제 Simulator 라이트/다크 녹화 갱신. 외부 2개 레퍼런스 크롭은 HTML 비교용으로만 저장하고 출처 표시, 앱 미포함.
- 검증: Flutter 전체 161개 통과, analyze 무결점, 포맷·diff check 통과. 테마별 91프레임 내보내기 및 중간/완성 프레임 확인. iOS Simulator debug·Android debug APK 빌드 성공. iPhone 18 Pro에 설치 후 dark PID52119/light PID52243 실행, 녹화에서 네이티브→리본→홈 확인. 검증 후 Simulator는 원래 다크 모드로 복원.
- 미리보기 `http://127.0.0.1:4186/`: WebKit의 HTTP Range 미지원으로 탐색이 0초로 돌아가던 문제를 Blob 로딩으로 수정, 실제 630ms/1050ms 탐색 및 감속 재생 확인. 프레임 exporter의 암묵적 테마 보간도 0ms로 고정. 원인·재발방지는 TROUBLESHOOTING.
- 남은 제한: GreenVision 미설치, Android 기기 재생/실기기 프레임 비용/VoiceOver는 미검증. 다음 담당 Codex — 다울의 실제 시각 피드백을 기준으로 세부 템포만 조정. 새로운 앱 아이콘 채택 또는 다른 화면 변경은 이번 범위 아님.

### 2026-09-27 — Splash 브랜드 쇼릴 · Paths Converge

- 사용자 직접 요청으로 이번 Splash 구현을 Codex가 담당. 캡슐 궤적·곡선의 합류→기존 정식 로고→워드마크·문장→테마 canvas의 1.5초 연출. 새 네트워크/패키지 의존성 없음. 상세 타임라인·접근성·네이티브 연속성·재생성 방법은 [ARCHITECTURE.md](../ARCHITECTURE.md)의 Splash 절이 단일 기준.
- 변경: `lib/ui/features/splash/views/splash_screen.dart`, 신규 `widgets/yakri_splash_stage.dart`·`previews.dart`, `YakriMotion`·신규 `YakriSplashStyle`, `design/tokens/tokens.json`, Splash 회귀 테스트·`widget_test.dart`, `tool/export_splash_frames.dart`. 기존 미커밋 테마 변경은 보존.
- 산출물: [재생 미리보기](../../design/motion/yakri-splash/index.html), 라이트/다크 각 약 234KB MP4(780×1688, 60fps), 로고 완성 poster, 실제 Simulator 시작·홈 전환 영상. 로컬 미리보기는 `http://127.0.0.1:4186/`에서 열어 재생 완료·0.25배 속도·스크럽을 검증했으며 외부에 게시하지 않음.
- 검증: 포맷·정적 분석 무결점, Flutter 전체 160/160 통과. 신규 6개는 완료 1회·재빌드 재생 방지·dispose·라이트/다크 배경/상태바·작은 가로 화면/2배 글자·동작 줄이기 검증. 실제 Flutter 프레임 182장 내보내기 및 중간/완성 프레임 육안 점검. iOS Simulator debug·Android debug APK 빌드 성공. iPhone 18 Pro Simulator 설치·실행(PID 46693), 녹화에서 궤적·브랜드 완성·기존 다크 홈 진입 확인.
- 남은 제한: Android는 기기 재생 미검증, GreenVision 실기기 미설치, 실제 기기 프레임 비용/VoiceOver는 미측정. 다음 담당은 Codex(다울의 시각 피드백 반영); 다른 앱 화면의 UI/UX 범위는 이번 작업에 포함하지 않음.

### 2026-09-27 — 기기 언어별 앱 표시 이름

- iOS Info.plist 기본 YakRi, en/ko InfoPlist.strings·Xcode 리소스 등록. Android Manifest @string/app_name, 기본 values YakRi·values-ko 약리. OS 언어 매칭 기준, 내부 메뉴 전체 번역은 아님. 구조/공식 근거는 ARCHITECTURE 참조.
- 검증: plutil 4개 통과, Simulator 번들 한국어/영어/기본 이름 확인. Android debug APK 빌드·aapt 기본/일본어/프랑스어 YakRi·한국어 약리 확인. Flutter 154개·diff check 통과. Dart 변경 없음.
- Simulator debug 설치·실행 PID 38581, GreenVision release 39.7MB 설치 seq 3016. Android는 APK 검증만이며 기기 설치하지 않음. 실제 언어 변경 후 런처 캐시 반영은 OS에 따름. 다음 담당 Codex.

### 2026-09-27 — 홈 여백·펼침 타임라인 통합

- 홈 spaceBetween→start로 변경, 내 활동은 검색 영역 아래 일정 32px 간격. 증상 펼침은 YakriExpandablePanel 한 타임라인에서 높이·슬라이드·opacity 처리. 원인/검증은 TROUBLESHOOTING, 구조는 ARCHITECTURE 참조. 기존 내 활동 하단 정렬 요구보다 최신 큰 중간 여백 해소 요청을 우선 적용.
- 전체 Flutter 154개·analyze·format·diff check 통과. Simulator debug 설치·실행 PID 34674, GreenVision release 39.7MB 설치 seq 3008. 실제 프레임 비용 측정은 하지 않았으며 기기 모션 육안 확인 필요. 다음 담당 Codex.

### 2026-09-27 — 증상 카드·단계별 펼침 UX

- 홈 초기에는 다른 검색 카드와 같은 증상 카드만 표시. 클릭하면 기존 contentSwap 380ms·10px 슬라이드인으로 분류 영역 펼침, 재클릭 접기. 상위 텍스트 탭/밑줄과 하위 둥근 버튼을 구분하며 분류 선택 전에는 하위 줄 미표시. initialSymptom이 있는 결과 화면은 해당 분류를 바로 표시. 가로 스크롤 유지.
- 변경: home_screen의 공통 카드 옵션, SymptomSelector, 홈/검색/전체 흐름 테스트. ARCHITECTURE 2단계 증상 탐색 참조. 서버·20개 검색 계약 변경 없음.
- 검증: 전체 Flutter 153개·analyze·format·diff check 통과. Simulator debug 설치·실행 PID 30607, GreenVision release 39.7MB 설치 seq 3000. 실기기 모션의 시각적 감각은 사용자 확인 필요. 다음 담당 Codex.

### 2026-09-27 — 5개 분류·20개 세부 효능 검색

- 기존 6개와 추가 14개 모두 Domain/계약/Edge 허용 목록에 연결. 홈·검색은 SymptomSelector 공통 두 줄 가로 스크롤: 상위 선택은 하위 목록만 바꾸고 세부 선택 시 검색. 목 아픔→인후통, 더부룩함→복부팽만 명시. 개인 추천/노출 순위 없음. 구조는 ARCHITECTURE, 개발 경계는 LEGAL_COMPLIANCE 참조.
- 서버 symptom-search 배포 완료. 실제 20개 모두 정상 응답·효능 검색어 포함 확인. 조회 개수는 [검증 보고서](../reports/2026-09-27-grouped-symptom-search.md). Flutter 전체 152개·Deno 8개·analyze·format·diff check 통과.
- Simulator debug 설치·실행 PID 26281, GreenVision release 39.7MB 설치 seq 2992. 공개 검토 DEC-006 미확정 유지, 실기기 세부 UX 육안 확인은 사용자 확인 필요. 다음 담당 Codex.

### 2026-09-27 — 스크롤 경계·헤더 심도

- YakriAppBar 제목 영역 불투명도 강화, 28px 아래 확장에서만 필터 페더. AdaptiveBody 공통 YakriScrollEdges 추가: 남은 세로 내용 방향만 18px 페더, 끝에서는 제거, 터치/접근성 유지. YakriGlassStyle/디자인 glass 토큰 대응. ARCHITECTURE·TROUBLESHOOTING 참조.
- 전체 Flutter 150개·analyze·format·diff check 통과. 키보드/큰 글자 frame 중 갱신 회귀 해결. Simulator debug 설치·실행 PID 17252, GreenVision release 39.7MB 설치 seq 2976. 헤더 겹침 개선의 실기기 시각적 확인은 사용자 확인 필요. 다음 담당 Codex.

### 2026-09-27 — 홈 첫 진입 웹 CSS 모션

- 제목 560ms reveal, 검색·촬영·증상·활동 520ms panel/55ms 순차 등장. layout 높이는 유지, root 홈 공간 이동 중첩 제거. 상세 값/경계는 ARCHITECTURE 홈 첫 진입 절 참조. 변경: home_screen, YakriHomeReveal 신규, YakriMotion/디자인 토큰, root fade 공간 이동 옵션, 홈/전체 흐름 테스트의 등장 완료 대기.
- 검증: 새 지연/완료/프로필 rebuild 미재실행·동작 줄이기 테스트 포함 전체 Flutter 148개, analyze/format/diff check 통과. Simulator debug 설치·실행 PID 13200, GreenVision release 39.7MB 설치 seq 2968. 실제 기기 시각적 타이밍 확인은 사용자 확인 필요. 다음 담당 Codex.

### 2026-09-27 — 홈 닉네임 로딩 레이아웃 안정화

- home_screen에서 로그인 첫 프레임부터 일반 인사말 표시, 닉네임 완료 시 같은 한 줄 Text만 갱신. 긴 이름은 말줄임하여 높이 변화 방지. 홈 회귀 테스트에 지연 응답 전후 좌표 검사 추가. 원인/해결은 TROUBLESHOOTING 참조.
- 전체 Flutter 146개·홈 6개·analyze·format·diff check 통과. Simulator debug 설치·실행(PID 8320), GreenVision release 39.7MB 설치(databaseSequenceNumber 2960). 실기기 첫 진입 육안 확인은 사용자 확인 필요. 다음 담당 Codex.

### 2026-09-27 — 지도 핀·반경 개수·지도/사진 테마 개선

- 공통 지도에 작은 약국 표시·밀집 숫자 묶기·확대와 최대 줌 선택 적용. 공개 directory의 반경별 수를 캐시/조회해 버튼에 표시. 실제 문의 가입/발송 조건 유지. 0곳 안내는 제목과 전화 확인 문장으로 분리.
- 다크 지도는 배경 타일만 테마 명도 처리, 라이트는 원본 유지. 낱알 사진은 테마 프레임 적용, 원본 색상·각인·비율 유지. 원천 흰 배경은 남을 수 있음. 변경 경로: 공통 지도/사진 위젯, PharmacyDirectoryViewModel, inquiry_setup_screen, 지도 토큰과 테스트. 자세한 구조는 ARCHITECTURE, 원인과 재발 방지는 TROUBLESHOOTING 참조.
- 검증: Flutter 전체 145개·analyze·format·diff check 통과. iPhone 18 Pro Simulator debug 설치·실행(PID 2917), GreenVision release 39.7MB 설치 완료(databaseSequenceNumber 2952). 실기기 지도/다크 사진 육안 확인은 사용자 확인 필요.
- 남은 사항: 실제 앱 문의 가입 약국 온보딩(현재 0), 공개 지도 공급자 DEC-001, 제품 박스 사진의 이용권한/실제 이미지 확보. 다음 담당: Codex.

### 2026-09-27 — 실기기 QA 4건 수정·문의 전 주변 지도

- 출처 GIF 투명 합성에 이어 상세 원문 공통 MedicineInformationSection 적용. 문장 끝 단락과 긴 열거문 괄호 밖 쉼표에 whitespace만 추가, 제목 아이콘·행간 1.8·같은 카드 안 전체 조치 안내 유지. 원문 텍스트/문장부호 제거·요약·의학적 분류 없음. 큰 글자/320px와 원문 보존 테스트.
- 약품명 입력 onTapOutside와 드래그로 키보드 닫기, 하단 action에 viewInsets 적용해 키보드 위 표시. TextFieldTapRegion으로 action 탭 시 키보드가 먼저 닫히면서 터치가 유실되는 문제 방지. 여백 터치 후 입력 보존·키보드 위 버튼 클릭→문의 설정 검증.
- 실기기 주변 0 원인: 공개 directory 25,820건과 실제 문의 가입 약국 0곳(활성 staff 0명)을 혼동. 공개 위치를 기존 RPC+좌표 조회→DirectoryRepository→ViewModel→지도에 별도 연결. 현재 문의 응답이 없어도 위치 핀/주소/전화 확인. 반경 선택을 간결한 가로 배열로 변경, 제목 주변 약국 찾기, 근거 없는 영업 중 안내 삭제. 문의 대상 보호 조건·DB RLS 유지. [원인·검증](../TROUBLESHOOTING.md).
- 원격 anon 테스트: 대림대 부근 테스트 위치 1km directory 25곳 조회. 전체 Flutter 139개/analyze/포맷/diff/계약 검사 통과. 공개 위치와 직접 응답 구분·참여 0이어도 위치 표시/문의 disabled·반경 race/오류 구분 검증. 사용자 실제 GPS와 지도 타일 시각 확인은 재설치 후 필요.
- Simulator debug 빌드·설치·실행 완료. GreenVision 서명 release 39.7MB 빌드 완료. 첫 설치는 CoreDevice/RemotePairing 터널 오류였으나 재시도에서 GreenVision 설치 성공(databaseSequenceNumber 2944). 자동 실행/실기기 지도 시각 검수는 미수행.

### 2026-09-27 — 출처 GIF 흰 배경 제거

- 실기기 다크 출처 패널에서 흰 사각형이 튀는 문제 수정. 흰 컨테이너를 제거하고 MfdsSourceMark에서 GIF 흰 픽셀은 투명하게, 문양은 테마 textPrimary로 합성. 원본 asset 파일·문구·레이아웃은 변경하지 않음.
- 라이트·다크 실제 렌더 픽셀 검증 2건(흰 여백=패널색, 문양 유효) 및 다크 PNG 육안 확인. 전체 Flutter 129개·analyze·포맷·diff 통과. 실기기 재설치 전이며 사용자가 보고할 나머지 문제와 함께 후속 빌드 가능.

### 2026-09-27 — 앱 내 약국 응답 위치 지도

- 사용자 요청에 따라 응답 목록·순위 번호를 지도 위치 핀으로 대체. 모든 핀에 동일한 크기·색상을 사용하고 선택 시 약국명·주소·직접 응답 상태·시각·만료 시각과 상세 버튼만 표시. 만료 응답도 위치는 확인할 수 있으나 재확인 필요로 표시. 좌표 없는 약국은 임의 지오코딩 없이 별도 확인 메뉴로 상세 접근 유지.
- 계약 PharmacySummary에 nullable latitude/longitude 추가 후 공개 pharmacies.location 조회를 연결. 실제 공개 API EWKB 좌표를 확인하고 WGS84/범위/유한값 검사·GeoJSON 지원 Data decoder 구현. 기존 소유권 RLS·서버 스키마·약국 문의 발송 기준은 변경하지 않음.
- 개발용 flutter_map 8.3.2/OSM 사용, 출처 링크·앱 User-Agent·기본 HTTP 캐시·타일 오류 안내/재시도 적용. 현재 위치 추적 핀은 없음. 공개 지도 공급자 DEC-001은 미확정. 지도 자체가 광고 여부를 해결한다고 확정하지 않음. 상세 [구조](../ARCHITECTURE.md)·[준수 기준](../LEGAL_COMPLIANCE.md).
- 검증: 전체 Flutter 127개·analyze·포맷·diff·계약 YAML/토큰 JSON 검사 통과. 실제 API 좌표 해석, 잘못된 좌표 거부, 핀 선택→해당 약국 상세, 위치 미제공 상세 접근 테스트 포함. iOS Simulator debug 빌드·설치·실행 완료. 실제 약국 응답을 가진 계정의 지도 타일·실기기 시각 검수는 남음.
- 표시 범위는 현재 문의에 응답한 참여 약국. 지역 전체 약국/실시간 영업 상태를 표시하는 지도는 아님. GreenVision 서명 release 39.7MB 빌드·설치 완료. 실기기 자동 실행·지도 시각 확인은 수행하지 않았으며 사용자가 앱을 열어 확인 필요.

### 2026-09-27 — 뒤로가기·두통 사진 재검사·위치 주소 오류 수정

- 공통 YakriRoute에 전체 화면 오른쪽 스와이프 뒤로가기 추가. 최소 거리/속도 확인 후 정상 maybePop 전환을 실행. root·모달 뒤 화면·전환 중·키보드/텍스트 입력 중에는 실행하지 않음. 가로 스크롤의 gesture arena와 PopScope를 존중. 손가락을 따라가는 interactive iOS pop 구현은 아니며 손을 놓은 뒤 웹 기준 전환 실행.
- 실제 두통 서버 응답 726품목과 로컬 색인 품목 누락 0 확인. 미검증 55개 소량 재검사: 54개 정상, 프리나정(199802621) 1개는 image/jpeg/HTTP200 헤더이나 실제 HTML404. 잘못된 사진 주소 제외·사진 통신 오류 재시도 버튼 추가. 현재 두통 정상 사진 557, 주소 미제공 168·원천 오류 1. 전체 최신 색인 verified 13,681·pending 11,750·미제공/원천 오류 1,980, 사용 가능한 공식 사진 주소 25,431. [사진 감사](../reports/MEDICINE_PHOTO_AUDIT_2026-09-26.md)·CSV 갱신.
- 사용자 붉은 `_dependents.isEmpty` 화면을 주소 시트 종료 회귀 테스트로 재현. 최초 예외는 호출자가 시트 역방향 애니메이션 종료 전에 TextEditingController를 해제한 것. Stateful 주소 시트가 controller를 소유·dispose하도록 수정. 상세 [트러블슈팅](../TROUBLESHOOTING.md).
- 검증: 전체 Flutter 123개·analyze·포맷·diff·Python 6개 통과. 중앙 스와이프/짧은·반대·수직 드래그/가로 자식 스크롤/PopScope/동작 줄이기 검사. 홈 두통→약 선택→검색→문의 확인→주소 입력→범위 설정 전체 위젯 흐름 통과.
- GreenVision release 39.2MB 업데이트 설치 완료. 자동 실행 시도는 기기 연결 해제로 실패(CoreDevice 4000), 직접 실행 필요. 부팅 iPhone 18 Pro Simulator(90702C37-ABCF-4D77-B4DF-65E1AE024B0A)에 최신 debug 설치·실행, 홈 캡처 정상 확인. 설치된 사진/포장 asset SHA256이 저장소와 일치(27,411품목). 이전 Simulator에는 최신 사진 asset이 없었음. 실기기 실제 위치 권한·서버 약국 조회/전체 시각 검수는 사용자 확인 필요.

### 2026-09-26 — 웹 기준 앱 화면 전환 정리

- 사용자 "웹 페이지처럼, 너무 다르게 하지 않기" 지시에 따라 웹 `App.tsx`의 170ms 퇴장→420ms 등장 순서를 적용. 기존 앱의 동시 primary/secondary fade·로그인 서로 다른 in/out duration으로 내용이 겹치는 경로 수정. 웹과 같은 cubic curve·18pt 등장/−8pt 퇴장·미세 scale·blur 적용, 별도 240ms 새 디자인 제안은 채택하지 않음.
- `YakriRoute`와 root MaterialPageRoute 테마를 같은 renderer로 연결해 기본 플랫폼 전환이 섞이지 않게 함. 로그인도 공통 `YakriFadeThrough` 사용·홈 안내 팝업 대기 시간을 전체 전환 590ms로 맞춤. 전환 중 입력 차단·숨긴 내용의 접근성 제외·동작 줄이기 적용.
- OCR·문의 설정·문의 결과·신고 단계는 웹 contentSwap(380ms·10pt·동일 cubic)에 맞추고 outgoing 위젯을 그리지 않아 이전 텍스트와 새 텍스트를 겹치지 않게 함.
- 수정: motion 토큰·theme·공통 route/content switcher·launch gate·5개 단계 화면·route/login 테스트. 전체 Flutter 116개·analyze·포맷·diff·토큰 JSON 검사 통과 후 covered 화면의 퇴장/재등장 transform도 보정, 관련 route/login 28개 재검증·최종 analyze 통과. 서명 release 39.2MB 빌드·GreenVision 업데이트 설치·실행 완료(devicectl exit 0). 이번 설치에는 박스 사진 구조도 포함되지만 실제 등록 박스는 0개. 실제 기기 프레임 성능·시각적 감각은 사용자 확인 필요.

### 2026-09-26 — 제품 포장 사진·crop 구조

- 사용자 요청에 따라 출처 조사 후 `MedicinePackagePhoto` 계약·모델·별도 검토 원장 asset과 Repository 결합을 구현. 정확한 MFDS 품목코드·사용 근거·포장 수량·확인 날짜·원본 픽셀 크기·검토된 여백 좌표가 필요. 낱알 원천 재수집으로 포장 원장이 덮이지 않는다.
- 약품명 검색·OCR/복용약 사진 브라우저·증상 화면에서 등록된 박스 사진을 낱알과 별도 표시. 원본 파일을 변형하지 않고 화면에서 crop, 원본 확대·출처 확인 제공. 제품코드 불일치·권한 근거 누락·범위 밖 crop을 제외한다.
- 실제 등록 박스 사진 **0개**. 식약처 현재 API는 낱알이고, 약학정보원·타이레놀 사이트에 복제/변형 제한이 확인됨. 사용자 직접 촬영 또는 제조사 허용 자료 경로를 비동기로 요청했다. 자료 없이 앱에 임의의 박스 사진을 붙이지 않았다. [조사·등록 절차](../reports/MEDICINE_PACKAGE_PHOTOS_2026-09-26.md).
- 검증: Flutter 전체 113개 통과 후 crop 비율·원본 보기·320px 큰 글자 위젯 테스트 1개 추가 통과, analyze·포맷·YAML·diff 통과. 이번 구조는 아직 휴대폰 업데이트 설치하지 않음. 실제 박스 원본을 확보한 뒤 crop 육안 검수·첫 품목 연결·실기기 확인 필요.

### 2026-09-26 — 설정 유리 헤더 경계 재수정

- 이전 고정 ClipRect 블러가 하단에서 끊기는 피드백 반영. `yakri_app_bar.dart`의 선택적 유리 헤더를 28pt 연장하고 ShaderMask로 블러·배경 자체를 아래쪽으로 소거. 블러 24sigma·낮은 배경 불투명도 적용. Apple 네이티브 Liquid Glass 구현과 동일하다고 주장하지 않는다.
- 포맷·정적 분석·전체 Flutter 110개 테스트·diff 검사 통과. 서명 release 39.1MB 빌드·GreenVision 업데이트 설치 완료(devicectl exit 0). 실제 스크롤 경계·명암과 GPU 비용은 실기기 육안 검증 필요.

### 2026-09-26 — 홈 탭 바 위치·설정 헤더 블러

- 실기기 스크린샷 피드백 반영. 홈 dock의 전체 하단 SafeArea + 추가 8pt 대신 안전 여백 절반(최소 8pt)을 사용해 기본 iPhone에서 약 25pt 낮춤. 내부 버튼 패딩은 유지.
- 공통 YakriAppBar에 선택적 반투명·16sigma 블러를 추가하고 설정 화면에 적용. 본문을 헤더 뒤로 스크롤시키며 초기 상단 콘텐츠 위치는 유지. 다른 화면은 기존 배경 유지.
- 변경: `home_screen.dart`, `yakri_app_bar.dart`, `settings_screen.dart`. 포맷·정적 분석·전체 Flutter 110개 테스트·diff 검사 통과. 두 변경을 포함한 서명 release 39.1MB를 GreenVision에 업데이트 설치 완료(devicectl exit 0). 자동 실행은 기기 잠금으로 거절되어 직접 실행 필요. 실제 기기 외관·홈 인디케이터 간섭은 설치 후 사용자 확인 필요.

### 2026-09-26 — 전체 공식 약품 사진 수집·코드 연결

- 사용자 추가 승인·RTF 키로 낱알식별 API 연결. 키 출력·앱 포함 없음. e약은요 4,774행·낱알식별 25,449행 전체 수집, 통합 고유 품목 27,411개.
- 공식 사진 주소 25,432품목 연결: 이미지 응답 확인 13,627·요청 제한/일시적 오류로 확인 대기 11,805·사진 주소 미제공 1,979. HTTP 실패를 사진 없음으로 오판한 초기 집계를 수정했으며, 대기 중인 공식 URL도 보존한다. 원천 URL 검사 25,465개 중 13,639 이미지 확인·11,825 HTTP 429·1 URLError. 향후 검증 도구는 429 즉시 중단·저장·재개하도록 보강. [전수 보고서](../reports/MEDICINE_PHOTO_AUDIT_2026-09-26.md)·[원인/해결](../TROUBLESHOOTING.md) 참조.
- 심평원 카탈로그 22,045개 중 공식 EDI_CODE 사진 연결 16,133개, 코드 충돌 0. 이름 유사성 자동 매핑 없음. 증상 목록/상세는 품목코드로 사진 연결. 약품명 검색에는 보험코드 연결 사진 표시. OCR 이름·복용약은 기기 내 별도 사진 검색에서 제품명/함량/제조사를 사용자 대조한다.
- 수정: 공통 MedicinePhoto 모델/Repository/사진 위젯, 검색·OCR·복용약·기존 예시 처방전 화면, 계약 schema·pubspec·사진 JSON asset, 수집/검증/색인 ETL·테스트, 보고서·CSV. 사진은 원본 비율·각인·치수·워터마크 보존. 사진 서버와 앱 요청에 YakRi 클라이언트 헤더 사용. 큰 글자 사진 시트 넘침은 전체 스크롤로 수정.
- 검증: Flutter 전체 110개 통과 후 최종 사진 상태·문구 변경 관련 9개 재검증 통과. Python 6개, analyze·YAML·diff 검사 통과. 최종 서명 iOS release 39.1MB 빌드·GreenVision 설치·실행 성공(devicectl exit 0). 증상 검색을 활성화한 내부 테스트 배포이며 App Store 공개 배포는 아니다. 전체 사진 응답 검증·육안 검수·현재 허가/판매 상태 확인 완료로 주장하지 않는다. 공개 출시 DEC-006은 유지.

### 2026-09-26 — 증상 검색 사진·가독성·출처 개선

- 사용자 실기기 캡처로 최초 release 검색 실행 확인. 목록은 약품명·제조사·공식 효능을 분리하고 카드 간격·본문 줄 간격을 확대했다. 상세 효능·주의사항은 별도 정보 카드로 표시한다.
- `contracts/openapi.yaml`에 선택 `imageUrl` 추가. 서버는 공식 MFDS HTTPS 낱알사진만 반환하고 이미지 변형 중복은 의료 필드 기준으로 병합한다. 앱 모델·화면에서 이미지 로딩/실패/미제공을 구분한다. 전체 원본과 각인·치수·워터마크를 보존하도록 contain으로 표시하며 일괄 crop/약 이미지 생성은 하지 않았다.
- 실제 치통 247개 중 199개에 이미지 URL 제공. 샘플 공식 이미지 다운로드·각인/치수 확인. 제공되지 않는 품목의 사진까지 확보한 것은 아니다.
- 작은 `출처 보기` 버튼에서 식품의약품안전처_의약품개요정보(e약은요), 조회·수정일, 공식 로고, 공공데이터포털 링크를 표시한다. 로고는 공식 홈페이지 `/images/inc/logo_slogan.gif` 원본이며 데이터 제공기관 출처 용도로만 사용한다. YakRi 운영/약품 추천 기관으로 오인하지 않도록 설명한다.
- 검증: Flutter 106개·Deno 7개 테스트, analyze, diff 검사 통과. 실제 데이터 기반 393px 레이아웃·출처 시트 캡처 검토(임시 이미지 미제공 fixture). 서버 재배포·실제 응답 사진 필드 확인. 서명 iOS release 32.4MB 빌드·GreenVision 업데이트 설치 성공. 최신 빌드 자동 실행은 iPhone 잠금으로 거절되어 사용자 직접 실행 확인 필요.
- 수정 경로: symptom-search 서버/테스트, 계약, Flutter 모델·화면·위젯 테스트, pubspec·출처 logo asset. 공개 출시 DEC-006은 유지.

### 2026-09-26 — 공식 효능 검색 실제 연결 완료

- 사용자 제공 RTF 인증키를 서버 secret으로 설정했고 키를 출력·커밋하지 않았다. 인증키 화면이 있는 `source/*.png`는 Git 제외했다. 제공 가이드의 `serviceKey` 요청 표기를 사용한다.
- 실제 배포 서버 결과: 두통 726·치통 247·근육통 1,276·생리통 116·속쓰림 204·변비 203개. 모든 제품의 공식 효능에 검색어 포함 확인. 변비 1개 원천 주의사항 누락은 화면의 정보 없음 안내로 처리한다.
- 이미지 변형만 다른 동일 품목코드는 표시 정보 일치 시 중복 제거한다. 의료 정보가 상충하면 오류를 유지한다. 전체 조회 상한은 2,000행이고 앱은 약품명순 결과를 20개씩 표시한다. 상세 원인·해결은 `TROUBLESHOOTING.md` 최신 항목 참조.
- 검증: Flutter 105개·서버 6개 테스트, analyze, iOS Simulator·Android debug 빌드 통과. 실제 앱 Repository 치통 247개 읽기 별도 테스트 통과. 최신 앱을 iPhone 18 Pro 시뮬레이터에 설치·실행했다.
- 남은 범위: 실제 기기 UI·접근성 확인과 DEC-006 공개 출시 검토. 릴리스 기본 비활성화는 유지한다. 기존 완료 표의 키 대기는 당시 이력이며 현재는 해결됨.

| 완료일     | 담당  | 변경                                                                                                                                                                                                                | 검증                                                                                                                                                                                                                             | 다음 인계                                                                                                      |
| ---------- | ----- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| 2026-09-26 | Codex | 개발 빌드 홈에 두통·치통 등 6개 공식 효능 검색 바로가기, 목록·상세·사용자 확인 후 약품명 검색 이동 구현. e약은요 프록시 Edge Function과 계약·법적 개발 범위 추가. 서버는 고정 키워드·효능 포함 확인·전체 결과 약품명순·메모리 캐시·동시 요청 병합·불완전 조회 오류 처리. API 키는 서버 secret 전용, 릴리스 기본 비활성화 | Flutter 104개 테스트 및 analyze 통과, Deno 5개 테스트·계약 YAML·diff 검사 통과. iOS Simulator·Android debug 빌드 성공. 원격 symptom-search 배포 후 키 미설정 503 not_configured 확인. 시뮬레이터 홈 진입점 확인 | 실제 약품 데이터 검증은 인증키 대기 중이며 테스트 약품은 합성 fixture. 원천 현재 허가·판매 상태를 보증하지 않음. 공개 전 DEC-006 및 호출량 제한 검토 필요. 마지막 홈 버튼 가로 배치 조정은 별도 홈 테스트·iOS 빌드로 확인 |
| 2026-09-26 | Codex | 증상 검색 요청의 초기 해석 오류, 약사법 제68조·e약은요 명세 확인, 공식 효능 검색 설계 방향과 발표 요약을 `TROUBLESHOOTING.md`에 기록 | 공식 출처 링크·구현/법무 미확정 상태 명시, `git diff --check` 통과 | 기능 구현·법적 승인 완료로 발표하지 않도록 구분 유지 |
| 2026-09-26 | Claude | 저장소 Markdown 문서 정리와 아카이브 분리. `AI_HANDOFF.md`에 목차·상태 구분(진행 중·최근 완료·결정 대기)을 두고 중복 재개 메모 2개를 하나로 합침. 담당별 과거 요청·결과 상세(약 880줄, 17개 절)를 [`archive/AI_HANDOFF_ARCHIVE.md`](../archive/AI_HANDOFF_ARCHIVE.md)로 옮기고 본문에는 요약·링크만 남김. `TROUBLESHOOTING.md`의 `Claude QA 협업 회고`(문제·해결 사례가 아닌 회고)도 같은 아카이브로 이동하고 포인터만 남겨, 이 문서는 증상·원인·해결·검증 사례만 유지. `README.md` 문서 목록을 `AGENTS.md` 1절 owner 문서와 일치(리다이렉트 stub `LEGAL_GUARDRAILS.md` 대신 `LEGAL_COMPLIANCE.md`, `TROUBLESHOOTING.md`·`RELEASE_CHECKLIST.md` 추가). 낡은 푸터 갱신일(09-22→09-26) 정정 | 저장소 전체 `.md` 상대 링크 깨짐 0건, 이동 대상 앵커(DEC-003 조사·QA 회고) 링크 정상, 아카이브 17개 절+회고 2개 하위 절 이관 확인(내용 누락 0). 문서 텍스트만 수정, 코드·설정·법무 미확정 표현 미변경 | 상태 보드·기존 기록·발표용 회고 모두 보존. 진행 중·최근 완료·결정 대기는 이 문서에, 상세 근거는 아카이브에, 문제 해결 사례는 `TROUBLESHOOTING.md`에 분리됨. 커밋은 하지 않음 |
| 2026-09-26 | Codex | 로그인 완료에 lightImpact, 홈 하단 이동에 selectionClick 햅틱 추가. 닉네임 설정(40자·빈 값 제거)과 홈 인사·계정 복귀 갱신 연결. 설정·회원가입·재동의에서 동일한 앱 내 약관/방침 전문 사용. 공개 legal 소스를 생성기로 앱 문서에 반영. 동의 문서별 버전·시각 조회와 확인 후 철회, 재동의 복구를 연결. OCR 개인정보·행정 항목 필터와 붙어 있는 복용 지시 분리, 성공·실패 시 임시사진 삭제 및 삭제 실패 오류 처리 보강 | Flutter 100개 테스트·analyze 무결점, iOS Simulator·Android debug 빌드 통과. 홈에서 실제 서버 닉네임 표시 확인. 원격 `withdraw_required_agreements` SECURITY INVOKER RPC 적용, 익명 실행 차단·타 계정 수정 차단·서버 철회 시각·반복 철회·재동의 복구 8개 검사 후 ROLLBACK 통과. 웹 typecheck·54개 테스트·build 통과 | 실제 햅틱 감각·카메라 사진 OCR은 실기기 미검증. 공식 처방전 빈 서식으로 필터 항목을 대조했으며 실제 이미지 인식 정확도 검증과는 별개. 약관은 기존 공개 초안 문구이며 법무 확정 아님. 웹 닉네임 문구와 legal 함수 소스 변경은 아직 공개 배포하지 않음. 기존 마이그레이션 이력 불일치 때문에 CLI push 대신 이번 RPC만 MCP로 적용하고 로컬 파일을 원격 적용 버전 `20260926014617`에 맞춤 |
| 2026-09-25 | Codex | 환자 앱 홈의 두 검색 버튼에 동일한 표면색·테두리를 적용하고, 화면이 높을 때 내 활동 카드를 하단 내비게이션 위에 배치해 카드 아래 과한 빈 공간을 줄임. `home_screen.dart`와 홈 위젯 테스트 수정 | iPhone 18 Pro 시뮬레이터용 iOS 빌드 재설치·라이트 화면 캡처 확인, 작은 화면 320px·글자 2배 및 큰 화면 하단 배치 테스트 포함 전체 Flutter 89개 테스트 통과, `flutter analyze --no-pub`·`git diff --check` 통과 | iOS 시뮬레이터에 새 화면 적용됨. Android 실기기에서는 홈 세로 배치와 버튼 색을 추후 확인 |
| 2026-09-25 | Codex | 환자 앱 색 조화를 재정리해 녹색 기운이 강한 다크 카드·하단 바와 라이트 보조 버튼을 회청색으로 바꾸고 청록은 작은 강조에 남김. 주요 버튼의 위치·글자 대비 유지. `patientApp` 디자인 토큰·Flutter 팔레트·앱 화면 원칙 갱신 | 라이트·다크 홈의 전후 시뮬레이터 캡처 육안 비교, `dart format`, `flutter analyze --no-pub` 무결점, Flutter 87개 테스트·대비 검사, iOS Simulator 빌드/설치/실행, Android debug APK 빌드, JSON 파싱·`git diff --check` 통과 | 웹 색상 토큰은 변경하지 않음. 실제 iOS·Android 기기 화면의 색 재현은 스토어/기기 검증 시 확인 |
| 2026-09-25 | Codex | 사용자 제공 기존 환자 계정의 존재·인증 상태를 확인하고 실제 웹 로그인과 앱 인증 설정의 로그인 결과가 같은 사용자 ID임을 검사. 앱의 인증 화면→홈 전환을 420ms 페이드·가벼운 이동으로 연결하고 첫 진입 고지는 전환 뒤 표시; 접근성의 애니메이션 끄기 설정을 존중하고 로그아웃은 즉시 전환 | 실계정 웹 로그인·로그아웃 성공, 웹·앱 인증 사용자 ID 일치, 비밀번호·토큰 비출력. 앱 위젯 테스트에서 전환 중간 프레임의 불투명도 확인, 전체 87개 테스트·analyze·iOS Simulator 빌드/설치/실행·`git diff --check` 통과 | 실계정에는 현행 개인정보 처리방침 동의와 복용약 동기화 동의가 아직 없어 건강정보 쓰기 교차 E2E는 사용자 본인의 동의 뒤 확인해야 함. 로그인 자격증명을 대화에 제공했으므로 계정 소유자가 비밀번호를 변경하는 것이 안전함 |
| 2026-09-25 | Codex | 웹 `#/web`에 Supabase 환자 로그인·가입, 표시 이름 수정, 별도 건강정보 동의 후 복용약 공유·삭제를 추가하고 앱 계정 이름 수정 및 선택적 기존 목록 가져오기를 연결. 새 계정별 기기 캐시는 Keychain/Android 보안 저장소로 분리. 복용약·동의 테이블과 본인 전용 RLS, 원자적 목록 교체 RPC를 원격 적용. 개인정보 고지 v2026-09-25와 웹 계정 삭제 범위를 갱신하고 Cloudflare Pages `main` 배포 | 웹 typecheck·54개 테스트·빌드, 앱 analyze·86개 테스트·iOS Simulator 빌드/설치/실행 및 Android debug APK 빌드 통과. 원격 pgTAP 11개와 롤백 트랜잭션에서 익명 권한 차단·타 계정 읽기/쓰기 차단·미동의 RPC 거부 확인. 공개 `index-L1dwQ216.js`/`index-DcxxGyfM.css` 및 legal/privacy v2026-09-25 확인. headless Chrome 데스크톱·모바일에서 계정 표시·가로 넘침 0·런타임 오류 0 확인 | 실제 수신 가능한 이메일의 가입→인증 링크→웹/앱 로그인 교차 E2E는 테스트 계정이 없어 미검증. 이전 버전의 전역 SharedPreferences 목록은 명시적 가져오기 전까지 기기에 남고 계정 삭제 시 제거됨. 약국 멤버십은 환자 계정에 자동 부여되지 않음. 민감정보 처리 고지·국외 처리·동의 문구는 DEC-005에 따라 출시 전 법률 자문과 운영 주체 확정 필요. Supabase 보안 Advisor의 기존 SECURITY DEFINER 함수 경고 8건·유출 비밀번호 검사 비활성은 별도 검토 |
| 2026-09-25 | Codex | 웹 소개·포털의 역할 색상을 환자 앱 `patientApp` 토큰과 Flutter 팔레트·테마에 적용. 라이트 캔버스 `#FAFBF9`, 짙은 청록 주요 버튼 `#102B36`, 녹색 강조 `#087B65`; 다크 캔버스 `#09151B`, 민트 주요 버튼·강조 `#91E4C5`. 입력 포커스·시스템 내비게이션·스플래시의 남은 파란색도 역할 색상으로 변경. `PROJECT_PLAN.md` 화면 원칙 갱신 | `dart format`, `flutter analyze --no-pub` 무결점, Flutter 전체 85개 테스트 및 대비 테스트 통과, JSON 유효성·`git diff --check` 통과. 인증 설정 포함 iOS Simulator debug 빌드·설치 후 iPhone 18 Pro 라이트·다크 로그인 화면 육안 확인 | 앱 바이너리의 실기기 배포는 별도. 환자 앱 전체 UI는 공통 팔레트를 사용하므로 색상 전파됨; 실제 약국 계정으로 로그인 후 홈·문의 흐름의 실기기 시각 확인은 별도 |
| 2026-09-25 | Codex | 환자 앱 인증 화면에서 큰 홍보 문구·모드 탭·중첩 폼 카드를 제거하고 단색 배경의 입력 중심 로그인과 뒤로 가기 가능한 회원가입 화면으로 재구성. 약관·이메일 확인·기존 인증 처리 유지. `AuthScreen`, `YakriAppBar`, 위젯 테스트 수정 | `dart format`, `flutter analyze --no-pub` 무결점, Flutter 전체 85개 테스트 통과(320px·2배 글자 로그인/회원가입 포함). 인증 설정 포함 iOS Simulator debug 빌드·설치 후 iPhone 18 Pro 라이트·다크 로그인 화면 시각 확인 | 실제 이메일 가입·확인 링크와 VoiceOver/TalkBack 실기기 점검은 별도. 앱스토어 배포 전 약관 전문 확정 필요 |
| 2026-09-25 | Codex | 환자 앱 시작 흐름을 인증 필수로 변경. 첫 실행 온보딩 후 또는 저장된 세션이 없는 재실행 때 로그인·회원가입 화면 표시, 인증 성공 후 홈 진입, 로그아웃·세션 종료 때 열린 화면을 닫고 인증 화면 복귀. 둘러보기 진입 제거, 기획·실행 문서의 비회원 흐름 갱신 | Flutter 전체 85개 테스트 통과(비로그인 홈 차단, 로그인·가입·이메일 확인, 중첩 화면에서 로그아웃 포함), `flutter analyze --no-pub` 무결점, `git diff --check` 통과. 인증 설정을 포함한 iOS 시뮬레이터 빌드·설치 후 비로그인 시작 화면 시각 확인 | 수신 가능한 이메일로 실제 가입→확인 링크→앱 복귀와 로그인·로그아웃을 실기기에서 점검. 인증 설정을 포함해 빌드해야 함 |
| 2026-09-25 | Codex | 웹 앱의 공개 Supabase URL·publishable key를 환자 앱의 Git 제외 로컬 `.env.auth.json`으로 옮기는 `tool/sync_web_auth_config.dart` 추가. README에 `--dart-define-from-file` 실행/빌드 방법 기록, 실서버 로그인 연결 통합 테스트 추가. 기존 `SupabaseAuthRepository`와 이메일 확인 딥링크를 활성 설정으로 빌드해 시뮬레이터에 설치 | Auth `/health` 200, 존재하지 않는 계정 로그인 400 `invalid_credentials`, 잘못된 이메일 가입 400 `validation_failed`. 원격 `supabase config diff`에서 로컬 선언 설정 미적용 0건·이메일 확인 활성 확인. iOS Simulator의 실제 `AuthScreen`→Supabase 로그인 오류 통합 테스트 통과, Flutter 전체 84개 테스트·analyze, 설정 포함 iOS/Android debug 빌드 통과 | 실제 수신 가능한 이메일로 가입→메일 링크→앱 복귀→로그인은 아직 미검증. 배포 빌드에도 `.env.auth.json` 또는 같은 `dart-define` 값이 필요함. 공개 키만 사용하며 secret/service-role key는 앱에 넣지 않음 |
| 2026-09-25 | Codex | 환자 앱 설정을 계정 진입 카드와 앱 사용·정보/정책·데이터 관리 그룹으로 재구성. 계정 아이콘의 작은 로그아웃 시트를 독립 `AccountScreen`으로 교체하고 로그인/로그아웃 후 상태 갱신을 연결. 공통 `SettingsGroup`/`SettingsActionRow` 신설, 앱바 제목 서체 통일; 기존 동의·법적 문서·삭제 기능 유지 | `dart format`, `flutter analyze --no-pub`, 전체 Flutter 84개 테스트, iOS Simulator debug 빌드 통과. 320px/글자 2배 검사 및 설정→계정→로그아웃 테스트 통과. 라이트·다크 렌더링 화면 확인, 최종 빌드를 iPhone 18 Pro 시뮬레이터에 설치·실행 | iOS 네이티브 설정 위젯을 직접 사용하지 않은 Flutter 공통 UI. 실기기 VoiceOver/TalkBack 확인과 앱스토어 배포는 별도 |
| 2026-09-25 | Codex | 홈의 큰 촬영 카드→검색 카드→내 정보 목록 배치를 폐기하고 약품명 검색 우선, 처방전 보조 동선, 저장 약/문의 기록 2열 활동 카드, 하단 빠른 이동으로 재구성. 상단의 중복 설정 아이콘 제거. `home_screen.dart`와 홈/앱 위젯 테스트 수정 | `dart format`, `flutter analyze --no-pub`, Flutter 전체 82개 테스트, iOS Simulator debug 빌드, iPhone 18 Pro 설치·실행 및 라이트/다크 화면 확인, `git diff --check` 통과 | 홈 화면 구조만 이번에 변경. 다른 상세 화면의 레이아웃은 아직 이전 흐름을 유지하며, 앱스토어/실기기 배포는 별도 |
| 2026-09-25 | Codex | 웹 시각 규칙과 분리한 `patientApp` 디자인 토큰 신설. 환자 앱 전체에 파란 주 행동·중립 캔버스·둥근 불투명 정보 카드·입력·버튼·시트·설정 목록 스타일 적용. 홈은 행동 우선 대시보드와 유리 재질 빠른 이동 그룹으로 재구성, 검색은 간결한 제목과 떠 있는 유리 하단 버튼으로 수정. 온보딩·인증·스플래시·문의 설정/대기/처방전 강조색을 새 시스템에 맞춤 | `dart format`, `flutter analyze --no-pub` 무결점, Flutter 전체 81개 테스트, iOS Simulator debug 빌드, Android debug APK 빌드 통과. iPhone 18 Pro 시뮬레이터에 최종 빌드 설치·실행, 홈 라이트/다크 스크린샷 확인. 320px·2배 글자 홈/온보딩, 검색 하단 CTA 테스트 통과. `git diff --check` 범위 내 통과 | 시뮬레이터에는 최종 빌드 설치됨. Android 실기기와 홈 외 화면의 상세 시각 검증, 앱스토어 배포는 별도. 유리 재질은 Flutter 공통 효과이며 iOS 네이티브 Liquid Glass API 직접 사용은 아님 |
| 2026-09-25 | Codex | 사용자 스크린샷에서 본 환자 앱 상단 바의 녹색 반투명 배경을 제거하고 웹 소개 헤더처럼 현재 캔버스 배경과 1px 구분선으로 변경 | `dart format`, `flutter analyze` 무결점, 전체 80개 테스트 및 iOS Simulator debug 빌드 통과. iPhone 18 Pro 시뮬레이터에 재설치해 라이트·다크 홈의 상단 바와 본문 배경 일치 확인 | 변경된 앱이 시뮬레이터에 설치됨. 앱스토어/실기기 배포는 별도 |
| 2026-09-25 | Codex | 환자 Flutter 앱 팔레트를 웹 소개와 통일하고, 상단 바·검색 하단 동작에 재사용 가능한 반투명 유리 표면 적용. 홈의 처방전 촬영을 주 행동으로 크게, 약품명 검색을 보조 행동으로 배치. 홈·검색 제목 계층과 디자인 토큰·화면 원칙 갱신 | `dart format`, `flutter analyze` 무결점, Flutter 전체 80개 테스트 통과, iOS Simulator debug 빌드 성공. iPhone 18 Pro 시뮬레이터에서 라이트·다크 홈 시각 확인, 다크 주요 카드의 아이콘 대비 수정 | Flutter의 자체 유리 렌더링으로 iOS·Android 공통 표현. iOS 네이티브 Liquid Glass API를 직접 호출하는 방식은 아님. 홈 이외 흐름의 실기기 시각 검증은 별도 필요 |
| 2026-09-25 | Codex | 소개 화면의 평평한 헤더, 큰 제목, 얇은 구분선, 민트 강조 및 표면 색을 `웹으로 찾기`·`약국포털`의 첫 화면과 검색·업무 패널에 적용. 공통 팔레트 역할 토큰과 서비스 워커 v10 갱신 후 Cloudflare Pages Production(`main`) 배포 | 웹 타입 검사·53개 테스트·빌드 통과. 공개 HTML 자산 `index-DpL40rx8.js`·`index-CANOHlkh.css`, 공개 SW v10 확인. 공개 headless Chrome 1440px/390px × 라이트/다크 × 3개 탭 12개 경우의 배경·헤더 일치, 가로 넘침 0 및 시각 캡처 확인. 전체 `git diff --check`는 범위 밖 `README.md:3`의 기존 Markdown 줄끝 공백에서 실패 | 공개 주소 `https://yakri-demo.pages.dev/`; 기존 탭이면 강력 새로고침(⌘⇧R). 인증된 약국 대시보드는 실제 계정이 없어 브라우저 시각 검증 미실시 |
| 2026-09-24 | Codex | `bleibtgleich` 저장본의 글자별 제목 등장, 스크롤 연동 히어로, 구역 제목과 개별 항목의 순차 등장을 YakRi 소개 페이지에 구현. 모션 감소 설정을 적용하고 개별 항목이 계속 숨겨지는 관찰 조건 문제를 수정. 서비스 워커 v9로 갱신하고 Wrangler로 Cloudflare Pages Production(`main`) 배포 | Wrangler `7/7` 업로드·배포 완료. 공개 `/sw.js` v9, HTML 자산 해시 및 공개 JS·CSS SHA-256이 로컬 배포 산출물과 일치. 공개 headless Chrome 데스크톱·모바일 라이트/다크 및 320px 모션 감소 화면에서 일반 모드 등장 항목 17/17 표시, 가로 넘침 0, 콘솔 오류 0. 웹 타입 검사·51개 테스트·빌드·`git diff --check` 통과 | 공개 주소 `https://yakri-demo.pages.dev/`. 기존 탭에 이전 화면이 남으면 강력 새로고침(⌘⇧R). Safari·실기기 확인은 별도 필요 |
| 2026-09-24 | Codex | 소개·환자용 웹·약국포털의 페이지 배경을 공통 `--canvas`로 통일(라이트 `#fafbf9`, 다크 `#09151b`). 다크 카드 표면을 `#192737`로 조정하고 서비스 워커 캐시를 v8로 갱신해 Cloudflare Pages 프로덕션 배포 | 로컬 Chrome 다크 모드 3개 탭 시각 확인, 웹 타입 검사·50개 테스트·빌드·`git diff --check` 통과. Cloudflare 7/7 업로드·Success, 공개 `/sw.js` v8·HTML 자산 해시 일치, 공개 CSS 색상값 4개 확인 | 공개 주소 `https://yakri-demo.pages.dev/`. 기존 탭에서 이전 색이면 강력 새로고침(⌘⇧R). 로컬 배포 ZIP: `/private/tmp/yakri-2026-09-24-unified-background.zip` |
| 2026-09-24 | Codex | iOS·Android 실제 서명 설정 파일을 `.gitignore`에 추가하고 출시 체크리스트의 연결 기기·서명 현황을 갱신 | `flutter devices`: iPhone 18 Pro 시뮬레이터만 모바일 기기로 연결. `security find-identity`: 유효한 identity 0개. 프로비저닝 프로파일 디렉터리·Development Team 없음. Git 무시 규칙 확인 | Apple 계정·Team ID·서명 인증서 및 연결된 iPhone, Android 업로드 키와 실기기가 준비되면 출시 체크리스트의 남은 검증 수행 |
| 2026-09-24 | Codex | `bleibtgleich.dev`를 참고해 소개 페이지 전체를 큰 비대칭 제목·가느다란 구분선·넓은 여백·명확한 문제/과정/원칙/CTA 구역으로 리팩터링. 기존 디자인과 배포 ZIP을 `design/rollback/2026-09-24-web-editorial-v1/`에 보관하고 Cloudflare Pages `yakri-demo` 프로덕션 배포. [`TECHNICAL_FEATURES.md`](../TECHNICAL_FEATURES.md)에 Cloudflare 선택 이유·실제 작업·역할 경계를 기록 | 데스크톱/모바일 라이트·다크에서 가로 넘침 0, 스크롤 구역 4개 표시 확인. 웹 타입 검사·50개 테스트·빌드·`git diff --check` 통과. Cloudflare 7/7 업로드·Success 확인, 공개 `/sw.js` v7과 JS·CSS 빌드 파일명 일치 및 Chrome 새 화면 확인 | 공개 주소 `https://yakri-demo.pages.dev/`. 기존 탭에 이전 화면이 남으면 강력 새로고침(⌘⇧R). 모바일 실기기 시각 확인은 별도 수행 필요 |
| 2026-09-23 | Codex | `bleibtgleich.dev`의 큰 타이포그래피·여백·구분선을 참고해 YakRi 소개 히어로를 편집형 레이아웃으로 변경. 약품 확인→주변 약국 문의→약국 직접 응답 흐름을 표시하고 기존 3D 히어로는 `design/rollback/2026-09-23-web-hero3d-v1/`에 보존. 서비스 워커 캐시 v6로 갱신 후 Cloudflare Pages 프로덕션 배포 | 로컬 다크·라이트 화면 확인, 웹 테스트 50개·타입 검사·빌드·`git diff --check` 통과. Cloudflare 7/7 업로드, 신규 배포 성공 표시 확인. 공개 `/sw.js`가 v6을 제공하고 공개 HTML의 JS·CSS 파일명이 로컬 빌드와 일치함을 확인 | 공개 주소는 `https://yakri-demo.pages.dev/`. 기존 탭에서 이전 화면이 보이면 강력 새로고침(⌘⇧R). 모바일 실기기 시각 확인은 별도 수행 필요 |
| 2026-09-23 | Codex | 시연 약국 25,820곳은 웹 목록에 유지하되 실제 문의 수·전송 대상은 시연 표식이 없고 활성 약국 멤버가 있는 곳으로 제한하는 원격 마이그레이션 적용. Claude의 다크모드 CSS 가독성을 보정하고 승인된 3D 히어로를 포함해 Cloudflare Pages 프로덕션 배포. 3D 장면이 첫 렌더 뒤 관찰되지 않던 문제를 수정하고 회귀 테스트 추가 | 원격 SQL로 실제 문의 가능 약국 0곳·시연 목록 30곳·시연 전체 25,820곳 확인. 웹 테스트 50개·타입 검사·빌드 통과. Cloudflare 8/8 업로드·Success 확인, 공개 Chrome에서 3D 장면 표시 확인. 로컬 pgTAP은 로컬 DB 미실행으로 수행하지 못함 | 활성 약국 멤버가 아직 0명이므로 실제 약국 계정 E2E는 참여 약국 온보딩 뒤 검증. 기존 배포는 Cloudflare 배포 내역에 남아 복원 가능 |
| 2026-09-23 | Codex | 약국 포털에 문의 생성 후 3분 응답 목표와 실제 문의 만료까지 남은 시간을 별도로 표시. 3분 목표가 지나도 문의가 열려 있으면 응답을 허용. AGY UX 검토의 하단 고정 버튼·OCR 다중 약품 삭제·일괄 문의 상태 표기를 현재 코드에 맞춰 정정. Claude 작업 중인 CSS는 수정하지 않음 | 웹 타입 검사·전체 46개 테스트·Vite 빌드·`git diff --check` 통과. 3분 목표 전/후와 문의 만료 시간 분리 회귀 테스트 추가 | 웹 CSS 다크모드 가독성 수정이 진행 중이므로 배포와 시각 QA는 CSS 안정화 후 함께 확인. 타이머는 현재 브라우저 시각 기준이라 기기 시계 오차 점검 필요. 실제 약국 멤버십 E2E와 시연용 참여 약국 분리는 출시 전 차단 항목으로 유지 |
| 2026-09-23 | Codex | 소개 페이지의 구역이 스크롤로 보일 때 차례로 등장하도록 `IntersectionObserver`와 CSS 전환을 연결하고, 약국포털 로딩 후 로그인·연결 요청 폼의 제목·설명·입력칸이 순서대로 나타나도록 조정. 모션 감소 설정을 존중하고 서비스 워커 캐시를 v3로 갱신. 이전 프로덕션 ZIP을 `design/rollback/2026-09-22-web-before-scroll-motion/`에 보관한 뒤 Cloudflare Pages 배포 | 웹 타입 검사·23개 테스트·Vite 빌드·`git diff --check` 통과. Cloudflare 7/7 업로드·Success 확인. 공개 Chrome에서 소개 페이지 스크롤 및 약국 연결 요청 폼 표시 확인. 공개 `/sw.js`가 v3를 제공함을 확인 | 애니메이션은 스크롤 및 폼 상태가 새로 나타날 때 재생. 기존 탭에 이전 JS가 남아 있으면 강력 새로고침(⌘⇧R) 후 확인 |
| 2026-09-22 | Codex | 환자 웹 첫 화면에 남색 소개 영역·큰 흰색 제목·절제된 원형 그래픽을 적용하고 서비스 워커 캐시를 v2로 갱신. 준비된 ZIP을 Cloudflare Pages `yakri-demo` 프로덕션에 배포 | Cloudflare `7/7 files uploaded` 및 `Success!` 확인. `https://yakri-demo.pages.dev/#/web`에서 강력 새로고침 후 새 소개 영역이 보이는 것을 Chrome 화면으로 확인 | 기존 브라우저 탭에서 이전 디자인이 보이면 서비스 워커 갱신을 위해 강력 새로고침(⌘⇧R)을 한 번 더 수행. 변경 전 파일은 `design/rollback/2026-09-22-web-before-motion/`에 보존 |
| 2026-09-22 | Codex | 환자 웹의 선택 약품/주변 약국 결과 제목 사이에 구분선·여백을 추가하고, Obscura의 절제된 편집형 대비·움직임을 YakRi 색상에 맞게 웹 공통 CSS에 반영. 변경 직전 웹 파일은 `design/rollback/2026-09-22-web-before-motion/`에 복원본으로 보존. `docs/TECHNICAL_FEATURES.md`에 주요 구조·심평원 원천·실제 DB 확보량·시연 데이터 경계를 기록. Cloudflare Pages 운영 웹 갱신, 누락된 `list_pharmacy_regions` 원격 마이그레이션 적용 | 웹 typecheck·23개 테스트·Vite build·`git diff --check` 통과. Cloudflare Success와 공개 Chrome 새 스타일·약품 상세·지역 기준 약국 30곳 확인. `anon` 역할 지역 239개·약국 합계 25,820건 조회 확인. DB 약품 22,045/22,045, 약국 정규화본 25,820/25,820, 전화번호 24,843/25,820 | 약국 원 API `totalCount`와 정규화 제외 건수는 기록이 없어 전국 포괄률 산정 불가. 시연용 약국 참여 표시는 실제 가입을 뜻하지 않음 |
| 2026-09-22 | Codex | 공개 웹 환자 화면에서 긴 약품명이 `다시 검색` 버튼 옆에 연속 표시되던 문제 수정. 공식 `display_name`의 규격과 뒤따르는 괄호 설명을 분리하고 `약 이름`·`세부 정보`를 들여쓴 별도 줄로 배치, 좁은 화면에서 버튼을 다음 줄로 이동. Cloudflare Pages 운영 배포 갱신 | 웹 타입 검사·18개 테스트·빌드·`git diff --check` 통과, 공개 URL에서 서방정·현탁액 두 긴 이름을 선택해 시각 확인 | 사용자 실제 브라우저에서 새로고침 후 제목 가독성 확인. 규격 구분자가 없는 품목은 기존 이름과 별도 필드로 표시 |
| 2026-09-22 | Codex | 웹 주변 약국 목록과 소개 화면을 시연용으로 명시하고 개인 개발자 운영 결정을 문서에 기록. Cloudflare Pages Direct Upload `yakri-demo` 프로젝트를 `https://yakri-demo.pages.dev/`에 배포 | 웹 타입 검사, 17개 테스트, Vite 빌드, `git diff --check` 통과. 공개 HTTPS `200`, 소개·환자 웹, 실제 약품 검색 2건, 약국 로그인·계정 삭제 화면 Chrome 확인 | Google Play 계정 삭제 URL 후보는 `https://yakri-demo.pages.dev/#/delete-account`. 법적 실명·지원 이메일·개인정보 담당 정보 및 실제 약국 참여 데이터 경계가 정리되기 전에는 운영 출시로 취급하지 않음 |
| 2026-09-22 | Codex | `Medicine.pen`의 확정 네이비→틸 3색을 디자인 토큰·Flutter 공통 AppBar·웹 내비게이션/약국 문의함 헤더에 반영. 문의 대상 30곳 제한과 주변 약국 목록 RPC를 원격 적용하고 공개 RPC를 `SECURITY INVOKER`로 보정. iOS OCR·기기 상태에 맞춰 출시 문서 현행화 | Flutter 분석 무결점·65개 테스트·iOS 27 Simulator 빌드/실행·핵심 문의 통합 테스트 통과. 웹 타입 검사·17개 테스트·빌드 통과, Chrome 데스크톱/400px/320px 확인. 원격 마이그레이션 목록·익명 조회 30건·보안 검사 확인 | 데모 표식 약국 25,820곳은 사용자 요청에 따라 유지. 실제 가입 약국이 아니므로 운영 공개 전 분리 필수. 실기기·운영 도메인·법적 정보·서명/QA 계정은 [`RELEASE_CHECKLIST.md`](../RELEASE_CHECKLIST.md) 참조 |
| 2026-09-24 | Claude | 앱과 웹의 디자인 기준 통일. ① 앱에 Pretendard를 번들(정적 4종 400/600/700/800, OTF 6MB, SIL OFL 1.1)하고 테마에 `fontFamily` 지정 — 앱은 그동안 서체 지정이 없어 iOS 기본 Apple SD Gothic Neo로 렌더돼 웹(Pretendard)과 한글 자형이 달랐다. ② `tokens.json` radius에 `xl: 24` 추가(앱·웹이 독립적으로 큰 카드에 24를 쓰고 있어 스케일에 빠진 단계였다). ③ 앱에 `YakriRadius` 토큰을 만들고 하드코딩 둥글기 40곳(8·12·14·16·18·20·22·24·28·99·999)을 sm/md/lg/xl/pill로 수렴, 웹 CSS도 같은 값의 `--r-*` 토큰으로 55곳 수렴 | 앱: `flutter analyze` 무결점, 80개 통과, 시뮬레이터 설치 후 Pretendard 적용·아이콘·둥글기 육안 확인. 웹: `tsc --noEmit` 무결점, 53개 통과(`theme.test.ts`에 둥글기 토큰 일치·스케일 이탈 검사 2개 신규), 빌드 성공 | 색상·모션은 이전 작업으로 이미 통일돼 있었고 이번에 서체·둥글기가 붙었다. 남은 불일치는 **아이콘**(앱 Lucide / 웹 유니코드 글리프 `⌕ ▣ ◎`)과 **버튼 높이**(앱 52·54·58 / 웹 46·48·52). 웹의 `border-radius: 44px`(기기 목업 외곽)와 `2px`(2px 선 끝단)는 컴포넌트 스케일이 아니라 의도적으로 제외했고 테스트에도 예외로 명시했다 |

| 2026-09-23 | Claude | 환자 앱 아이콘을 Material에서 Lucide로 전면 교체(`lucide_icons_flutter` 3.1.20). 16개 파일 121곳, Material 고유 71종을 Lucide 65종으로 매핑(중복 의미 통합). 매핑 전에 71종이 패키지에 실재하는 이름인지 전수 검증해 누락 0건. 같은 설정 화면으로 가면서 아이콘이 달랐던 홈 상단/하단 진입점을 `settings`로 통일 | `flutter analyze` 무결점, 전체 80개 통과, iOS 시뮬레이터 빌드·설치·실행 후 홈 화면 육안 확인(스캔·카메라·검색·알약·기록·설정 아이콘 정상 렌더) | Material Icons 잔여 0건. `grep Icons\.` 로 확인할 때 `LucideIcons.pill` 안의 `Icons.pill` 이 오탐으로 잡히니 `grep -v LucideIcons` 를 붙여야 한다. Lucide는 선이 얇은 스트로크 계열이라 기존 Material rounded/filled보다 가볍게 보인다. 웹 포털은 유니코드 글리프(⌕ ▣ ◎)를 쓰므로 이번 범위 밖 |

| 2026-09-23 | Claude | 소개 탭 히어로에 스크롤 연동 3D 씬 추가(`three` + `@react-three/fiber`). 길·동네 블록·약국 핀·알약을 전부 프로시저럴 프리미티브로 생성해 모델 파일이 없다. 스크롤 진행도에 따라 카메라가 길을 따라가며 처방전 확인 → 문의 → 약국 응답 → 방문 선택 흐름을 보여준다. **약사의 조제 과정은 의도적으로 묘사하지 않았다**(LEGAL_COMPLIANCE 2절: 조제·대체조제 확정은 서비스 범위 밖). 모션 감소·WebGL 미지원 시 기존 폰 목업으로 폴백, 900px 이하는 저품질 모드, 화면 밖이면 렌더 루프 정지 | `tsc --noEmit` 무결점, 테스트 50개 통과(`Hero3D.test.tsx` 3개 신규: 모션 감소 폴백·WebGL 미지원 폴백·대체 텍스트). 번들 분리 확인: 메인 gzip 133.1 → 133.8KB(+0.7), 3D는 별도 청크 gzip 241.7KB로 소개 탭에서만 로드 | 스크롤을 가로채지 않는다(유저빌리티 감점 회피). canvas는 `aria-hidden`이고 설명은 `.srOnly`로 DOM에 둔다. **실기기 육안 확인과 모바일 프레임레이트 측정은 아직 하지 않았다.** `@types/three`는 drei 제거 시 함께 빠져 devDependency로 직접 추가했다 |

| 2026-09-23 | Claude | 웹 포털 다크모드(시스템 설정 추종). `global.css` `:root`를 브랜드 색조(고정) + 역할 토큰으로 나누고 `@media (prefers-color-scheme: dark)`에 같은 키를 대비 재조정한 값으로 정의. `color-scheme: light dark` 선언. 하드코딩 139곳(고유 56색)·`rgba` 흰 배경을 역할 토큰으로 이관해 본문 잔여 0건(마스크용 `#000` 4개 제외). `--navy`가 면 11곳·글자 5곳에 겹쳐 쓰이던 것을 `--band`/`--text-primary`로 분리. 로더 양끝 잘림은 페이드 마스크로 해결 | `tsc --noEmit` 무결점, 테스트 40개 통과(`theme.test.ts` 17개 신규: 키 대칭·브랜드 불변·다크 WCAG AA 대비·하드코딩 잔여 0), 빌드 성공. 다크 대비 실측: 본문 15.9/14.4, muted 7.0, success 9.8, warning 8.2, danger 6.7 | 테스트가 잡은 실제 결함 1건: 처음 고른 다크 `--success-solid`(#17936a)가 흰 글자 대비 3.88로 미달 → #127a56로 수정. **라이트 기존 값 2개가 AA 미달로 남아 있다**(`--text-faint` 3.25, `--accent` 글자 사용 시 4.12). 다크모드와 무관한 선행 문제라 이번엔 건드리지 않았다. `vite.config.ts`에 `test: { css: true }` 추가(vitest가 CSS import를 빈 문자열로 스텁해서 `?raw`가 동작하지 않음) |

| 2026-09-23 | Claude | 환자 앱 다크모드(시스템 설정 추종). `tokens.json`을 `color.brand`(색조 고정)/`color.light`/`color.dark`(같은 역할 키 14개) 3계층으로 분리. `YakriColors`는 브랜드 색조만 남기고 역할 색상은 신규 `YakriPalette`(ThemeExtension)로 이전, `context.palette.X`로 접근. `YakriTheme.light`/`.dark`를 한 빌더에서 생성하고 `themeMode: ThemeMode.system`·밝기별 `SystemUiOverlayStyle` 연결. 화면 19개 174곳을 일괄 이관하고 `const` 충돌 81건 정리 | `dart format` 변경 없음, `flutter analyze` 무결점, 전체 77개 통과(다크 10개 신규: 라이트 값 불변·팔레트 등록·WCAG AA 대비(본문/조제상태/버튼)·실화면 다크 렌더). iOS debug 빌드 성공 | **`backgroundColor: YakriColors.inkNavy` 3곳이 일괄 치환에서 `textPrimary`로 잘못 매핑됐다가 수정됨**(다크에서 흰 배경+흰 글자). 배경용은 `fillStrong`/`onFillStrong`을 쓴다. 분석기가 잡지 못하는 종류라 `dark_screen_smoke_test.dart`에 회귀 테스트를 뒀다. 스플래시·네이비 히어로처럼 항상 어두운 브랜드 영역의 `Colors.white`는 의도적으로 유지. 웹 포털은 범위 밖(하드코딩 42색 잔존) |

| 2026-09-22 | Claude | Gemini(agy) 제안 후속 4건. ① 핸드오프 제안 목록에 ✅/⚠️/⬜ 반영 상태를 달아 완료된 제안의 재제기를 차단. ② 위치 거부 시 막다른 길을 없애는 지역 대체 경로 추가(`list_pharmacy_regions` RPC, 시/군/구 선택, 반경 5km, 거리 기준이 지역 중심임을 명시). ③ 약품명 자동완성(220ms 디바운스, 2자 이상, 한글 조합 중 조회 안 함). ④ 문의 버튼을 하단 고정 바로 이동, 처방전 약품 행을 48x48dp 독립 타깃으로 분리 | 웹: `tsc --noEmit` 무결점, 테스트 23개 통과(지역·자동완성 5개 신규), 빌드 성공. Flutter: `dart format`·`flutter analyze` 무결점, 전체 67개 통과(`search_action_affordance_test.dart` 2개 신규). 주소 파싱 규칙은 원격 실데이터 1000건으로 검증(지역 156개, 숫자 라벨 0건, 세종 정상) | **`20260922200000_list_pharmacy_regions.sql` 미적용 상태다.** `cd backend && npx supabase db push` 필요. 적용 전에는 '지역 목록 불러오기'가 실패한다. 다중 약품 일괄 문의는 Gemini 분류상 Sprint 4 범위라 손대지 않았다 |

| 2026-09-22 | Claude | 웹 주변 약국 찾기 수정. 약품 선택 후 위치를 허용해도 조회가 걸리지 않아 패널이 비던 버그를 `useEffect`로 해결(선택·위치 확보 순서 무관). 위치 오류를 권한 거부/확보 실패로 분리하고 재시도 버튼 추가. 개수만 주던 화면을 `list_nearby_participating_pharmacies` RPC 기반 거리순 목록(이름·주소·거리·전화)으로 교체. 로딩 로더는 캡슐이 제자리 회전하며 좌우 왕복하던 것을 원형 정제가 회전각=이동거리÷원주로 한 방향 구르는 모션으로 교체 | `tsc --noEmit` 무결점, 포털 테스트 17개 통과(`PatientWebPage.test.tsx` 6개 신규: 서버 정렬 보존·m/km 표기·전화 링크·빈 상태·권한 거부·확보 실패), `npm run build` 성공 | **원격 DB에 `20260922100000_list_nearby_participating_pharmacies.sql`을 적용하기 전에는 목록이 뜨지 않는다.** 적용 후 실제 좌표로 거리순·50건 상한·반경 경계(500/5000m)를 확인. 정렬은 서버 책임이므로 클라이언트에서 재정렬 금지 |

| 2026-09-18 | Codex | Splash의 흰 상태바 아이콘 스타일이 AppBar 없는 온보딩에 남아 밝은 배경과 충돌하던 문제 수정. 앱 전체 기본 `SystemUiOverlayStyle`을 투명 배경·어두운 아이콘으로 고정하고 Splash 내부의 밝은 스타일만 지역적으로 유지 | `flutter analyze` 무결점, Flutter 전체 테스트 35개 통과(상태바 밝기 회귀 테스트 추가), iOS Simulator debug build 성공. iPhone 18 Pro에 재설치·재실행(PID 68330) 후 시간·Wi-Fi·배터리가 검은색으로 표시되는 온보딩 화면 캡처 확인 | 다른 AppBar 없는 밝은 화면도 공통 기본값을 상속. 어두운 전용 화면은 Splash처럼 자체 `AnnotatedRegion`으로 명시 |

| 2026-09-18 | Codex | 웹 탭 전환의 핵심 모션을 Flutter 공통 라우트에 동일 적용: 420ms 진입은 18px 아래·0.992 배율·페이드와 `Cubic(.16,1,.3,1)`, 170ms 복귀는 8px 위·0.994 배율·페이드와 `Cubic(.4,0,1,1)`. 대각선 이동은 없으며 모션 감소 시 효과 제거. 실시간 blur는 모바일 프레임 안정성을 위해 제외 | `flutter analyze` 무결점, Flutter 전체 테스트 34개 통과(진입 위치·배율·투명도, 복귀 축, 모션 감소 포함), iOS Simulator debug build 성공. iOS 27.0 `iPhone 18 Pro`(90702C37-ABCF-4D77-B4DF-65E1AE024B0A)에 설치·실행(PID 67546) 후 첫 실행 온보딩 화면 캡처 확인, `git diff --check` 통과 | 다울이 실제 탭 체감을 확인. Claude·Gemini는 아래 최신 요청 기준으로 겹침·긴 텍스트·키보드 상태를 읽기 전용 검토 |

| 2026-09-18 | Claude·Codex | Claude의 QA 회고 내용을 보존한 채 날짜·AI에 종속된 문서명을 공용 `docs/TROUBLESHOOTING.md`로 전환. 현재 작업 인계와 장기 문제 기록의 책임을 분리하고 AGENTS 최상위 문서 목록과 AI_HANDOFF 사용법에 링크 추가 | 기존 흥미 4건·마찰 4건·일상 비유 8건 보존 확인, 이전 파일명 참조 0건, Markdown 링크·`git diff --check` 확인 | 이후 장애·오판·협업 마찰은 이 문서에 날짜별로 누적하고 `AI_HANDOFF.md`에는 요약과 링크만 기록 |

| 2026-09-18 | Codex | 공통 화면 전환에서 원인이던 X·Y 동시 이동을 제거하고 첫 수평 단일축 전환을 적용한 뒤, 직접 약품 검색을 `UI → ViewModel → Repository → Supabase search_medicines RPC`로 연결. 300ms 디바운스·이전 응답 폐기·로딩/결과/빈 상태/오류/재시도·수동 입력 계속 진행 구현. 공통 전환 값은 이후 상단의 웹 탭 동일 모션으로 최종 대체됨 | `flutter analyze` 무결점, 당시 Flutter 전체 테스트 33개 통과(라우트 축·모션 감소·디바운스·오래된 응답·카탈로그 선택 포함), iOS Simulator debug build 성공, `git diff --check` 통과 | Claude는 검색 상태·수명주기·법적 문구 독립 QA, Gemini는 작은 화면·키보드·큰 글자·검색 결과 시각 계층 읽기 전용 리뷰. 실제 약품 배치 전에는 빈 결과가 정상이며 가짜 운영 데이터는 넣지 않음 |

| 2026-09-18 | Codex | Splash 토큰을 3.3초로 조정하고 홈/온보딩을 Splash 종료 후에만 마운트하는 회귀 검사를 갱신. 인증 화면을 브랜드 헤더·동심 곡률 세그먼트·표면 카드·채운 입력 필드·CTA로 재설계하고 로그인/회원가입을 160ms 퇴장 후 진입하는 순차 모션으로 변경. Gemini가 발견한 320px·글자 2배 헤더 오버플로를 `Expanded`로 방어 | `dart format`, `flutter analyze` 무결점, Flutter 전체 테스트 25개 통과(3.3초 단일 화면 유지·순차 모드 전환·320px/2배 글자 포함), iOS Simulator debug build 성공 및 실행 확인 | Gemini Low 제안인 지연 Future의 AnimationController 통합은 현재 크래시·겹침이 없으므로 보류. Android 실기·VoiceOver/TalkBack 체감 확인 필요 |

| 2026-09-18 | Codex | Claude QA 반영: `--ingredient-code-trust`를 필수화해 공식 원천 직접 코드만 `official`로 표시하고 재현 가능한 `--synced-at` 입력을 의무화. `%`·`_`·역슬래시·빈/NULL/1글자·limit·중단품목·쓰기권한 DB 경계 테스트를 27개로 확장. 정규화 CSV 검증, 출처 간 코드 충돌·과거 스냅샷 차단, 동일 행 무변경 upsert, 전체 스냅샷 한정 soft-delete를 한 트랜잭션에서 수행하는 `import_medicines.py` 추가 | Python 정규화/적재 테스트 25개·`py_compile`·`git diff --check` 통과. 원격 Yakri DB에서 pgTAP 27/27 트랜잭션 ROLLBACK 통과 | 실제 HIRA 원본 파일의 헤더·공란·건수를 먼저 드라이런하고 DEC-003을 확정한 뒤 적재. 현재 맥에는 `psql`이 없어 실제 적재 전 PostgreSQL 클라이언트 또는 CI 적재 환경 준비 필요. 식약처와 심평원 코드는 다른 네임스페이스이므로 MVP는 HIRA 단일 원천을 유지 |

| 2026-09-18 | Gemini 3.8 Flash-high (Antigravity) | DEC-003 공식 공공데이터 조사 사실 정정(7개 항목: 이용허락범위 '제한 없음' 원문 반영, 개발/운영 계정 승인 단계 구분, XML 포맷 및 ykiho 암호화 키 명시, 급여일반약 포함 및 전문약 한정 오류 정정, 저가약 대체조제 목록과 전체 급여목록 분리, ATC 매핑 한계 명시, 법률 표현 완화) 및 Codex 재설계 인증 화면(시각 계층·모서리 규칙·전환 모션·접근성·모션 감소·중복 탭 방지) 독립 UI/UX 리뷰 완료. 상세는 아래 "Gemini 결과 (2026-09-18): DEC-003 정정 및 인증 UI 리뷰" | 소스 코드 정적 분석, 디자인 토큰/위젯 계층 대조, `flutter test` 24/24 통과 확인 (읽기 전용, 코드 미수정) | Codex가 Auth UI Medium 이슈(`_AuthHero` Row 내부 Column `Expanded` 래핑을 통한 2.0배 큰 글자 오버플로 방어) 검토 반영, 정원·형우가 DEC-003 의사결정에 정정 내역 활용 |

| 2026-09-18 | Gemini 3.8 Flash-high (Antigravity) | DEC-003 공식 공공데이터 원천(심평원 약제급여목록표, 식약처 품목허가, 심평원 약국정보서비스) 전수 조사 완료: 3대 원천 기본 명세·URL·확인일자, 공공누리 제1유형 이용조건, 4대 의약품 식별 코드(품목기준코드·표준코드·보험코드·주성분코드) 역할 분리, Yakri 10개 내부 필드 매핑표, 식약처-심평원 연계 공식 키(KPIS 매핑 마스터) 및 안전 대안, MVP 필수/2차/제외 분류안 제시. 상세는 아래 "Gemini 결과 (2026-09-18): DEC-003 공식 공공데이터 조사" | 정부 공식 포털(data.go.kr, hira.or.kr, nedrug.mfds.go.kr, biz.kpis.or.kr) 최신 공고 및 API/파일 명세 대조 확인 | 정원·형우가 DEC-003 의사결정에 활용 (MVP 1차 배치로 '심평원 약제급여목록표 엑셀 단독 원천' 채택 권고: 처방약 23,000건 전수 공식 주성분코드 보유, 추정 매칭 0%, 즉시 엑셀 확보 가능) |

| 2026-09-18 | Claude | 약품 카탈로그 구현 독립 QA(읽기 전용): RLS/GRANT·`search_medicines` 안전성·`SECURITY INVOKER`·ETL 인코딩/경계값·official/unverified 문구·대량 적재 전 테스트 우선순위 6항목 전부 검토. Blocker/High 없음, Medium 1건(ETL `mapping_confidence`가 셀 존재 여부만 보고 판정 — 향후 식약처·심평원 교차 매칭 재사용 시 "대체조제 임의 확정 금지" 원칙과 충돌 위험), Low 1건(패턴문자·1글자·limit 상한이 영구 회귀 테스트로 고정 안 됨). 상세는 위 "Claude 결과 (2026-09-18): 약품 카탈로그 독립 QA" | `python3 -m unittest`로 기존 ETL 테스트 6개 직접 재실행(통과), BOM·빈 셀·길이초과·`mapping_confidence` 판정은 별도 스크립트로 직접 호출해 재현 검증(가짜 성분코드 값도 `official`로 판정됨을 실제로 확인). pgTAP은 원격/Docker 없어 SQL 읽기로만 검증 | Codex가 Medium 1건 먼저 검토(플래그 도입 제안), 정규화 CSV를 실제 `medicines`에 적재하는 스크립트가 아직 없다는 점도 함께 인지 필요 |

| 2026-09-18 | Codex | 약품 카탈로그 후속 작업을 Claude의 독립 QA와 Gemini의 공식 공공데이터 원천 조사로 분리하고, 수정 금지 경로·결과 형식·완료 기준을 아래 담당별 최신 요청에 명시 | 두 작업의 범위가 서로 겹치지 않으며 모두 코드·원격 DB 변경 없이 `AI_HANDOFF.md`의 지정 결과 절만 작성하도록 제한 | Gemini 조사 결과로 DEC-003을 정원·형우가 결정하고, Claude의 Blocker/High·Medium 결과를 Codex가 선별 반영 |

| 2026-09-18 | Codex | 공공 약품 기준정보용 `medicines` 테이블·활성 품목 RLS·읽기 전용 권한·한글 `pg_trgm` 인덱스·제한형 `search_medicines` 함수를 원격 Yakri DB에 적용. 출처·버전·매핑 신뢰도를 검색 계약에 포함하고, 식약처/심평원 CSV 헤더 정규화·중복 충돌·중단 상태·시간대·길이 검증 ETL과 pgTAP 회귀 테스트 추가 | 원격 트랜잭션 후 ROLLBACK 검증: 활성 1건만 노출/검색, 중단 품목 숨김, 출처 반환, `%` 리터럴 처리, 1글자 검색 0건, anon SELECT 허용·INSERT 차단, 함수 `SECURITY INVOKER`. Python 테스트 6개·OpenAPI YAML 파싱·`git diff --check` 통과, 원격 migration dry-run up-to-date. Advisor: 신규 보안 경고 0; 기존 유출 비밀번호 보호 비활성 경고 1, 빈 테이블 신규 인덱스 미사용 INFO 3건 | 정원·형우가 DEC-003의 실제 원천 파일/필드·이용조건·기준월을 확정한 뒤 `scripts/medicine_catalog/normalize_medicines.py`로 첫 정규화 배치를 생성하고 검수 후 적재. 가짜 약품 데이터는 운영 DB에 넣지 않음 |

| 2026-09-18 | Codex | Supabase 대시보드 프로젝트 표시 이름을 `Yakri`로 변경하고, 원격 Auth 허용 URL·iOS URL Scheme·Android App Link를 `kr.ac.daelim.yakri://login-callback/`로 통일. 회원가입 후 이메일 확인 콜백 세션이 들어오면 확인 대화상자와 인증 화면을 순서대로 닫아 보류 중인 문의를 재개하도록 연결 | `supabase config diff`에서 선언 항목 미적용 0건 및 기존 원격 설정 16개 유지 확인, plist·Manifest XML 검사 통과, `dart format` 변경 0건, `flutter analyze` 무결점, 전체 테스트 23개 통과, iOS Simulator debug build 성공, `simctl openurl`로 커스텀 Scheme 실행 성공. Android SDK 미설치로 APK 빌드는 대기 | 실제 수신 가능한 이메일 1개로 가입→메일 링크→앱 복귀→약관 기록→문의 재개를 수동 확인. Android SDK 설치 후 APK·실기 딥링크 확인 |

| 2026-09-18 | Codex | Supabase `user_agreements`를 사용하는 별도 Repository·ViewModel 계층을 연결하고, 회원가입 세션 생성 시 필수 약관 2종을 서버 시각으로 일괄 기록. 로그인·기존 세션은 문의 직전 최신 문서 버전을 확인하며 누락·버전 변경·철회 상태이면 재동의 화면을 완료한 뒤에만 보류 문의를 재개 | `dart format`, `flutter analyze` 무결점, 전체 테스트 22개 통과, iOS Simulator debug build 성공. 원격 DB에서 authenticated 역할로 필수 약관 2행 일괄 INSERT/RLS 검사 후 ROLLBACK 통과(`inserted_required_agreements=2`) | Claude가 이메일 인증 포함 실제 기기 E2E와 네트워크 실패·큰 글자·스크린리더를 독립 QA. 출시 전 전문 약관 확정 시 `RequiredAgreementVersions`를 새 버전으로 올리고 전문 링크 연결 |

| 2026-09-17 | Codex | 원격 `rehearsallab` 프로젝트의 인증 기준선을 로컬 이력과 동기화하고 Yakri 표준 `profiles`·`user_agreements`로 이관. 기존 `consent_records`는 삭제하지 않고 private 보관본으로 격리했으며 기존 인증 사용자 프로필을 백필하고 신규 가입 프로필 트리거를 설치 | 전체 이관 SQL 트랜잭션 dry-run 후 원격 적용, RLS 본인 SELECT·UPDATE·INSERT 허용 및 타 사용자 SELECT·UPDATE 차단 검사와 임시 Auth 사용자 INSERT→프로필 자동 생성→ROLLBACK 검증 통과. anon 권한 0·private 함수 공개 실행권 0, 성능 Advisor 0건. 보안 Advisor는 프로젝트 설정의 유출 비밀번호 보호 비활성 경고 1건만 남음 | Supabase 대시보드 표시 이름을 `Yakri`로 변경하고 앱에서 실제 회원가입·약관 기록 E2E 검증 |

| 2026-09-17 | Claude | 약품 기준정보 ETL 사전 설계(Sprint 3 대비, 읽기 전용·설계만): 심평원·식약처 연계 `medicines` 정규화 스키마, ingredientCode 매핑 5원칙(공식 코드만/신뢰도 구분/판정 필드 금지/제형·함량 노출/데이터 시점 명시), RLS(조회 전체공개·쓰기 완전차단)·트라이그램 검색 인덱스·멱등 upsert 설계. 상세는 위 "Claude 결과: 약품 기준정보 ETL 사전 설계" | 문서·계약(`ARCHITECTURE.md`/`LEGAL_GUARDRAILS.md`/`openapi.yaml`/`PROJECT_PLAN.md` Sprint 3) 교차 검토. 실제 SQL 실행은 Docker·원격 프로젝트 없어 미검증 — Codex가 `backend/supabase/migrations/` 작업 중이라 실제 마이그레이션 파일·scripts/도 만들지 않음(경로 충돌 방지 + DEC-003 미결정) | DEC-003 결정 후 형우가 이 설계를 실제 마이그레이션·ETL 스크립트로 구현 |

| 2026-09-17 | Gemini·Codex | 약국 응답 상태를 색상만이 아닌 아이콘·텍스트 배지로 구분하고 모든 카드에 `약국 직접 응답` 출처와 거리 순위 시맨틱을 추가 | Codex 재검증: `dart format`, `flutter analyze` 무결점, 전체 테스트 16개 통과(상태별 아이콘·시맨틱·응답 3건 출처 표시 포함) | 큰 글자 2.0배·VoiceOver/TalkBack 실기 확인 |

| 2026-09-17 | Claude | Gemini가 제안한 "추천 작업 후보 1번"(약국 응답 카드 상태 배지·출처 명확화·접근성)을 다울님 지시로 대신 구현 — **Gemini는 이 항목 착수하지 마세요.** `PharmacyResponseStatusBadge`(아이콘+색상 칩, tokens.json success/warning/teal 매핑)와 `PharmacySourceTag`("약국 직접 응답" 고정 표시) 위젯 신설, `yakri_colors.dart`에 누락돼 있던 success/warning/danger 토큰 추가, 순위 아바타에 `Semantics(label: '거리 순위 N위', excludeSemantics: true)` 부여(중복 숫자 낭독 제거) | `flutter analyze` 무결점, 전체 테스트 16개 통과(신규 4개: 상태별 아이콘 구분·시맨틱 라벨·출처 태그 검증). `debugDumpSemanticsTree()`로 카드 전체가 하나의 시맨틱 노드로 병합됨을 직접 확인 후 테스트를 `RegExp` 부분일치로 보정 | 2·3번 후보(공공데이터 필드 매핑, 7대 예외 상태 UI)는 아직 미착수 — Gemini가 이어서 진행 가능 |

| 2026-09-17 | Codex | Claude의 profiles 초안을 바탕으로 `profiles`·`user_agreements`, 최소 열 권한, 소유권 RLS, private 트리거 함수, OpenAPI 계약을 설계 | OpenAPI YAML 파싱, diff 검사, RLS·권한 위험 패턴 정적 점검 통과. 이후 원격 기존 스키마가 발견되어 초안 파일은 원격 이력과 일치하는 기준선·이관 마이그레이션으로 대체 | 상단 원격 인증 스키마 완료 항목으로 후속 검증 완료 |

| 2026-09-17 | Claude | Codex 인계사항("profiles/RLS 구현")에 대한 초기 SQL 초안 작성: 최소 프로필, 소유권 정책, 신규 가입 프로필 트리거 설계 | 당시 원격 연결과 로컬 Docker가 없어 실행 검증하지 못했으며, 이후 Codex가 원격 이력과 병합·검증하여 초안 파일을 제거 | 상단 원격 인증 스키마 완료 항목으로 통합 |

| 2026-09-17 | Codex | Claude가 발견한 거리순 표시 의존 문제 수정: Repository 응답 순서와 무관하게 도메인 Use Case가 거리 오름차순·동거리 이름순으로 정렬하고 불변 목록을 반환하도록 강제 | `flutter analyze` 무결점, 전체 테스트 12개 통과. Mock 응답을 의도적으로 비정렬화하고 단위 테스트와 실제 화면 좌표 순서 단언으로 회귀 검증 | 실제 Supabase Repository에서도 동일 ViewModel 경로를 사용하도록 유지 |

| 2026-09-17 | Codex | 첫 실행 온보딩, 이메일 회원가입·로그인, 이메일 확인 대기, 로그아웃, 게스트 탐색 후 문의 직전 인증, 로그인 후 보류 문의 자동 재개를 계층형 구조로 구현. Supabase URL·publishable key는 `dart-define`으로만 주입 | `dart format`, `flutter analyze` 무결점, 단위·위젯 테스트 11개 통과, iOS Simulator debug build 및 첫 실행 온보딩 육안 확인 | 실제 Supabase Auth 원격 검증, 약관 동의 서버 기록·profiles/RLS 구현, Android SDK 설치 후 빌드 필요 |

| 2026-09-17 | Gemini 3.8 Flash-high (Antigravity) | Gemini 1순위 제안 반영: `PrescriptionReviewScreen`에서 중복 `MedicineSearchScreen` 경유를 제거하고 확인 버튼 탭 시 곧바로 `InquiryScreen`(미인증 시 `AuthScreen` 검증 연계)으로 직행하도록 개선, 카드 내 '약품명 수정' 버튼(`edit-prescription-medicine-button`) 분리, 카피 순화 | `dart format`, `flutter analyze` 무결점, 위젯/유닛 테스트 10개 전체 통과 (`prescription review directly starts inquiry...`, `prescription review allows editing...` 검증) | 실제 OCR 연동 시 다중 약품 목록화 및 수정 팝업 확장 |

| 2026-09-17 | Gemini 3.8 Flash-high (Antigravity) | 환자 앱 1차 흐름 UX·카피 리뷰 완료: 3분 내 수행 가능성 검증(처방전 40~75초 / 직접검색 20~30초), 처방전 확인 후 중복 화면 스킵안, 가드레일 준수 카피 정밀화, 7대 예외 카피, 접근성 TOP 5 도출. 상세는 아래 "Gemini 결과: 환자 앱 1차 흐름 UX·카피 리뷰" | Flutter 4개 화면 코드 정적 분석, `PROJECT_PLAN.md`·`LEGAL_GUARDRAILS.md`·`tokens.json` 대조 — 실기 사용자 테스트 미수행 | Codex가 화면 전환 경로(PrescriptionReview -> InquiryScreen 직행) 및 카피 리팩터링 시 반영 |

| 2026-09-17 | Claude | 온보딩·인증 진입 흐름 사전 QA(읽기 전용, 구현 전 설계 검토): 앱 시작 상태 6가지 표, Splash/권한/세션 겹침 방지 기준, 약관·권한 문구 순서, `profiles` 최소 필드, Supabase RLS 점검표, 테스트 시나리오. 상세는 위 "Claude 결과: 온보딩·인증 사전 QA" | 현재 코드에 인증 관련 코드 자체가 없음을 확인(순수 설계 검토, 코드 실행 검증 대상 없음). 문서·계약(`PROJECT_PLAN.md`/`ARCHITECTURE.md`/`LEGAL_GUARDRAILS.md`/`openapi.yaml`) 교차 검토 | Blocker/High 없음, Medium 1건(로그인 강제 시점 전제, 전화번호 저장 여부)을 DEC-004로 결정 대기에 추가 — Codex 구현 전 다울·형우 결정 필요 |

| 2026-09-17 | Claude | Splash 독립 QA(읽기 전용) 5건 발견 후, Codex가 같은 세션에서 즉시 반영한 High 1·Medium 2·Low 1건을 재검증까지 완료. 상세는 위 "Claude QA 결과"·"Codex — Splash QA 재검증 결과" | 1차: `flutter analyze` 무결점·테스트 4개 통과 확인 후 코드 리딩으로 이슈 도출. 재검증: 수정된 XML/Dart 재확인 + `flutter analyze` 무결점·테스트 5개 전부 통과 재확인 — 시뮬레이터/실기 실행은 하지 않음 | Low 5(하드컷 전환, 필수 아님)·Android 12+ 실기·큰 글자·VoiceOver/TalkBack·저사양 프레임드랍만 실기 확인 대기 |

| 2026-09-17 | Codex | A형 ‘길이 이어지는 캡슐’ Splash 구현: 네이티브 딥 네이비 첫 프레임, 대각선 로고 드로잉·빛 이동·워드마크, 완전 종료 후 홈 마운트, 모션 감소 대응 | Flutter analyze 무결점·위젯 테스트 5개·네이티브 XML 검사·iOS Simulator 빌드 및 프레임 확인 통과; Android는 SDK 미설치로 빌드 미검증 | Claude 독립 QA와 합류 수정 완료, Android 실기 확인 필요 |

| 2026-09-17 | Codex | 환자 앱 1차 흐름 구현: 처방전 인식 결과 확인·직접 검색·약국 문의 대기·거리순 응답, Repository/ViewModel/UI 분리와 반응형 레이아웃 적용 | Dart 분석 무결점·Flutter 위젯 테스트 3개 통과 | 실제 OCR·위치 권한·Supabase 문의 API 연결 |

| 2026-09-17 | Codex | 전체 화면 전환을 순차 퇴장→진입 방식으로 통일하고 섹션·카드·검색 결과·문의 상세에 절제된 모션과 모션 감소 접근성 적용 | TypeScript 검사·production build 통과 | 실제 기기에서 저사양 환경 체감 확인 |

| 2026-09-17 | Codex | 임시 SVG brandMark를 제공된 정식 캡슐 도로 로고로 교체하고 favicon·Apple touch icon에 공통 적용 | TypeScript 검사·production build·실제 브라우저 헤더 확인 | 앱 아이콘 세트 생성 시 같은 원본 사용 |

| 2026-09-17 | Codex | 서비스 소개, 환자용 웹, 약국포털을 하나의 반응형 웹으로 구성하고 macOS 실행 파일 추가 | TypeScript 검사·production build·데스크톱/390px 모바일·검색/약국응답 상호작용 확인, 브라우저 오류 없음 | 실제 Supabase 연결 전 데이터 계약 검토 |

| 2026-09-17 | Codex | 모노레포, Flutter 앱, 약국 PWA, Supabase·계약·디자인·협업 문서 기초 구성 | Dart 분석 무결점, Flutter 테스트 통과, 웹 typecheck·production build 통과 | Sprint 1 화면 프로토타입 착수 |

