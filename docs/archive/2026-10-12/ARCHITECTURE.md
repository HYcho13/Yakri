> 보관 시점: 2026-10-12 문서 정리 전 작업 사본. 당시 판단·실패·수치를 보존한 기록이며 현재 상태는 [문서 안내](../../README.md)를 따른다. 상대 링크만 새 위치에 맞게 조정했다.

# Yakri 기술 구조

## 현재 실행 상태 (2026-10-05 소스·기록 대조)

- 앱 증상 검색은 `main.dart`에서 주입을 중단했고 서버는 `paused.ts`만 실행한다. 아래 2단계 증상 탐색 설명은 보존된 구현 명세이며 현재 서비스 진입 흐름이 아니다.
- 홈의 `주변 약국 빠르게 찾기`는 `InquirySetupScreen.browse`로 공개 위치만 탐색한다. 약품 선택·참여 수 조회·문의 전송을 실행하지 않는다.
- iOS OCR은 Apple Vision, Android는 ML Kit 한국어 모델이다. 실제 촬영 품질·개인정보 제외·삭제 QA는 별도다.
- 10-01 기록상 Kakao Native 설정·iOS 번들 등록 완료. Android 등록과 실제 지도·핀·공급자 표시 QA는 남아 있다. 키 미설정·SDK 오류 시 OSM 대체를 유지한다.
- 법적 문서 원문은 `backend/supabase/functions/legal/documents.ts`. 앱은 생성 파일, 웹은 서버 JSON을 내부 화면에서 표시한다.
- 저장한 약은 로그인 사용자별 secure storage와 별도 동의 기반 서버 동기화를 사용한다. 레거시 SharedPreferences 목록은 명시적 가져오기 경로로 남긴다.
- 데이터·배포·기기 검증은 확인 날짜의 스냅샷이다. 현재 인계는 [AI_HANDOFF.md](../../AI_HANDOFF.md), 출시 조건은 [RELEASE_CHECKLIST.md](../../RELEASE_CHECKLIST.md)를 따른다.


## 1. 선택한 기술

| 영역 | 기술 | 이유 |
|---|---|---|
| 환자 앱 | Flutter / Dart | iOS·Android 동시 개발과 기존 팀 경험 활용 |
| 약국 화면 | React / TypeScript / Vite PWA | 설치 없이 시작하고 PC·태블릿·모바일에 대응 |
| 백엔드 | Supabase | Auth, PostgreSQL, PostGIS, Realtime, Edge Functions 통합 |
| OCR | iOS Apple Vision / Android ML Kit 한국어 | 온디바이스 인식, 사용자 후보 확인·수정, 원본 외부 전송 최소화 |
| 지도 표시 | Kakao Maps 네이티브 SDK (`kakao_map_sdk`) + `flutter_map`/OSM 대체 표시 | 네이티브 키 등록 시 카카오 지도로 약국 위치를 표시. 키 미설정·SDK 오류 시 기존 지도 유지 |
| 주소·장소 검색 | Kakao Local API + Supabase Edge Function | 동명 지역·역·건물 후보를 전체 주소와 함께 표시해 사용자가 선택 |
| 계약 | OpenAPI + JSON Schema | 앱·웹·백엔드의 필드 불일치 방지 |

## 2. 시스템 흐름

```text
환자 Flutter 앱 ─┐
                 ├─ publishable key ─ Supabase Auth / API / Realtime
약국 React PWA ──┘                         │
                                          ├─ PostgreSQL + PostGIS
                                          ├─ Edge Functions
                                          └─ 공공데이터 동기화 작업

처방전 이미지 → 기기 OCR → 확인된 텍스트만 정규화 API로 전송
```

### 실제 사용 API·외부 서비스 원장 (2026-09-30)

| 대상 | 현재 사용처와 역할 | 인증·데이터 경계 | 상태 |
|---|---|---|---|
| Supabase Auth·PostgREST/RPC·Realtime | 환자/약국 계정, 약품·약국 조회, 문의·응답 | 앱·웹에는 publishable key, 테이블 RLS 적용 | 사용 중 |
| Supabase Edge Functions | `legal`, `delete-account`, `symptom-search`, `place-search` | 서버 secret은 Edge 환경에만 보관 | `place-search` 개발 프로젝트 배포·실 API 응답 확인 완료. 공개 출시 검토는 별도 |
| 식약처 e약은요 API | 효능·주의사항과 사진의 수집 원천; 증상 검색 구현 보존 | 키는 서버 secret. 현재 증상 진입점은 원천 호출 없음 | 10-01 증상 API 잠정 중단; 기존 데이터 스냅샷 보존 |
| 식약처 의약품 공개 데이터 | 약품 목록과 낱알 사진의 오프라인 적재 원천 | 앱 검색 DB/검증된 사진 색인과 구분; 포장 사진 허락을 뜻하지 않음 | 사용 중 |
| Kakao Local 주소·키워드 검색 | `은행동` 등 동명 주소 후보, 역·건물·아파트 장소 후보 | 앱 검색어 → `place-search` Edge → Kakao. `KAKAO_REST_API_KEY`는 서버 secret. 위치 좌표·약품명은 검색 요청에 보내지 않음 | 개발 프로젝트에서 키 설정·함수 배포·실 응답 확인 완료. 공개 출시 검토는 별도 |
| Kakao Maps iOS·Android SDK | Flutter 약국 위치 지도의 기본 공급자 | 앱 빌드 시 `KAKAO_NATIVE_APP_KEY` 주입. REST 검색 키와 별개이며 iOS 번들 ID·Android 패키지/키 해시 등록 필요. 지도 화면 범위·네트워크 정보가 Kakao에 전달될 수 있음 | 네이티브 연동·양쪽 빌드 완료. 10-01 iOS 번들 등록 기록 있음. Android 등록·실제 지도 표시는 미검증 |
| OpenStreetMap 표준 타일 | 카카오 키 미설정·SDK 오류 시 Flutter 지도 대체 표시 | 지도 화면 범위·네트워크 정보가 타일 공급자에 전달될 수 있음 | 대체 표시 유지, 공개 서비스용 공급자 재검토 필요 |
| 기기 위치·지오코딩 / 온디바이스 OCR | 현재 위치 권한, 로컬 OCR | 외부 Kakao 키와 별개. 지오코딩 첫 결과 자동 선택은 새 주소 검색 흐름에서 사용하지 않음 | 사용 중 |
| Google Maps SDK | 사용하지 않음 | 해당 없음 | 미사용 |

