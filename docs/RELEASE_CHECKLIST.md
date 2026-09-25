# YakRi 환자 앱 출시 체크리스트

기준일: 2026-09-24

법적·의료 안전 출시에 관한 세부 기준은 [`LEGAL_COMPLIANCE.md`](LEGAL_COMPLIANCE.md)를 우선합니다.

## 자동 검증 완료

- [x] Flutter 정적 분석 무결점
- [x] Flutter 단위·위젯 테스트 65개 통과
- [x] iOS Simulator Debug 빌드 성공
- [x] iOS Device Release 무서명 빌드 성공 (`Runner.app`, 76.3MB)
- [x] 앱 표시 이름 `YakRi Patient`, 아이콘, 카메라·위치 권한 설명 확인
- [x] 이메일 확인 딥링크 `kr.ac.daelim.yakri://login-callback/` iOS·Android 등록
- [x] 공개 Supabase URL·publishable key만 앱에 주입하고 secret/service-role key 미포함
- [x] 실제 HIRA 2026-09 카탈로그 22,045건 원격 적재 및 검색 확인
- [x] 실제 사용자 ID와 롤백 QA 약국으로 문의→수동 응답→신고→방문 완료 원격 RLS E2E 통과
- [x] 기기 통합 테스트 소스와 Flutter Driver 진입점 추가
- [x] 비밀번호 재확인 → 열린 문의 취소 → 전역 세션 철회 → Auth 사용자·연결 데이터 삭제 Edge Function 배포 및 앱 버튼 연결
- [x] 공개 이용약관·개인정보처리방침 HTTPS URL 배포 및 앱 설정 화면 연결
- [x] Android SDK API 36·Build Tools 36.0.0·platform-tools·command-line tools 설치 및 Flutter 경로 설정
- [x] 공개 웹 `#/delete-account` 본인확인·영구삭제 흐름 구현, Edge Function 브라우저 CORS 배포·원격 preflight 200/무인증 401 검증
- [x] Android NDK 28.2.13676358 설치, release AAB 무서명 빌드 성공(69.5MB) 및 `jarsigner`로 미서명 상태 확인
- [x] 문의 대상 최근접 30곳 제한과 주변 참여 약국 목록 RPC를 원격 적용, 익명 호출 및 보안 검사 확인
- [x] iOS OCR을 Apple Vision으로 교체하고 Apple Silicon iOS 27 Simulator Debug 빌드·실행 및 핵심 문의 통합 테스트 통과

## 출시 전 차단 항목

- [ ] 삭제 전용 QA 계정으로 `내 데이터 전체 삭제` 파괴적 원격 E2E 1회 실행(코드·배포·무인증 401 검증은 완료)
- [ ] 유효한 Apple Development Team·배포 인증서·프로비저닝 프로파일 설정 후 실기기 설치
- [ ] Android 고유 application ID 최종 확정, 업로드 keystore 생성·안전 백업 후 `key.properties` 입력하고 release AAB 재빌드·서명 검증
- [ ] iOS 실기기와 Android 실기기에서 카메라 OCR, 사진 임시파일 삭제, 위치 허용·거부·설정 복귀를 수동 검증
- [ ] VoiceOver·TalkBack, 320px·큰 글자, 저속·오프라인, 전화·지도 외부 앱 전환 수동 검증
- [ ] 아래 공개 URL의 운영자 법적 명칭·개인정보 보호 책임자·고객지원 연락처·Supabase 처리 지역을 확정하고 법률 검토 후 초안 문구 교체
- [x] 시연용 웹을 Cloudflare Pages HTTPS 도메인에 배포하고 `#/delete-account` 공개 화면 확인
- [ ] `https://yakri-demo.pages.dev/#/delete-account`를 Google Play 계정 삭제 URL로 등록
- [ ] App Store 개인정보 라벨·Google Play Data safety·연령 등급·고객지원 URL 작성
- [ ] Supabase Auth의 유출 비밀번호 보호 기능 활성화
- [ ] 운영용 실제 약국 검증·멤버십 등록 후 환자 앱↔약국 포털 브라우저 E2E 실행
- [x] 데모 센티넬 약국 25,820곳은 웹 시연 목록에 남기고, 환자 앱의 참여 약국 수·실제 문의 대상에서는 제외. 정식 검증 시각과 활성 약국 멤버십이 모두 있는 곳만 실제 문의 대상으로 허용

## 공개 문서 URL

- 서비스 이용약관: `https://eqbhlyewscsafabnlarc.supabase.co/functions/v1/legal/terms`
- 개인정보처리방침: `https://eqbhlyewscsafabnlarc.supabase.co/functions/v1/legal/privacy`
- 시연용 웹: `https://yakri-demo.pages.dev/`
- Google Play 계정 삭제 URL 후보: `https://yakri-demo.pages.dev/#/delete-account`
- 두 URL 모두 2026-09-18에 인증 없이 HTTPS `200`과 `text/html; charset=utf-8`, CSP·HSTS 응답을 확인했다.

## 운영 웹 배포 결정