Kakao 검색 결과가 여러 개일 때 첫 항목을 자동 확정하지 않는다. 사용자는 전체 주소를 확인해 한 후보를 고른다. 검색어는 Kakao로 전달되지만 문의와 운영 로그에 저장하지 않는다. 로그인 없이 장소를 찾는 흐름을 유지하기 위해 `place-search`의 JWT 검증은 끄며, 공개 엔드포인트의 할당량·남용 방지는 출시 전 별도 점검한다. 키가 없거나 공급자 오류인 경우 빈 결과로 위장하지 않고 오류·재시도를 제공한다. Kakao Developers REST API 키를 Supabase Edge secret `KAKAO_REST_API_KEY`로 설정한 뒤 함수를 배포해야 실제 검색이 가능하다. 출처: [Kakao Local API](https://developers.kakao.com/docs/ko/local/dev-guide), [Supabase Edge Function Secrets](https://supabase.com/docs/guides/functions/secrets).

실연결 체크(2026-09-30): Yakri 원격 프로젝트 `eqbhlyewscsafabnlarc`에서 `KAKAO_REST_API_KEY` secret의 **존재만** 확인하고 `place-search`를 배포했다. 실 API 응답은 `은행동` 20건(성남·시흥·대전 등 동명 지역 포함), `역삼역` 15건, `롯데월드타워` 15건, 결과 없는 검색어 0건이었다. 각각 HTTP 200이며 키 값은 확인·기록하지 않았다. `역삼역`처럼 키워드 결과에는 관련성이 낮은 후보가 섞일 수 있어 주소·분류를 확인한 사용자 선택이 필요하다. 원천 장애·쿼터 초과 응답과 iOS/Android 실기기 흐름은 아직 검증하지 않았다. 공개 출시 전 DEC-007의 개인정보 고지, 쿼터·오남용 방지, 과금 조건을 결정한다. [카카오맵 사용 방법·과금 정책](https://developers.kakao.com/docs/ko/kakaomap/common).

지도 전환(2026-10-01): `apps/patient_app`은 `KAKAO_NATIVE_APP_KEY`가 빌드 환경에 있고 네이티브 초기화에 성공하면 카카오 지도를 표시한다. 약국 좌표·그룹 핀·선택된 약국 상세는 기존 앱 모델을 재사용하며 SDK 오류 시 OSM 지도에 되돌아간다. 네이티브 키는 `apps/patient_app/.env.auth.json` 같은 Git 제외 파일에 직접 추가하고 `--dart-define-from-file`로 전달한다. iOS 번들 ID는 `kr.ac.daelim.yakri.yakriPatient`, Android 패키지는 `kr.ac.daelim.yakri.yakri_patient`이다. Android에는 앱 서명별 키 해시도 필요하다. Kakao 지도 SDK는 [REST API 키와 다른 네이티브 키를 사용](https://developers.kakao.com/docs/en/kakaomap/common)하고 [공식 다크 지도는 지원하지 않는다](https://apis.map.kakao.com/ios_v2/docs/faq/). 지도에 앱의 색상 반전 필터를 적용하지 않아 지명 글자가 손상되지 않도록 한다. 실제 기기·양쪽 테마의 지도 및 공급자 표시는 키 등록 후 검증한다.

## 3. Flutter 계층

```text
lib/
├── app/                    # 앱 시작, 라우팅, 의존성 조립
├── ui/
│   ├── core/               # 테마와 공통 위젯
│   └── features/<feature>/ # View와 ViewModel
├── domain/
│   ├── models/             # 프레임워크와 무관한 불변 모델
│   └── use_cases/          # 복잡하거나 재사용되는 업무 규칙
└── data/
    ├── models/             # API 전송 모델
    ├── repositories/       # 단일 진실 공급원
    └── services/           # Supabase, OCR, 지도, 로컬 저장소
```

View는 Repository를 직접 호출하지 않습니다. ViewModel은 Repository 또는 Use Case를 생성자 주입받습니다.

### 버튼 햅틱

- `ui/core/interaction/yakri_button_haptics.dart`의 `tap`/`selection`으로 실제 버튼 위젯의 콜백을 감싼다. 하단 메인 메뉴와 같은 `HapticFeedback.selectionClick`을 실행 전에 1회 호출하며 null 콜백은 null로 유지한다. 커스텀 버튼은 콜백 전달부가 아닌 실제 InkWell/GestureDetector에서 적용해 중복 호출을 피한다.
- 텍스트·아이콘·확인·재시도·메뉴·선택 칩·약국 핀 버튼과 공통 상단 뒤로가기/닫기 버튼에 적용한다. 팝업 메뉴 열기는 `activate`, 항목 선택은 `selection` 사용. 일반 영역 터치·입력·스크롤·지도 배경·체크박스·스위치·자동 로그인 완료에는 추가하지 않는다. 버튼/메뉴의 기본 Feedback은 명시적 햅틱과 겹치지 않도록 비활성화한다.
- `test/ui/core/widgets/yakri_button_haptics_test.dart`는 플랫폼 채널을 검사해 활성 버튼 1회, 비활성·입력·스크롤 제외, 실제 홈/하단 메뉴와 상단 뒤로가기 동작을 검증한다. 실제 진동 감각은 실기기에서 확인한다.

### Splash 브랜드 모션 — Road Light v3 (2026-09-27)

- 2026-09-30 현재 라이트·다크 두 테마 모두 캡슐 안의 이동빛·점선을 표시하지 않는다. 리본 외곽·연결부·문구·1.5초 타이밍과 동작 줄이기는 그대로다. 현재 렌더/영상은 `design/motion/yakri-splash/{light,dark}-clean.png/mp4`, 비교 플레이어 B는 `frames/{light,dark}-clean.png`를 사용한다. 기존 `road-{light,dark}.*`는 09-27 길빛 안의 기록으로 보관한다. 아래 길빛 관련 설명은 해당 과거 안의 구현 기록이며 현재 앱 소스에서는 제거되었다.

- 사용자 적용 승인 후 `ribbonWidth` 기본값은 정제 28로 변경했다(최초 40 대비 30% 감소). 예전 40/32 상수는 보존하지만 현재 Stage의 모션은 v3 공통이다. IDE preview는 정제/32 × Light/Dark 네 가지. exporter 기본은 정제 28, `--dart-define=SPLASH_SLIM=true`는 32 폭에 새 모션을 출력한다. 기존 리본 모션 자체는 saved-v2와 `concepts/pre-road-motion-source.tar.gz`로 보관한다.
- 웹 리뷰 플레이어는 MP4 재생 상태가 정상이면서 실제 화면이 검게 표시되는 현상이 재현되어 `frame-player.js`의 Canvas 직접 프레임 재생으로 변경했다. 원본 Flutter PNG 91장을 260×563px, 13×7 배열의 PNG atlas(`frames/`)로 생성한다. 단일 requestAnimationFrame 시계로 모든 안을 같은 프레임에 표시하며 앱의 1.5초 타이밍은 유지한다. 미리보기만 종료 시 1050ms 완성 프레임으로 복귀하고 안내를 표시한다. 감속·정지·스크럽·완성 모습·백그라운드 정지 및 로딩 실패 안내 제공. 보관 MP4는 원본 다운로드/앱 검토용으로 유지, saved-v2는 미수정. node `--test design/motion/yakri-splash/frame-player.test.cjs`로 타임라인 회귀 검사.
- 원본 보관: `design/motion/yakri-splash/saved-v2/`의 MP4/PNG/HTML은 수정 전 복사본. `editable-source.tar.gz`는 수정 전 Splash 소스·관련 테마·토큰·exporter·테스트 스냅샷(전체 앱 백업은 아님). 복원 시 임시 디렉토리에 풀어 필요한 Splash 파일만 비교 후 옮기며 다른 테마/토큰 변경을 통째로 덮지 않는다. `compare.html`은 원본과 Road Light를 동시 비교한다. `road-*.mp4/png`, `frames/road-*.png`가 새 산출물이고 기존 slim 파일도 보존한다. 이번 v3 기기 재설치는 미수행.

- `SplashScreen`은 단일 AnimationController와 완료 콜백만 관리하며, `YakriSplashStage(progress)`가 결정적인 한 프레임을 그린다. 실제 앱·위젯 미리보기·영상 내보내기가 같은 Stage를 사용한다. 앱 시작의 온보딩/인증/홈 분기는 기존 `_LaunchGate`가 계속 결정한다.
- Flutter 첫 프레임 이후 1500ms. 30~645ms 외곽 드로잉, 180~660ms 폭 성장, 345~705ms S 연결부. 510~930ms 길 위 짧은 빛이 한 번 진행하고 뒤에 고정 크기 점선 4개가 순차적으로 남는다. 빛/길을 먼저 그리고 bridge를 위에 그려 중앙에서 실제 가림 처리. 빛에 glow/반짝임 없음, 라이트는 짙은 청록·다크는 밝은 회백색. 720~1005ms 워드마크, 840~1080ms 문장, 1230~1500ms 페이드 유지. 시간·길 좌표·폭·색은 `motion.splash`/`YakriSplashStyle`, 총 시간은 `brandHeroMs`/`YakriMotion.brandHero`. 이전 3300ms는 사용자가 수락한 브리프의 1500ms로 대체.
- 캡슐·도로·S리본 모티프를 Splash용 벡터로 재구성해 동일 경로가 끝까지 유지된다. 기준 PNG를 픽셀 단위로 복제한 것은 아니며 앱 아이콘 파일은 바꾸지 않았다. 경로 법선의 양쪽으로 폭을 확장하고 움직이는 양끝을 가늘게 처리한다. 고정 96구간·metric 캐시. v3는 외곽 glow와 흰 edge 반사를 제거하고 교차부에만 미세한 음영을 둔다. 동작 줄이기는 이동빛 없이 완성 점선 4개를 표시한다. 위젯 테스트에서 실제 painter의 RGBA 픽셀로 4개 표시·이동빛·중앙 가림·감소 모션 동일성을 검사한다.
- 라이트는 canvas `#F7F9FB`·진한 청록/블루·짙은 글자, 다크는 canvas `#0E1721`·밝은 민트/시안·밝은 글자. 첫 프레임부터 다음 화면까지 canvas를 유지하고 브랜드만 퇴장한다. 상태바도 테마 밝기를 따른다. iOS SplashCanvas의 any/dark 색상 asset, Android values/values-night 색상 resource와 API 31 Splash 배경을 대응한다. 앱은 ThemeMode.system이며 네이티브 정적 로고는 추가하지 않는다.
- 동작 줄이기는 회전·벡터 궤적·이동 없이 완성 로고의 280ms 페이드로 대체한다. 재빌드로 재시작하지 않고 완료 콜백은 1회만 호출한다. 다음 화면은 Splash 종료 뒤 마운트된다. Splash 자체에는 네트워크·반복 재생·소리·햅틱이 없다.
- 편집 원본: `lib/ui/features/splash/`, 토큰. IDE 미리보기: `previews.dart`의 라이트/다크 재생·스크럽. 리뷰 산출물: `design/motion/yakri-splash/index.html`, 두 MP4, 테마별 poster 및 comparison.png, 실제 Simulator 다크 `simulator-launch.mp4`/라이트 `simulator-launch-light.mp4`. 앱에는 MP4·HTML·외부 레퍼런스를 포함하지 않는다.
- 리뷰 페이지 하단에 Maxew/MATEEFFECTS(Dribbble)·Robinhood Wallet(Uiland)의 심벌 영역을 크롭해 원문 링크와 비교 의견을 표시한다. 여백·겹침을 검토하기 위한 참고 이미지이며 약리 로고로 사용하지 않는다. 정지 이미지에서 타이밍을 확인했다고 주장하지 않는다. Material Motion의 easing 안내도 링크한다.
- 재생용 MP4 재생성: 환자 앱 폴더에서 `flutter test tool/export_splash_frames.dart --dart-define=SPLASH_FRAMES=<임시 절대 경로>`로 실제 Flutter 프레임을 내보낸 뒤 ffmpeg `-framerate 60`/H.264/yuv420p로 인코딩한다. 테마 보간은 0ms로 고정. 0·끝 포함 91장이라 영상은 약 1.52초, 앱은 1.5초. HTML 재생에는 위 Canvas atlas를 사용하며 MP4는 다운로드용이다. 외부 라이브러리/CDN/런타임 네트워크 의존성은 없다.

### 라이트 런처 아이콘 (2026-10-01)

- 라이트 기본 아이콘은 현재 화이트 Splash의 완성 캡슐만 사용한다. `YakriCapsulePainter`를 Splash와 `tool/export_app_icon.dart`가 공유한다. 1024×1024, 배경 `YakriPalette.light.canvas`(`#F7F9FB`), 텍스트·점선 없음. 이전 절의 “아이콘 파일 미변경”은 09-27 당시 기록이다.
- 환자 앱 디렉토리에서 `flutter test tool/export_app_icon.dart` 후 `dart run flutter_launcher_icons`로 생성한다. 원본 `assets/images/app_icon_light.png`·`app_icon_dark.png`는 동일한 캡슐 painter를 테마별 팔레트로 렌더하며 텍스트·점선이 없다. 이전 `app_icon_source.png`는 원본 보관용이다. iOS AppIcon any/dark appearance에 각각 연결하고 Android 기본 mipmap은 라이트, mipmap-night는 다크 원본을 48/72/96/144/192px로 축소한다. 홈 화면 아이콘의 외관은 OS/런처 설정을 따르며 앱 테마 전환과 동일한 자동 전환을 보장하지 않는다.
- 변경 전 아이콘만 `design/rollback/2026-10-01-before-light-app-icon/`에 보관한다. 실기기에 반영하려면 새 앱 빌드 설치가 필요하다.

## 4. 핵심 데이터 구조

- `profiles`: 사용자 최소 프로필과 탈퇴 상태
- `user_agreements`: 필수 문서의 버전별 동의·철회 기록
- `pharmacies`: 약국 공공정보와 참여·인증 상태
- `pharmacy_members`: 약국과 로그인 계정의 권한 연결
- `medicines`: 제품 코드, 성분 코드, 표시명, 공공데이터 버전
- `inquiries`: 사용자 문의, 반경, 상태, 만료 시각
- `inquiry_items`: 사용자가 확인한 약품·성분 항목
- `inquiry_targets`: 문의를 전달받은 참여 약국과 계산된 거리. 환자의 정확한 좌표는 저장하지 않음
- `pharmacy_responses`: 약국 직접 응답, 응답 시각, 만료 시각
- `pharmacy_response_items`: 문의 약품별 약국 수동 응답과 약사 상담용 참고 후보
- `audit_events`: 민감 원문 없이 보안·운영 사건 기록

기존 테이블·RLS는 마이그레이션과 API 계약으로 관리합니다. 스키마 변경 전 `contracts/openapi.yaml`과 ERD를 함께 검토하고, 적용된 마이그레이션을 덮어쓰지 않습니다.

## 5. 권한 경계

- 환자는 자신의 문의와 응답만 읽습니다.
- 약국 계정은 소속이 확인된 약국에 전달된 문의만 읽고 응답합니다.
- 약국에는 사용자 이름, 전화번호, 정확한 위치, 처방전 이미지 원본을 제공하지 않습니다.
- 환자 위치는 반경 내 참여 약국과 거리를 계산하는 RPC 입력으로만 사용하고 `inquiries` 또는 로그에 저장하지 않습니다.
- `inquiry_targets`는 서버 계산으로만 만들며 환자·약국 클라이언트가 대상 약국이나 거리를 임의로 작성하지 못합니다.
- 관리자 기능은 일반 클라이언트와 분리하고 service-role 키를 브라우저나 앱에 넣지 않습니다.
- 모든 노출 테이블에 RLS와 소유권 조건을 적용합니다.

## 6. 실시간·만료 규칙

- 약국 응답은 서버 시각을 기준으로 생성합니다.
- 응답에는 `responded_at`과 `expires_at`이 필요합니다.
- 만료된 응답은 삭제하지 않고 UI에서 `재확인 필요`로 표시합니다.
- 네트워크 재연결 시 전체 최신 상태를 다시 읽은 뒤 실시간 구독을 재개합니다.
- Realtime Postgres Changes도 테이블 RLS를 그대로 적용하며, 환자는 본인 문의 응답만, 약국은 자신에게 전달된 문의만 구독합니다.

### 앱 내 약국 위치 지도 (2026-09-27 개발 구현)

- 문의 응답 화면은 약국의 공개 PostGIS WGS84 좌표를 Data 계층에서 해석해 Domain의 latitude/longitude로 전달한다. 화면에서 SDK·지오코딩을 직접 호출하지 않는다. 알 수 없는 좌표는 임의로 보정하지 않고 위치 미제공 메뉴에서 상세만 확인한다.
- 네이티브 키가 준비되면 Kakao Maps SDK를 사용하고, 준비되지 않았거나 SDK 오류가 나면 기존 `flutter_map` + OpenStreetMap 개발용 타일로 되돌아간다. 핀을 누르면 약국명·주소·직접 응답·유효시각을 확인한다. 만료 응답은 재확인 필요로 표시한다. 문의/응답 RLS와 공개 약국 조회 권한은 변경하지 않았다. 전체 약국이나 영업중 약국을 보장하는 지도는 아니다.
- 기기 좌표 핀·추적·새 위치 권한 요청 없음. 지도 공급자에는 타일 요청 범위와 네트워크 정보가 전달될 수 있으므로 정확한 사용자 좌표를 보내지 않는다는 설명과 구분한다. 공개 공급자/개인정보 고지 확정은 DEC-001 및 출시 검토로 남는다.
- Kakao 지도는 SDK의 공급자 표기를 유지하고, 대체 OSM 지도는 저작권 링크·고유 User-Agent·flutter_map 기본 HTTP 헤더 기반 디스크 캐시를 유지한다. 오프라인 일괄 다운로드·선로딩을 하지 않는다. SDK 오류 시 대체 지도와 재시도·약국 상세 접근을 제공한다. 공개 OSM 타일은 SLA가 없으므로 출시 전 대체 공급자를 재검토한다.
- 근거: [flutter_map 캐시 문서](https://docs.fleaflet.dev/layers/tile-layer/caching), [OSM 타일 정책](https://operations.osmfoundation.org/policies/tiles/).

### 문의 전 주변 공개 약국 지도 (2026-09-27 추가)

- 문의 설정의 공개 위치 탐색은 PharmacyDirectoryRepository 및 PharmacyDirectoryViewModel을 통해 조회한다. 기존 list_nearby_participating_pharmacies RPC 명칭과 과거 directory의 참여 플래그는 실제 문의 가입 여부를 뜻하지 않는다. 가까운 공개 directory 최대 50곳의 좌표를 표시하며 영업시간·재고·문의 가능 상태를 만들어내지 않는다. 원천은 심평원 약국 기본 현황이며 원천 누락/갱신 지연 가능성을 안내한다.
- 문의 가능 개수와 발송은 기존의 실제 검증+활성 약국 멤버 조건을 유지한다. 2026-09-27 원격 확인 당시 공개 directory 25,820곳, 실제 문의 대상 0곳·활성 약국 멤버 0명. 일반 주변 약국이 없다는 의미와 구분한다.
- 반경 변경 시 이전 비동기 결과가 최신 지도를 덮어쓰지 않게 세대 번호를 확인한다. 로딩/오류/빈 결과를 구분하고 위치 다시 설정과 재시도를 제공한다. 사용자 좌표는 조회 입력에서만 사용한다. 조회된 공개 약국 coordinates를 재사용하며 화면에서 HTTP/SDK를 호출하지 않는다.

### 지도 밀집 표시·테마와 반경 개수 (2026-09-27)

- 반경 버튼은 공개 directory의 주변 약국 수를 표시한다. 실제 앱 문의 가입 수와 발송 조건은 별도로 유지한다. 1/2/3km 조회를 위치별로 캐시하고 위치가 바뀌면 폐기한다. 반경당 최대 50곳이며 제한에 닿으면 50+로 표시한다. 조회 실패를 0으로 바꾸지 않는다.
- 화면 좌표에서 서로 44px 이내인 핀을 묶어 개수를 표시한다. 숫자를 누르면 확대하고 최대 확대에서는 같은 위치의 약국 선택 시트를 연다. 모든 약국을 보존하며 유료 순위나 추천 가중치는 없다. 작은 28px 표시와 48px 터치 영역을 분리하여 전역 IconButton 배경이 지도에 겹치지 않게 한다.
- 카카오 지도는 공식 다크 지도를 지원하지 않아 라이트·다크 앱 모두 원본 지도 색을 사용한다. 글자 선명도를 해치는 앱 색상 반전 필터는 카카오 지도에 적용하지 않는다. 대체 OSM 지도는 기존 테마 처리를 유지한다. 핀·출처 표기는 필터 밖에 둔다.
- MedicinePhotoImage는 테마 표면·테두리로 프레임을 맞추되 낱알 원본 RGB·각인·비율을 유지한다. 원천 이미지에 포함된 흰 배경은 남을 수 있다. 식별 정보를 바꾸는 색상 필터나 자동 crop은 적용하지 않는다.

### 홈 첫 진입 웹 모션 (2026-09-27)

- global.css revealSection(560ms, 22px)·panelReveal(520ms, 16px, scale .985)·stagger 55ms, cubic(.16,1,.3,1)을 Flutter YakriHomeReveal과 YakriMotion 토큰으로 대응. 제목, 검색/촬영 버튼, 증상 선택, 내 활동에 적용한다. 전체 레이아웃은 처음부터 확보하며 transform/opacity만 바뀐다.
- 홈이 mount될 때 한 번 실행하며 프로필 응답/상태 rebuild·하위 화면에서 돌아오면 재실행하지 않는다. 로그인 전환의 퇴장 170ms와 동기화하고 root 홈 공간 이동은 제거하여 중첩 이동을 방지한다. 시스템 disableAnimations에서는 즉시 표시한다. 숨겨진 항목은 탭/접근성에서 제외한다.
- 등장 지연은 별도 Timer 대신 controller 타임라인에 포함하여 테스트·프레임 스케줄과 일치시킨다.

### 스크롤 경계와 헤더 깊이 (2026-09-27)

- 공통 AdaptiveBody의 YakriScrollEdges는 최상위 세로 ScrollMetrics만 관찰하여 내용이 남은 방향에 18px canvas 페더를 겹친다. 끝에 도달하면 해당 방향 페더 제거. 가로 선택/지도 제스처는 무시하고 IgnorePointer/ExcludeSemantics로 터치·접근성 보존. 화면 크기·키보드 변경 중 layout 알림은 post-frame으로 합쳐 갱신한다.
- 반투명 YakriAppBar의 blur 24는 유지하되 제목 영역 전체는 canvas alpha .92~.96로 충분히 가리고, toolbar 아래 28px에서만 필터를 투명하게 감쇠한다. 스크롤 카드의 글자가 제목과 경쟁하지 않도록 심도를 높임. 값은 YakriGlassStyle/디자인 glass 토큰에 대응.

### 2단계 증상 탐색 (2026-09-27 구현 명세, 10-01 진입 중단)

- SymptomCategory 5개에 SymptomKeyword 20개를 배정. SymptomSelector는 상위 분류 텍스트 탭과 선택 후 열리는 하위 둥근 버튼을 각각 가로 스크롤로 표시한다. 초기에는 세부 증상이 없으며 initialSymptom이 있으면 해당 분류를 바로 연다. 분류 클릭은 검색하지 않고 기존 결과를 해제한다. 하위 항목만 명시적으로 API를 호출한다. 홈과 검색 화면은 같은 선택 위젯을 재사용한다. 홈은 먼저 증상 검색 카드만 표시하고 클릭 후 YakriExpandablePanel(contentSwap 380ms·10px 슬라이드인)로 높이·opacity·이동을 같은 타임라인에서 펼친다. 홈 콘텐츠는 위부터 배치하고 내 활동 앞에 32px 간격을 둔다. 남는 화면 높이를 카드 사이에 분배하지 않는다. 다시 클릭하면 접는다. 분류 텍스트 탭은 선택 밑줄과 접근성 selected 상태, 홈 카드에는 expanded 상태를 제공한다.
- Domain의 label과 searchTerm을 구분: 목 아픔→인후통, 더부룩함→복부팽만. 결과는 searchTerm이 공식 효능 원문에 포함된 경우만 허용하며 서버와 앱이 모두 검사한다. 분류는 의료 진단 분류가 아닌 탐색 메뉴이며 원문 요약/추천/개인 적합성 추론은 없다. source terms는 contracts/openapi.yaml 및 Edge 허용 목록과 대응한다.
- 20개 실제 공식 결과 개수/검증은 reports/2026-09-27-grouped-symptom-search.md. 기존 캐시·동시 호출 합치기·약품명순·빈 결과·오류 구분은 유지한다. 출시 결정 DEC-006은 그대로 미확정.

### OS별 앱 표시 이름 (2026-09-27)

- 기기 홈 화면 표시명은 한국어 `약리`, 기본값 `YakRi`. Android Manifest label은 @string/app_name, values-ko와 기본 values로 분리한다. iOS 기본 Info.plist 이름은 YakRi, en/ko InfoPlist.strings를 Xcode variant resource에 등록하며 developmentRegion은 en. OS의 언어/앱별 언어 및 선호 언어 매칭 규칙을 사용한다. 앱 내부 메뉴 전체 번역이나 bundle/package ID 변경은 포함하지 않는다.
- 기준: [Apple CFBundleDisplayName](https://developer.apple.com/documentation/bundleresources/information-property-list/cfbundledisplayname), [Android 로컬라이제이션](https://developer.android.com/guide/topics/resources/localization).

## 졸업 프로젝트 문의 연결 (2026-10-06)

- `pharmacies.is_demo_participating`는 전체 등록 약국의 시연 대상 여부다. 실제 `is_participating`, `verified_at`, `pharmacy_members`는 변경하지 않는다.
- 앱은 `YAKRI_DEMO_MODE=true`(현재 시연 빌드 기본값)에서 별도 Repository를 사용한다. 운영 빌드는 false를 명시한다.
- 약국을 직접 선택하고 `create_demo_inquiry`로 `demo_inquiries`에 저장한다. 약품 1~20개와 반경만 저장하며 정확한 좌표는 거리 검증 후 버린다.
- 웹 `#/inbox`(이전 `#/demo-inbox`도 지원)는 같은 계정의 문의만 RLS로 조회한다. `receive_demo_inquiry`는 폐기 경로로 클라이언트 실행 권한을 철회했다. 소유자는 상태만 조회하며 수신·응답은 서버가 승인한 담당자 RPC에서 처리한다.
- 사용자 화면은 일반 문의 용어를 사용하고 안내 영역에 프로젝트 운영 수신함이라는 처리 주체를 남긴다. 수신 확인은 실제 재고/약사 응답 데이터로 변환하지 않는다.

### 같은 앱의 약국 담당자 계정과 응답 연결

- `SupabaseAuthRepository`의 `StaffAccountProvider`로 로그인 후 `StaffAccountGate`를 거친다. 회원가입/로그인의 일반 사용자·담당자 선택은 로컬 UI 의도이며 권한 판단에 사용하지 않는다. 서버 `get_staff_account_context`가 반환한 승인 권한만 문의함을 연다.
- 담당자 신청은 로그인 후 약국명·주소·약사면허 또는 개설등록 번호·별도 수집 동의를 받는다. `staff_registration_requests`는 소유자만 조회하고 번호는 뒤 네 자리만 포함한다. 원본은 API 비노출 `yakri_private.staff_registration_proofs`에 AES256으로 암호화한다. 키는 Vault에 보관하고 클라이언트에는 반환하지 않는다. 계정 삭제 시 FK cascade로 신청과 암호문이 삭제된다.
- 번호 등록은 `pending` 접수이며 공식 자격 조회가 아니다. 실제 면허/소속 검토와 승인·반려·증빙 보관 정책의 운영 화면은 후속 작업이다. 기존 `pharmacy_members` 승인이나 실제 상담 권한을 자동 부여하지 않는다.
- 졸업 시연의 응답자는 관리자가 지정한 `demo_pharmacy_operators` 계정이다. 모든 프로젝트 문의를 약국별로 조회하는 운영자 권한이며 실제 약국 직원 권한과 구분한다. 일반 계정은 이 테이블을 수정할 수 없다. 검증 테스트의 임시 권한은 rollback되어 영구 담당자 계정은 아직 지정되지 않았다.
- Flutter `StaffWorkspaceScreen`과 웹 `#/pharmacy-workspace`가 같은 RPC를 사용한다. 모든 원본 약품에 상태를 하나씩 선택한 뒤 `respond_demo_inquiry`를 호출한다. 서버가 원본 이름과 응답 시각·10분 만료 시각을 기록한다. 취소·만료·권한 철회 상태는 서버에서 거부한다. 환자 ID는 운영자 조회 RPC에 포함하지 않는다.
- 환자 문의 화면과 담당자 문의함은 활성 화면에서 5초 간격으로 갱신하고 dispose/백그라운드에서 멈춘다. 응답 만료 시 환자 화면은 재확인 필요로 표시한다. 실시간 push/알림은 이번 범위에 없다.
- 서버 통합 검증은 `backend/supabase/tests/staff_response_bridge.sql`에서 권한·소유자 읽기·응답 왕복·항목 검증·증빙 마스킹/암호화·동의·취소/만료/권한 철회를 확인한다. 실제 기기에서 서로 다른 로그인 계정의 왕복 QA와 구분한다.


## 앱 언어 상태 (2026-10-08)

`AppLanguageRepository`가 로컬 선택을 읽고 저장하고, `AppLanguageController`/`AppLanguageScope`가 루트 `MaterialApp.locale`에 전달한다. main에서 선택을 먼저 복원해 Splash 첫 프레임의 언어를 고정한다. ARB/generated AppLocalizations와 Flutter 공식 delegates를 사용하며 서버 계정 프로필이나 약품 데이터는 언어 저장에 사용하지 않는다. 저장 실패는 기존 선택을 유지하고 재시도 안내를 제공한다. 적용 범위/후속 번역은 [제품 계획](../../PROJECT_PLAN.md#앱-언어-선택-2026-10-08)을 따른다.


### 웹 이메일 인증·담당자 가입 (2026-10-08)

- 운영 Auth Site URL은 `https://yakri-demo.pages.dev/?auth_callback=1`. 추가 허용 주소는 일반 콜백, `?auth_callback=staff`, 기존 모바일 `kr.ac.daelim.yakri://login-callback/`이다. 이메일 확인 필수·OTP 정책·승인 권한은 유지한다.
- 웹 가입/재발송은 일반·담당자별 emailRedirectTo를 명시한다. hash는 Auth 토큰 처리에 남겨 두고 query로 복귀 목적을 전달한다. App은 두 콜백 모두 EmailVerificationPage로 연결한다.
- 완료 화면은 getUser의 서버 이메일 인증 상태(email_confirmed_at)를 확인한다. URL 표시나 캐시 세션만으로 성공 처리하지 않는다. 만료 링크·미인증·세션 없음·연결 오류·15초 지연은 복구 UI를 제공한다. 성공 후 일반 회원은 웹 이용, 담당자는 약국 정보 등록으로 이어진다.
- `#/pharmacy-signup`과 `#/pharmacy-workspace`에서 담당자 계정 생성/로그인·메일 재발송·필수 약관 확인·약국명/주소/증빙 종류/번호·별도 수집 동의·신청 상태 조회를 제공한다. 기존 submit_staff_registration/get_staff_account_context를 재사용하며 원문 번호는 저장소·로그·localStorage에 넣지 않고 접수 후 입력 상태를 지운다.
- 등록 pending/approved 표시는 can_respond 권한과 별개다. 승인된 등록이라도 서버 업무권한이 없으면 문의함을 열지 않는다. 기존 pharmacy_members 기반 약국포털과 프로젝트 운영자 문의함의 권한 범위를 혼합하지 않는다.
- 웹 헤더·파비콘은 앱의 승인된 app_icon_light/dark 원본을 사용하며 prefers-color-scheme으로 전환한다. PWA 기본 아이콘은 라이트 원본이다.


## 사업자 조회 기반 약국 가입 신청 (2026-10-08)

공개 `verify-staff-business` Edge Function은 가입 전 단계에서 조회 동의를 확인하고 국세청 진위/계속 사업 상태 및 활성 공개 약국 이름·주소를 대조한다. 이메일별/네트워크 가명키별/전체 조회 한도를 서버에서 적용하며 공급자/API키 미설정·불일치·실패는 차단한다. NTS 키는 서버 secret만 사용한다.

확인 티켓은 비노출 스키마의 암호화 번호·이메일과 HMAC 인덱스에1시간 저장한다. 대표자명·개업일자는 저장하지 않는다. `submit_staff_registration`은 확인된 auth 이메일과 약국에 묶인 미사용/미만료 티켓만 받아 pending 신청을 만들고 소비한다. 사업자 증빙 번호는 조회 번호와 같아야 한다. 기존 미조회 pending 신청은 검증 후에만 갱신된다. 상태/원문은 사용자 metadata로 승인하지 않는다.

티켓/가명 조회한도 테이블은 RLS·무사용자권한으로 보호한다. 작성/조회 서버 helper는 service_role만 실행한다. Cron은5분마다 만료 티켓·1일 지난 한도 기록을 삭제하고 auth 계정 삭제 트리거도 티켓을 지운다. 사업자 일치는 약사 면허·소속 승인이 아니며 프로젝트 운영자 권한과 전문 자격은 구분한다.


### 담당자 전용 문의 업무·대기 복구 보완 (2026-10-08, PF-02·03·04)

- 담당자 업무 화면은 로그인 후 서버 `get_staff_account_context.can_respond`가 참인 경우에만 문의 데이터를 조회한다. 가입 시 담당자 선택이나 신청 접수는 권한이 아니다. 현재 서버는 프로젝트 운영 담당자 권한과 별도로 승인한 약사 소속 권한을 판단하며, 선택 약국 범위도 RPC에서 검증한다.
- 웹 계정 변경·로그아웃은 문의와 작성 중 응답을 즉시 비운다. 비동기 조회의 세대 번호로 이전 계정의 늦은 결과를 버린다. 앱은 화면 폐기·로그아웃 후 늦은 조회 결과를 버린다. 갱신·전송 전 서버 승인 상태를 확인하고 실패하면 업무 데이터를 비운다.
- 일반 사용자 `내 문의`는 본인 문의의 상태·응답 조회 전용이다. 이전 소유자 수신 확인 RPC의 실행 권한은 익명·로그인 역할 모두 철회했다. 담당자 수신·응답 RPC의 서버 승인 검사는 유지한다.
- 품목마다 세 상태 버튼으로 수동 선택하고 모든 품목을 확인한 뒤 명시적으로 전송한다. 대기/응답 완료 필터와 대기 우선 정렬을 제공한다. 실제 보유 여부를 AI가 생성하거나 자동 응답하지 않는다.
- 앱 대기 화면의 전화는 선택 약국의 공개 번호를 이용해 사용자가 누를 때 전화 앱을 연다. 다른 약국 선택은 선택 화면으로 돌아가며 기존 문의를 자동 취소하거나 새 문의를 자동 전송하지 않는다. 웹에서는 약국명만 담은 외부 지도 검색과 다른 약국 조회를 제공한다.
- 응답 유효성은 응답 만료 시각으로 판단한다. 요청 만료와 응답 만료를 분리하며 응답 만료 시각이 누락되면 ‘유효정보 확인 필요’로 표시한다.
- 근거: `backend/supabase/tests/staff_only_receipt.sql`, 앱·웹 권한/계정 변경/전화/선택 회귀 테스트 및 [교수님 피드백 보완 기록](../../reports/PROFESSOR_FEEDBACK_ACTION_REPORT.md). 자동 검증과 실기기 두 계정 QA는 구분한다.


### 회원가입 화면의 스크롤 브랜드·언어 (2026-10-08)

`YakriBrandLockup`은 본문과 상단 로고에 같은 테마별 아이콘과 `AppLocalizations.appName`을 사용한다. 한국어는 ‘약리’, 영어는 ‘YakRi’다. `AuthScreen`은 실제 본문 브랜드의 스크롤 끝 위치를 측정해 거의 보이지 않을 때 기존 상단 바 중앙에 작은 브랜드를 240ms 슬라이드·페이드로 표시한다. 역스크롤 시 숨기고 임계점 부근 깜빡임은 두 전환 임계값으로 방지한다. 동작 줄이기는 전환 시간을 0으로 한다. 가입·권한·인증 로직과 분리된 표현 동작이다. 관련 검사: `test/ui/features/auth/views/auth_brand_scroll_test.dart`.


## 수동 약사 검토 · 웹 관리자 (2026-10-08, PF-04)

- `submit_pharmacist_application`은 소유자 경로의 실제 비공개 면허/소속 파일·이름·번호·동의·공식 사업자 티켓을 확인한 뒤 pending 접수한다. 기존 `submit_staff_registration`은 내부 primitive로만 남기고 authenticated 실행을 철회했다. 미첨부 예전 pending 신청은 새 조회·증빙을 통해 보완할 수 있다.
- `yakri_private.review_admins`는 SQL 운영자만 지정한다. 웹 `#/admin`은 별도 가입을 제공하지 않고 기존 이메일 인증 계정을 사용한다. DB 권한과 `auth.sessions.session_id`의 유효 세션을 확인하며 사용자 metadata는 권한으로 쓰지 않는다.
- 신청 목록은 마스킹 값만 제공한다. 명시적 증빙 열람 RPC는 감사 기록을 추가하고 이름·면허번호를 복호화한다. 파일 링크는 60초, UI 상세 표시는 55초 후 숨김. 계정 변경/로그아웃 때 이전 목록·증빙과 늦은 응답을 폐기한다.
- 검토 RPC는 자기 신청 금지·3가지 확인·최소 검토 사유·행 잠금·review_version을 적용한다. 승인은 `yakri_private.pharmacist_access`에 신청 약국 한 곳의 권한만 저장한다. 기존 프로젝트 전역 운영자와 분리하고 약국별 목록·수신·응답 RPC에서 다시 검사한다. 철회는 다음 RPC부터 효력이 적용된다.
- `staff-evidence`는 비공개, JPEG/PNG/PDF 5MB 이하. 본인 UUID 경로/활성 프로필/10파일 상한, 덮어쓰기 금지·미접수 파일만 소유자 삭제 정책을 적용한다. 앱은 사진 첨부, 웹은 사진/PDF 첨부를 제공한다. 계정 삭제 Edge는 먼저 Storage API를 통해 증빙을 삭제한다.
- 일반 약국 행정 담당자 초대와 전문 상담 확장 권한, 자동 면허 API는 후속이다. 실제 자격 검토 완료와 자동/합성 검증을 구분한다.


### 앱 역할별 시작 화면과 내 계정 (2026-10-09)

서버 account context는 can_admin/account_role/pharmacy_names를 반환한다. 관리자는 관리자 홈에서 웹 검토로 이동하고, 승인 약사는 기존 약국 업무, 신청자는 등록/검토 상태, 일반 사용자는 일반 홈으로 분기한다. 앱 설정/내 계정에서 동일한 서버 역할·신청 상태·승인 소속을 표시한다. 로컬 담당자 로그인 선택은 등록 준비 의도일 뿐 권한/자격을 나타내지 않는다. 관리자 계정을 약사로 자동 전환하지 않는다. 역할/이름 조회 실패를 승인된 역할로 보이지 않도록 오류·재시도를 표시한다.


### 관리자 기본 진입과 명시적 일반 모드

앱 Gate는 로그인/시작에 서버 관리자 역할을 먼저 확인하고 관리자 홈을 렌더한다. 관리자 홈의 설정에서만 일반 모드 전환을 제공한다. 웹 일반·담당자 로그인 경로도 서버 account context를 확인해 관리자/담당자 기본 홈으로 이동한다. 관리자 설정의 일반 모드 선택은 계정별 sessionStorage에 표시 설정만 저장하며 재로그인 시 해제한다. 서버 권한과 독립적이고 일반 검색 접근은 역할 확인 성공 후에만 연다.


### 네이티브 관리자 검토 (2026-10-09)

`AdminReviewRepository`가 기존 관리자 RPC와 authenticated Storage download를 제공하고 `AdminReviewProvider`를 통해 앱에 주입한다. 목록/상세 ViewModel은 권한 거부·동시 검토·중복 제출·수명주기 및 비동기 세대를 처리한다. Domain 객체는 신청 상태·검토 버전·증빙 파일 정보를 매핑한다. Native list/detail/evidence 화면은 기존 팔레트와 라우팅을 사용한다. 원문 이름·번호는 명시적 감사 열람 후55초 동안만 표시하고 private JPEG/PNG/PDF는 메모리로 내려받아 앱에서 렌더한다. 앱 이탈·시간초과에 화면을 비우고 이미지 캐시를 evict한다. PDF 링크/텍스트 선택은 차단하고 외부 브라우저 진입은 사용하지 않는다. 웹과 서버 검토 기준/저장 형식은 동일하며 새 권한은 추가하지 않는다.


### 운영 관리·CS (2026-10-09)

OperationsRepository/Provider·Domain DTO·List ViewModel로 앱 업무 화면을 연결한다. Admin RPC는 관리자 세션 검사, 고객 RPC는 활성 본인 프로필 검사. Private 운영 제어와 감사 기록, 별도 Vault 키의 암호화 CS/답변 이력을 저장한다. 약국 접수/응답 제한은 DB 트리거에서 강제하며 공식 약국 위치/폐업 정보는 변경하지 않는다. 상세 구조/동시 수정·잠금/삭제 및 검증 근거는 [운영 관리 보고서](../../reports/ADMIN_OPERATIONS_2026-10-09.md) 참조.


### 웹 명시적 화이트·다크 테마 (2026-10-10)

`websiteTheme.ts`가 white(light)/dark/system 선택을 관리한다. 새 방문의 기본은 화이트이며 `yakri.website.theme`에 저장한 선택을 복원한다. 루트 `data-theme`가 공통·소개·검색 팔레트를 함께 결정하고 로고/파비콘/브라우저 색도 같은 테마를 사용한다. 기기 변경은 system 선택에서만 반영하며 탭 간 저장소 변경도 동기화한다. 저장소 접근 실패 시 현재 화면의 테마 전환은 유지한다. ‘내 정보 → 설정 → 웹 화면 설정’의 화이트/다크/기기 설정 버튼으로 선택하며 로그인 전에도 같은 메뉴를 제공한다. 상단 메뉴에는 테마 입력창을 별도로 표시하지 않는다. 설정 제목으로 키보드 초점을 이동하고 복귀/Escape 닫기를 지원한다. 브랜드 자간은 `--brand-letter-spacing` 및 design/tokens의 web.brandTypography 값(.015em)으로 통일했다. 계정·담당자 승인·서버 데이터와 독립된 브라우저 표시 설정이다.


웹 헤더의 내 정보는 내 문의 다음 맨 오른쪽에 둔다. 계정 메뉴는 현재 역할/이메일 식별 영역과 아이콘이 있는 내 활동·약국 업무·웹 환경 그룹으로 나누고 로그아웃은 하단에 분리한다. 웹 설정은 같은 메뉴 안의 별도 화면으로 열며 기존 서버 역할에 따라 업무 링크를 표시한다. 작은 화면은 뷰포트 안의 메뉴 너비·최대 높이/내부 스크롤을 사용한다.


### 웹 로고의 계정별 기본 화면 (2026-10-10)

`RoleHomeLink`가 기존 Account Repository의 서버 `landingRole()`을 사용한다. 비로그인은 소개(#/), 일반 사용자는 주변 약국 찾기(#/nearby), 승인 담당자는 약국 업무(#/pharmacy-workspace), 관리자는 관리자(#/admin)로 이동한다. 로고 클릭 때 역할을 다시 확인하며 오류 시 현재 화면에서 재시도를 안내한다. 계정 전환/로그아웃의 세대 번호로 이전 역할 조회 결과를 폐기한다. Auth callback의 비동기 작업은 밖으로 지연한다. 링크 이동은 권한 부여가 아니며 대상 화면의 기존 서버 검사는 유지한다.

`PatientWebPage.nearbyOnly`는 기존 약국 위치/지역 조회 UI와 Repository를 재사용하고 약품 선택 조건을 생략한다. 로그인/필수 안내 확인 이후 위치 버튼 또는 지역 선택으로 조회하며 GPS 권한을 자동 요청하지 않는다. 약품 검색은 기존 #/web에서 제공한다.


### 웹 브랜드 표시 언어 (2026-10-10)

`websiteLanguage.ts`는 한국어(기본 약리)/영어(YakRi)를 관리하며 ‘내 정보 → 설정 → 브랜드 표시 언어’에서 선택한다. 브라우저 localStorage의 yakri.website.language에 저장·복원하고 탭 간 변경을 동기화한다. 저장 실패 시 현재 페이지 전환은 유지한다. 헤더는 심볼만 표시하며 로고 대체 텍스트·홈 링크 접근성 이름·Footer·문서 제목의 브랜드를 같은 언어 값으로 표시한다. 현재 범위는 브랜드 표시이며 본문 전체 번역은 후속이다. 한국어 본문이 유지되므로 document lang은 ko를 유지하고 data-language로 표시 선택을 기록한다. 계정/권한·서버 데이터·테마 선택과 독립적인 로컬 설정이다.


### 헤더 심볼과 소개 문제 섹션 정렬 (2026-10-10)

헤더의 워드마크는 사용자 결정으로 제거하고 심볼 40px(모바일34px)·최소44px 클릭 영역으로 표시한다. 작은 화면의 예전 span 숨김 규칙도 심볼 래퍼를 숨기지 않도록 조정한다. 계정별 홈 링크는 유지한다.

THE PROBLEM의 제목/목록은 grid 시작선 정렬과48~96px 상단 간격으로 맞춘다. 이 섹션 제목 크기는48~96px로 조정하고 tablet 한 열 배치의 여백도 별도로 맞춘다. 다른 소개 섹션의 제목 규칙과 스크롤 효과는 유지한다.


웹 소개 스크롤 등장 시간은 2026-10-10 사용자 요청으로 제목/메타1150ms(기존850ms), 문단/목록 항목1000ms(기존700ms)로 각각300ms 늘렸다. 위치·등장 순서·제목 지연100ms·동작 줄이기 규칙은 유지한다. 값은 design/tokens의 web.scrollRevealMotion에 기록한다.


### 웹 문의 QA 보완 — 2026-10-11

담당자 완료 문의는 서버 response_items를 읽기 전용으로 렌더한다. 웹 사용자 취소는 Demo/Project Repository의 공통 cancel_demo_inquiry 호출로 연결하며 본인 queued·TTL 조건을 서버가 검증한다. 수신과 취소가 경합하면 서버 상태를 다시 읽고 실패를 표시한다. 문의함에도 response_expires_at을 렌더한다. 사진 목록 요청/본문과 이미지 각각10초 제한·재시도를 제공하며 이전 제품의 늦은 결과를 폐기한다. [회귀·실제 재검사](../../reports/LIVE_UI_QA_FIXES_2026-10-11.md).