- 배포처는 사용자가 [Cloudflare Pages](https://developers.cloudflare.com/pages/framework-guides/deploy-a-vite3-project/)로 확정했다. Direct Upload 프로젝트 `yakri-demo`를 무료 플랜의 기본 HTTPS 주소 `https://yakri-demo.pages.dev/`에 배포했다. 자체 도메인은 아직 미정이다.
- 운영 주체는 개인 개발자 계정으로 확정했다. 공개 법적 문서에 들어갈 개인의 실제 성명·고객지원 이메일·개인정보 보호 연락 담당 정보는 아직 받지 않았으므로 임의 기입하지 않는다.
- 현재 포털은 Vite 정적 웹이다. 프로젝트 루트 `apps/pharmacy_portal`, 빌드 명령 `npm run build`, 출력 디렉터리 `dist`를 사용한다.
- 빌드 환경에는 `VITE_SUPABASE_URL`과 `VITE_SUPABASE_PUBLISHABLE_KEY`만 넣는다. service-role 키·DB 비밀번호는 브라우저 빌드에 넣지 않는다.
- 공개 `/#/delete-account`에서 본인확인·삭제 입력 화면까지 확인했다. 실제 영구삭제는 삭제 전용 QA 계정으로 별도 검증한다. [Google Play](https://support.google.com/googleplay/android-developer/answer/13327111?hl=en)는 앱 내 삭제 경로와 별도 웹 삭제 경로를 요구한다.
- 개인 운영자의 실명·개인정보 보호 연락 담당과 전용 고객지원 이메일을 준비한다. Supabase 프로젝트 리전은 `ap-southeast-2`(호주 시드니)로 확인했다. 실명·연락처와 국외 처리 고지 범위를 법률 검토하기 전에는 공개 약관·처리방침의 초안 문구를 임의로 바꾸지 않는다.

## 현재 확인된 환경 제약

- Android NDK 28.2.13676358(r28c)는 설치 완료했다. release AAB는 69.5MB로 빌드됐지만 실제 업로드 keystore가 없어 의도대로 미서명 상태다. `flutter doctor`의 Android license 상태는 아직 `unknown`으로 남아 있다.
- iOS OCR은 Apple Vision, Android OCR은 ML Kit을 사용한다. iOS 27 Simulator Debug 빌드는 성공했으며 실제 OCR 인식 품질과 임시 이미지 삭제는 기기에서 확인해야 한다.
- 앱 버전은 `1.0.0+1`이며 첫 스토어 업로드 전에 마케팅 버전·빌드 번호를 최종 확정해야 한다.
- Android release 설정에서 debug 키 fallback은 제거했다. 실제 keystore 비밀번호와 파일은 저장소에 넣지 않으며 `android/key.properties.example` 형식으로 로컬에만 설정한다. 현재는 실제 키가 없어 스토어용 서명 빌드를 만들 수 없다.
- 2026-09-24 재확인: 이 Mac의 유효한 Apple 코드서명 identity는 0개, provisioning profile 디렉터리는 없으며 Xcode Development Team도 설정되지 않았다. 실제 `ios/ExportOptions.plist`와 `android/key.properties`는 Git 무시 대상이다.
- 2026-09-24 `flutter devices`에서는 iPhone 18 Pro 시뮬레이터, macOS, Chrome만 연결된 것으로 확인했다. `GreenVision`과 iPad는 무선 탐색 오류로 사용할 수 없었으며 Android 실기기도 감지되지 않았다. 실기기 설치·OCR 수동 검증은 아직 수행하지 않았다.
- 데모 센티넬(`2026-09-21 00:00:00+00`)이 찍힌 약국 25,820곳은 사용자 요청에 따라 원격 DB와 웹 시연 목록에 유지한다. 2026-09-23 원격 마이그레이션부터 환자 앱의 참여 약국 수·문의 대상은 이 표식을 제외하고 활성 멤버십을 요구한다. 원격 확인 당시 실제 문의 가능 약국과 활성 멤버십은 각각 0곳이었다. 실제 약국 계정 E2E는 아직 수행하지 못했다.
- `20260921060000_limit_inquiry_targets.sql`, `20260922100000_list_nearby_participating_pharmacies.sql`, `20260922110000_nearby_pharmacies_invoker.sql`을 2026-09-22 원격 적용했다. 익명 역할의 주변 약국 조회는 30건으로 제한되고 새 RPC의 `SECURITY DEFINER` 경고는 제거됐다.
- 2026-09-22 공개 Pages에서 HTTPS `200` 응답, 소개 화면, `/#/web`의 시연 데이터 안내, 실제 약품명 검색 결과 2건, `/#/pharmacy` 로그인 화면, `/#/delete-account`의 본인확인 화면을 확인했다. 모바일 실제 URL 육안 QA와 Play Console 등록은 남아 있다.

## 재실행 명령

```bash
cd apps/patient_app
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/patient_core_flow_test.dart \
  -d <physical-device-id>
flutter build ios --release --no-codesign
flutter build appbundle --release
```

Apple 팀 연결 뒤 `ios/ExportOptions.plist.example`을 저장소 밖의 실제 파일로 복사하고 Team ID를 넣어 `flutter build ipa --export-options-plist=<실제 파일>`로 배포 산출물을 만든다. Android는 `android/key.properties.example`을 `key.properties`로 복사한 뒤 실제 업로드 키 경로와 로컬 비밀값을 넣는다. 두 실제 설정 파일과 키는 커밋하지 않는다.
