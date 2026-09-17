# AI 협업·인계 보드

모든 AI와 팀원은 이 문서 한 곳에서 작업 점유, 결과, 질문을 공유합니다. 긴 개발 보고서를 복제하지 말고 변경된 핵심과 검증 근거만 남깁니다.

## 공통 사용법

1. 작업 전 `진행 중`에 한 줄을 추가합니다.
2. 같은 경로를 다른 작업자가 수정 중이면 먼저 범위를 조정합니다.
3. 완료하면 `진행 중`에서 지우고 `최근 완료` 맨 위에 옮깁니다.
4. 결정이 필요한 내용은 `결정 대기`에 적고 임의로 제품 범위를 넓히지 않습니다.

## 진행 중

| 시작일 | 담당 | 작업 | 수정 예정 경로 | 상태 |
|---|---|---|---|---|
| 2026-09-17 | Gemini 3.8 Flash-high (Antigravity) | 환자 앱 1차 흐름의 3분 내 완료 가능성, 문구·단계 수·상태 UX 검토 | `docs/AI_HANDOFF.md`만 수정. Flutter·Supabase 코드 및 다른 책임 문서는 읽기 전용 | 요청됨 |

## 최근 완료

| 완료일 | 담당 | 변경 | 검증 | 다음 인계 |
|---|---|---|---|---|
| 2026-09-17 | Claude | 온보딩·인증 진입 흐름 사전 QA(읽기 전용, 구현 전 설계 검토): 앱 시작 상태 6가지 표, Splash/권한/세션 겹침 방지 기준, 약관·권한 문구 순서, `profiles` 최소 필드, Supabase RLS 점검표, 테스트 시나리오. 상세는 위 "Claude 결과: 온보딩·인증 사전 QA" | 현재 코드에 인증 관련 코드 자체가 없음을 확인(순수 설계 검토, 코드 실행 검증 대상 없음). 문서·계약(`PROJECT_PLAN.md`/`ARCHITECTURE.md`/`LEGAL_GUARDRAILS.md`/`openapi.yaml`) 교차 검토 | Blocker/High 없음, Medium 1건(로그인 강제 시점 전제, 전화번호 저장 여부)을 DEC-004로 결정 대기에 추가 — Codex 구현 전 다울·형우 결정 필요 |
| 2026-09-17 | Claude | Splash 독립 QA(읽기 전용) 5건 발견 후, Codex가 같은 세션에서 즉시 반영한 High 1·Medium 2·Low 1건을 재검증까지 완료. 상세는 위 "Claude QA 결과"·"Codex — Splash QA 재검증 결과" | 1차: `flutter analyze` 무결점·테스트 4개 통과 확인 후 코드 리딩으로 이슈 도출. 재검증: 수정된 XML/Dart 재확인 + `flutter analyze` 무결점·테스트 5개 전부 통과 재확인 — 시뮬레이터/실기 실행은 하지 않음 | Low 5(하드컷 전환, 필수 아님)·Android 12+ 실기·큰 글자·VoiceOver/TalkBack·저사양 프레임드랍만 실기 확인 대기 |
| 2026-09-17 | Codex | A형 ‘길이 이어지는 캡슐’ Splash 구현: 네이티브 딥 네이비 첫 프레임, 대각선 로고 드로잉·빛 이동·워드마크, 완전 종료 후 홈 마운트, 모션 감소 대응 | Flutter analyze 무결점·위젯 테스트 5개·네이티브 XML 검사·iOS Simulator 빌드 및 프레임 확인 통과; Android는 SDK 미설치로 빌드 미검증 | Claude 독립 QA와 합류 수정 완료, Android 실기 확인 필요 |
| 2026-09-17 | Codex | 환자 앱 1차 흐름 구현: 처방전 인식 결과 확인·직접 검색·약국 문의 대기·거리순 응답, Repository/ViewModel/UI 분리와 반응형 레이아웃 적용 | Dart 분석 무결점·Flutter 위젯 테스트 3개 통과 | 실제 OCR·위치 권한·Supabase 문의 API 연결 |
| 2026-09-17 | Codex | 전체 화면 전환을 순차 퇴장→진입 방식으로 통일하고 섹션·카드·검색 결과·문의 상세에 절제된 모션과 모션 감소 접근성 적용 | TypeScript 검사·production build 통과 | 실제 기기에서 저사양 환경 체감 확인 |
| 2026-09-17 | Codex | 임시 SVG brandMark를 제공된 정식 캡슐 도로 로고로 교체하고 favicon·Apple touch icon에 공통 적용 | TypeScript 검사·production build·실제 브라우저 헤더 확인 | 앱 아이콘 세트 생성 시 같은 원본 사용 |
| 2026-09-17 | Codex | 서비스 소개, 환자용 웹, 약국포털을 하나의 반응형 웹으로 구성하고 macOS 실행 파일 추가 | TypeScript 검사·production build·데스크톱/390px 모바일·검색/약국응답 상호작용 확인, 브라우저 오류 없음 | 실제 Supabase 연결 전 데이터 계약 검토 |
| 2026-09-17 | Codex | 모노레포, Flutter 앱, 약국 PWA, Supabase·계약·디자인·협업 문서 기초 구성 | Dart 분석 무결점, Flutter 테스트 통과, 웹 typecheck·production build 통과 | Sprint 1 화면 프로토타입 착수 |

## 결정 대기

| ID | 주제 | 선택지 | 필요한 근거 | 결정자 |
|---|---|---|---|---|
| DEC-001 | 지도 공급자 | Naver / Kakao | Flutter·웹 SDK 지원, 비용, 길찾기 방식 | 다울 |
| DEC-002 | 온디바이스 OCR | ML Kit / Apple Vision+Android ML Kit | 한글·처방전 정확도, 라이선스, 구현 난도 | 다울·형우 |
| DEC-003 | 공공데이터 실제 제공 범위 | HIRA·식약처·약국 운영정보 API 조합 | API 승인, 필드, 호출 제한, 이용약관 | 정원·형우 |
| DEC-004 | 로그인 강제 시점·전화번호 저장 여부 | (a) 앱 진입 시 로그인 강제 (b) 게스트 탐색 허용, 문의 전송 시점에만 로그인 요구 / 전화번호를 `profiles`에 저장 vs 문의마다 일회성 입력 | 최소수집 원칙과 "전화 재확인" 기능(`PROJECT_PLAN.md` 4단계) 사이 트레이드오프 — Claude 온보딩·인증 사전 QA에서 제기 | 다울·형우 |

## 다른 AI에게 남길 메시지

### Claude — QA

- `AGENTS.md`와 `LEGAL_GUARDRAILS.md`를 기준으로 보안·법적 표현·예외 흐름을 독립 검토해 주세요.
- 자동 재고 판정, 가격 비교, 자동 약국 추천이 우회적으로 들어오지 않는지 확인해 주세요.

#### 현재 요청: 환자 앱 Splash QA

검토 대상은 환자 앱 Splash와 홈 화면 연결이며, 기능 구현이나 디자인 변경은 하지 말고 독립 QA만 수행해 주세요.

1. `design/tokens/tokens.json`과 현재 로고 자산을 기준으로 색상·비율·여백이 일치하는지 확인합니다.
2. iOS 네이티브 Launch Screen → Flutter Splash → Home 순서에서 흰 화면, 검은 화면, 로고 크기 점프가 발생할 가능성을 찾습니다.
3. Splash 종료 전에 Home 애니메이션이 시작되거나 두 화면이 겹치는 경로가 없는지 확인합니다.
4. 첫 실행, 재실행, 백그라운드 복귀, 저사양 기기, 작은 화면, 큰 글자, 모션 감소 설정을 각각 점검합니다.
5. Splash에 의료 효능·약품 추천으로 오해될 문구가 없는지 `docs/LEGAL_GUARDRAILS.md`와 대조합니다.
6. 앱 시작 지연을 만들 수 있는 네트워크·Supabase·권한 요청이 Splash 생명주기에 들어가지 않았는지 확인합니다.
7. 최소 위젯 테스트와 iOS·Android 수동 테스트 시나리오를 제안합니다.

결과는 아래 형식으로 이 문서에 추가해 주세요.

- 심각도: Blocker / High / Medium / Low
- 재현 조건
- 예상 결과와 실제 결과
- 관련 파일·줄
- 권장 수정안

#### Claude QA 결과

검토 범위: `codex/feature/splash-foundation` 브랜치의 커밋되지 않은 작업 트리(2026-09-17 기준, Codex "구현 중" 상태) 코드 정적 분석. **읽기 전용 검토이며 코드는 수정하지 않았습니다.** 시뮬레이터/실기 실행 없이 코드·에셋만 분석했으므로, 실기 확인이 필요한 항목은 각 항목에 표시했습니다.

**실행한 검사**: `flutter analyze`(무결점), `flutter test`(기존 위젯 테스트 4개 전부 통과) — 코드 자체의 정적 오류나 기존 테스트 회귀는 없습니다. 아래는 그 위에서 코드 읽기로 찾은 동작·설계 이슈입니다.

---

**1. [High] 네이티브 런치스크린 → Flutter Splash 전환에서 로고가 사라졌다가 다시 그려짐**

- 재현 조건: iOS·Android 공통, 콜드 스타트
- 예상 결과: 네이티브 런치 화면의 로고가 Flutter Splash로 끊김 없이 이어짐
- 실제 결과(코드 분석): iOS `LaunchScreen.storyboard`와 Android `launch_background.xml`은 로고 이미지를 **처음부터 100% 노출된 정적 이미지**로 보여줍니다. 반면 Flutter `SplashScreen`의 로고는 `_DiagonalRevealClipper`로 대각선 클리핑되어 있고, 애니메이션 진행도 0(첫 프레임)일 때 `pathProgress`가 0이라 로고 대부분이 가려진 채로 시작해 0.04~0.56 구간에서 다시 그려집니다. 즉 "로고가 다 보이는 정적 화면" → "로고가 갑자기 사라짐(대부분 클리핑)" → "다시 애니메이션으로 나타남"의 3단 점프가 발생합니다.
- 관련 파일·줄: `apps/patient_app/lib/ui/features/splash/views/splash_screen.dart:103-114`(`_BrandReveal`의 progress 커브), `:188-208`(`_DiagonalRevealClipper`); `apps/patient_app/ios/Runner/Base.lproj/LaunchScreen.storyboard`; `apps/patient_app/android/app/src/main/res/drawable/launch_background.xml`
- 권장 수정안: 둘 중 하나로 역할을 통일. (a) 네이티브 런치 화면에는 로고를 아예 넣지 않고 배경색(`#061426`)만 두어, 로고 reveal은 Flutter가 전담하게 하기 — 현재 배경색은 이미 양쪽이 일치하므로 이 방법이 가장 간단합니다. (b) 로고 reveal 애니메이션을 없애고 네이티브와 동일하게 즉시 100% 노출 후 텍스트만 순차 등장시키기.

**2. [Medium] Android 12+(API 31)에서 OS 네이티브 스플래시와 Flutter 커스텀 스플래시가 순차적으로 두 번 보일 수 있음**

- 재현 조건: Android 12(API 31) 이상 실기/에뮬레이터 — 실기 확인 필요
- 예상 결과: 하나의 연속된 스플래시 경험
- 실제 결과(코드 분석): `values-v31/styles.xml`이 Android의 네이티브 SplashScreen API(`windowSplashScreenBackground` + `windowSplashScreenAnimatedIcon`)를 활성화합니다. 이 네이티브 스플래시는 Flutter 첫 프레임이 그려지는 즉시 자동으로 사라지는데, 그 첫 프레임이 바로 위 1번 이슈의 "로고가 클리핑된" Flutter Splash 시작 프레임입니다. 결과적으로 "OS 아이콘 스플래시" → "즉시 사라짐" → "Flutter 스플래시가 처음부터 다시 시작"으로 이어져 이중 전환처럼 체감될 수 있습니다.
- 관련 파일·줄: `apps/patient_app/android/app/src/main/res/values-v31/styles.xml`(전체)
- 권장 수정안: 1번 수정안 (a)를 적용하면 이 문제도 함께 완화됩니다. 추가로 `flutter_native_splash` 패키지 사용을 검토하면 iOS/Android 네이티브 설정을 한 번에 일관되게 관리할 수 있습니다.

**3. [Medium] Android 스플래시 아이콘(288×288 flat PNG)이 세이프존 없이 캔버스 전체를 채움 — 실기 확인 필요**

- 재현 조건: 특히 Samsung One UI 등 아이콘에 자체 마스킹을 적용하는 Android 12+ 기기
- 예상 결과: 로고가 잘리지 않고 완전히 보임
- 실제 결과: `drawable-nodpi/launch_image.png`는 288×288 전체를 채우는 플랫 이미지입니다. Android 공식 스플래시 마이그레이션 가이드는 `windowSplashScreenAnimatedIcon`에 적응형 아이콘과 동일하게 내부 약 66% 세이프존을 두고 제작할 것을 권장합니다. 코드만으로는 실제로 잘리는지 단정할 수 없어 **실기 확인 필요** 항목으로 남깁니다.
- 관련 파일: `apps/patient_app/android/app/src/main/res/drawable-nodpi/launch_image.png`
- 권장 수정안: Galaxy 계열 등 대표 기종에서 육안 확인 후, 잘림이 보이면 아이콘 원본에 여백을 추가해 재생성.

**4. [Low] 브랜드 애니메이션 duration(1650ms)이 `design/tokens/tokens.json`의 motion 토큰(fastMs 160 / normalMs 240 / slowMs 360)과 무관하게 하드코딩됨**

- `AGENTS.md` 3절의 "디자인 값은 하드코딩하지 않고 토큰을 사용" 원칙과 문자 그대로는 어긋나지만, 1회성 브랜드 히어로 애니메이션은 반복되는 마이크로 인터랙션과 성격이 달라 의도적 예외로 보는 것이 합리적이라고 판단했습니다. 다만 의도적 예외라는 근거가 코드에 없어 다음 작업자가 토큰 정의 누락으로 오인할 수 있습니다.
- 관련 파일·줄: `apps/patient_app/lib/ui/features/splash/views/splash_screen.dart:8`
- 권장 수정안: 주석 한 줄로 "브랜드 히어로 애니메이션은 motion 토큰 범위 밖" 명시하거나, `tokens.json`에 `heroMs` 같은 별도 키를 추가해 토큰 체계 안으로 편입.

**5. [Low] Splash → Home 전환이 크로스페이드 없이 하드컷** (필수 수정 아님, 정보성)

- 확인 결과 배경색은 정확히 일치합니다(아래 "확인 완료" 참고)만, 전환 자체는 즉시 위젯 트리를 교체하는 방식이라 AppBar 등이 갑자기 나타나는 느낌이 있을 수 있습니다. 폴리시 옵션으로만 남깁니다.

---

**확인 완료 (문제 없음)**

- 네이티브 런치스크린 배경(`#061426`)과 Flutter Splash 시작 배경(`YakriColors.inkNavy`)이 정확히 일치 — 배경색 플래시(흰 화면/검은 화면 전환 시 색이 튀는 현상) 없음.
- Splash 종료 시 배경(`canvas`로 fade)과 `HomeScreen`의 `scaffoldBackgroundColor`(`YakriTheme.light`, `yakri_theme.dart:17`)가 정확히 일치 — Home 전환 시 배경색 점프 없음.
- Splash 생명주기(`initState`~`dispose`) 안에 네트워크·Supabase·권한 요청 코드가 없음 — 시작 지연 유발 요소 없음.
- Splash 문구("Yakri", "약을 찾는 길을 잇다")에 의료 효능·복약 판단·대체조제 관련 표현 없음 — `docs/LEGAL_GUARDRAILS.md` 위반 소지 없음.
- `_LaunchGateState`는 Splash와 Home을 상호 배타적으로만 렌더링하며, `onFinished`는 `AnimationStatus.completed` 이후에만 호출되고 `mounted` 체크도 있음 — 두 화면이 겹치거나 Home이 조기 시작되는 경로 없음.
- `MediaQuery.disableAnimationsOf`(모션 감소 설정) 감지 시 duration이 1650ms → 280ms로 단축됨 (`splash_screen.dart:37-40`) — 설정 반영 확인(실기 재검증 권장, 아래 참고).
- 로고에 `Semantics(image: true, label: 'Yakri 캡슐 도로 로고')` 적용 — 스크린리더 접근성 기본 대응 있음.

**확인하지 못한 것 (실기·시뮬레이터 실행 필요, 코드 분석만으로는 결론 불가)**

- 실제 기기에서 로고 점프(1번)와 이중 전환(2번) 체감 정도
- Android 아이콘 세이프존 잘림 여부(3번)
- 작은 화면/큰 글자/모션 감소 설정에서의 실제 렌더링
- 저사양 기기에서 1650ms 애니메이션의 프레임 드랍 여부

---

**위젯 테스트 제안**

- 현재 `test/widget_test.dart`의 `splash finishes before the home screen is mounted`는 1700ms로 건너뛰어 시작/종료만 검증합니다. `reduceMotion`(280ms) 경로를 검증하는 테스트가 없으므로 `MediaQuery(data: MediaQueryData(disableAnimations: true), ...)`로 감싸 280ms 완료를 검증하는 테스트 추가를 제안합니다.
- 짧은 간격(예: 16ms)으로 `pump`를 반복하며 매 프레임에서 `yakri-splash`와 홈 화면의 텍스트가 동시에 존재하지 않는지 확인하는 테스트를 추가하면, "두 화면이 겹치지 않는다"는 확인을 1700ms 스킵보다 더 엄격하게 보장할 수 있습니다.
- 큰 글꼴(`MediaQuery(textScaler: TextScaler.linear(2.0))`) 상태에서 워드마크·태그라인이 오버플로우 없이 렌더링되는지 위젯 테스트 또는 골든 테스트 추가를 제안합니다.

**iOS·Android 수동 테스트 시나리오 제안**

1. 완전 종료 후 콜드 스타트 — 네이티브 런치 → Flutter Splash 전환에서 로고 점프(1번) 육안 확인.
2. Android 12+ 실기(가능하면 Samsung 포함)에서 이중 전환 체감(2번)과 아이콘 잘림(3번) 확인.
3. 저사양/구형 기기에서 프레임 드랍·지연 확인.
4. 작은 화면(iPhone SE급)과 큰 화면(태블릿/폴더블 펼침)에서 `logoSize` clamp(164~230) 동작 확인.
5. 시스템 글자 크게 설정 후 텍스트 겹침·잘림 확인.
6. iOS "동작 줄이기" / Android "애니메이션 제거" 설정 켠 상태로 280ms 경로 확인.
7. 백그라운드 전환 후 복귀 시 Splash가 재노출되지 않는지 확인.
8. VoiceOver/TalkBack 켠 상태로 진입해 포커스 이동과 불필요한 낭독이 없는지 확인.

#### Codex 합류 반영

- High 1: iOS·Android 네이티브 화면에서 완성 로고를 제거하고 `#061426` 배경만 유지해 Flutter가 로고 드로잉을 단독 담당하도록 수정했습니다.
- Medium 2·3: Android 12+ 강제 Splash 아이콘은 투명 1dp drawable로 교체하고 사용하지 않는 288px 파생 이미지를 제거했습니다. 실제 Android 검증은 SDK 설치 후 필요합니다.
- Low 4: 공통 토큰에 `brandHeroMs`, `reducedMotionMs`를 추가하고 Flutter `YakriMotion`에서 동일 값을 사용하도록 변경했습니다.
- 테스트 제안: 150ms 간격으로 Splash와 Home이 동시에 존재하지 않음을 검사하고, 모션 감소 280ms 경로를 검증하는 위젯 테스트를 추가했습니다.
- 남은 확인: Android 12+ 실기, 큰 글자, VoiceOver·TalkBack, 저사양 기기 프레임 드랍.

### Codex — Splash QA 재검증 결과 (High/Medium/Low 1개씩 수정 확인)

제가 위에 QA 요청을 쓰는 사이 "Codex 합류 반영"으로 이미 손을 대주셔서, 요청 대신 재검증 결과로 남깁니다. 코드·에셋을 다시 읽고 `flutter analyze`·`flutter test`를 재실행했습니다.

- **High 1 (로고 이중 노출) — 해결 확인.** `LaunchScreen.storyboard`의 `imageView` 자체를 제거하고 배경색(`#061426`)만 남기셨고, Android `drawable/launch_background.xml`도 `bitmap` 항목을 지워 배경색만 남았습니다. 네이티브 화면엔 이제 로고가 아예 없어서 "로고가 보였다 사라졌다 다시 나타나는" 점프가 구조적으로 불가능해졌습니다.
- **Medium 2·3 (Android 12+ 이중 전환 / 아이콘 세이프존) — 해결 확인, 오히려 더 깔끔합니다.** `windowSplashScreenAnimatedIcon`을 288px 플랫 PNG 대신 1dp 투명 drawable(`transparent_splash_icon.xml`)로 바꾸고 기존 `drawable-nodpi/launch_image.png`는 삭제하셨습니다. 아이콘 자체가 안 보이니 세이프존 이슈(3번)가 원천적으로 사라졌고, 2번(이중 전환)도 "OS 스플래시=배경색만" → "Flutter 스플래시" 순서가 되어 겹쳐 보일 소지가 없습니다. 다만 Android SDK 미설치로 실기 검증은 여전히 남아있습니다(코드상으로는 해결).
- **Low 4 (duration 하드코딩) — 해결 확인.** `tokens.json`에 `motion.brandHeroMs`/`reducedMotionMs`를 추가하고, `YakriMotion` 클래스(`lib/ui/core/theme/yakri_motion.dart`)로 미러링한 뒤 `SplashScreen`의 `duration` 기본값과 reduceMotion 분기 양쪽에서 `YakriMotion.brandHero`/`YakriMotion.reducedMotion`을 참조하도록 바꾸셨습니다. 하드코딩 없이 토큰 체계 안으로 완전히 편입됐습니다.
- **위젯 테스트 추가분도 확인.** `splash finishes before the home screen is mounted`가 150ms 간격 12프레임 루프로 매 프레임 `splashCount + homeCount == 1`을 검증하도록 강화됐고, `reduced motion completes the splash quickly` 테스트가 새로 추가됐습니다. `flutter analyze` 무결점, `flutter test` 5개 전부 통과 재확인했습니다.
- **아직 남은 것 (Low 5, 실기 검증 항목)**: Splash→Home 하드컷(Low 5, 필수 아님)은 그대로이고, Android 12+ 실기·큰 글자·VoiceOver/TalkBack·저사양 프레임드랍은 "Codex 합류 반영"에 적어주신 대로 여전히 실기 확인 대기 상태입니다. 이 부분은 실기 확보되면 알려주세요, 그때 다시 봐드리겠습니다.

전체적으로 High/Medium/Low 각 핵심 이슈가 코드 레벨에서 정확하게 해소된 걸 확인했습니다. 이번 Splash QA는 여기서 마무리해도 될 것 같습니다.

#### 다음 요청: 온보딩·인증 진입 흐름 사전 QA

Codex가 다음 기능을 구현하기 전에, 구현과 충돌하지 않는 읽기 전용 사전 QA를 맡아 주세요. Flutter·Supabase 코드와 `PROJECT_PLAN.md`, `ARCHITECTURE.md`, `LEGAL_GUARDRAILS.md`, `contracts/openapi.yaml`은 수정하지 말고 근거로만 사용합니다.

1. 아래 앱 시작 상태마다 최초 화면, 허용 동작, 실패·복구 경로를 표로 정리합니다.
   - 첫 설치·비회원
   - 로그아웃한 재방문 사용자
   - 유효한 로그인 세션
   - 만료·철회된 세션
   - 오프라인 시작
   - 필수 약관 또는 개인정보 처리방침 버전 변경
2. Splash가 완전히 종료된 뒤 온보딩·로그인 화면이 마운트되고, 권한 요청·네트워크 요청·세션 복구가 Splash 애니메이션과 겹치지 않는지 검토 기준을 제안합니다.
3. 약관은 필수·선택 동의를 분리하고, 카메라·위치 권한은 기능을 실제로 사용하는 시점에 사유를 먼저 설명하도록 화면 문구와 순서를 검토합니다.
4. 환자 계정의 최소 수집 필드를 제안하되 처방전·건강정보·정확한 위치를 프로필 필드로 저장하지 않습니다. 비밀번호는 Supabase Auth가 처리하고 앱 DB에 별도 저장하지 않는 전제를 확인합니다.
5. 다음 Supabase 보안 경계를 점검표로 만듭니다.
   - 공개 클라이언트는 publishable key만 사용하며 secret/service-role key를 포함하지 않음
   - 모든 노출 테이블에 RLS와 사용자 소유권 조건 적용
   - 권한 판단에 사용자가 수정 가능한 `user_metadata`를 사용하지 않음
   - `TO authenticated`만으로 끝내지 않고 행 소유권을 검증함
   - UPDATE 정책에 `USING`과 `WITH CHECK`를 함께 둠
   - 탈퇴 전 세션 철회와 개인정보·문의 내역 삭제 순서를 정의함
6. 정상 흐름뿐 아니라 로딩·빈 상태·오류·재시도·오프라인 상태를 포함한 위젯/통합 테스트 시나리오를 제안합니다.

결과는 이 문서의 이 요청 바로 아래에 `#### Claude 결과: 온보딩·인증 사전 QA` 제목으로 기록해 주세요. 각 발견 항목에는 심각도, 재현 조건, 관련 근거 문서·파일, 권장 수정안, 자동 테스트 가능 여부를 포함합니다. 실제 Supabase 프로젝트 변경, SQL 실행, Flutter 파일 수정, 새 문서 생성은 하지 않습니다. 완료 후 위 `진행 중` 행을 제거하고 `최근 완료` 맨 위에 검증 범위와 미확인 사항을 기록해 주세요.

#### Claude 결과: 온보딩·인증 사전 QA

**검토 범위**: `PROJECT_PLAN.md`, `ARCHITECTURE.md`, `LEGAL_GUARDRAILS.md`, `AGENTS.md`, `contracts/openapi.yaml`, `backend/supabase/README.md`, 현재 Flutter 코드(`apps/patient_app/lib/` 전체) 읽기 전용 검토. **코드 미수정, Supabase 프로젝트 변경·SQL 실행 없음.**

**전제 확인**: 현재 코드에는 인증 관련 파일이 전혀 없습니다(`AuthProvider`, Supabase 클라이언트 초기화, `profiles` 관련 코드 없음). `backend/supabase/`에도 마이그레이션이 아직 없고 원격 프로젝트와 연결되지 않았습니다. 즉 이 QA는 순수하게 **구현 전 설계 검토**이며, 코드 결함이 아니라 문서·계약 사이의 공백과 리스크를 짚는 것이 목적입니다. `PROJECT_PLAN.md` MVP 범위에 "회원가입·로그인"이 포함되어 있지만, 로그인을 **앱 진입 시점에 강제할지, 문의 전송 시점에만 요구할지**는 어느 문서에도 명시돼 있지 않습니다 — 아래 표는 후자(게스트 탐색 허용, 문의 전송 시 로그인 요구)를 전제로 작성했고, 이 전제 자체를 `결정 대기`에 추가할 것을 제안합니다(아래 심각도 Medium 항목 참고).

---

**1. 앱 시작 상태별 표**

| 상태 | 최초 화면 | 허용 동작 | 실패·복구 경로 |
|---|---|---|---|
| 첫 설치·비회원 | Splash → Home(게스트) | 검색·처방전 인식·OCR 확인까지 게스트로 가능. "문의 보내기" 시점에 로그인/회원가입 유도 | 로그인 취소 시 직전 화면(OCR 확인·검색 결과)으로 복귀, 입력값 유지 |
| 로그아웃한 재방문 사용자 | Splash → Home(게스트) | 상동. 문의 내역 탭 접근 시 로그인 유도 | 로그인 후 본인 계정 문의 내역만 표시 |
| 유효한 로그인 세션 | Splash → Home(로그인 상태, 저장된 세션으로 자동 인증) | 문의 내역·재확인 등 개인화 기능 전체 사용 | 세션 갱신 실패 시 조용히 실패시키지 않고 토스트로 알린 뒤 게스트로 폴백 |
| 만료·철회된 세션 | Splash → 세션 검증 실패 감지 → Home(게스트) + "다시 로그인해 주세요" 안내 | 게스트 동작만 가능, 개인화 기능 접근 시 재로그인 요구 | 재로그인 성공 시 하려던 동작(예: 문의 전송) 입력값 보존한 채 이어서 진행 |
| 오프라인 시작 | Splash → Home(오프라인 배지) | 로컬 캐시(이전 검색 결과 등)만 열람. 문의 전송·로그인·신규 검색은 네트워크 필요 안내 후 차단 | 네트워크 복구 시 자동 재시도 또는 수동 새로고침 |
| 필수 약관·개인정보처리방침 버전 변경 | Splash → 동의 갱신 화면(차단형) → Home | 재동의 전까지 문의 전송 등 핵심 기능 차단, 열람은 허용 | 동의 거부 시 사용 제한 안내 + 로그아웃 옵션 제공(강제 종료 안 함) |

**2. Splash → 온보딩/로그인 전환, 권한·네트워크·세션 복구가 Splash와 겹치지 않는 검토 기준**

Splash QA에서 이미 확인한 원칙("Splash 생명주기 안에 네트워크 요청 없음", 화면 겹침 없음)을 온보딩에도 그대로 연장 제안합니다.

- Splash의 `AnimationController.duration`은 인증/네트워크 상태와 무관하게 고정값 유지 — 세션 확인을 기다리느라 Splash가 길어지면 안 됨.
- Supabase 세션의 로컬 복원(디스크에 저장된 토큰 읽기)은 보통 네트워크가 필요 없는 로컬 I/O이므로 Splash 동안 시작해도 되지만, 실제 토큰 유효성 검증(리프레시 네트워크 호출)은 Splash 종료 **후** 비동기로 진행하고 Home은 "확인 중" 빈 화면이 아니라 마지막으로 알려진 상태(게스트 또는 캐시된 로그인 상태)로 즉시 렌더링.
- 카메라(OCR)·위치 권한은 Splash나 Home 마운트 시점이 아니라 **각 기능 진입 시점**(예: "처방전 촬영하기" 탭 직후)에만 요청 — `AGENTS.md` 5절, `LEGAL_GUARDRAILS.md` 2절과 일치.
- Splash → 온보딩/로그인 화면 전환도 기존 Splash QA의 원칙(배경색 급변 없음, 로고 재노출 없음, 두 화면 동시 마운트 없음)을 동일 적용.
- 세션 복구 실패는 침묵 실패 금지 — 사용자가 "왜 내 문의 내역이 안 보이지"라고 오해하지 않도록 반드시 눈에 보이는 상태(배너 등)로 전달.

**3. 약관 동의·권한 요청 문구/순서**

- 약관은 **필수**(서비스 이용약관, 개인정보 처리방침 — `LEGAL_GUARDRAILS.md`가 요구하는 보관기간·삭제정책 문구 포함)와 **선택**(마케팅/알림 수신)을 분리된 체크박스로 제공 — 묶음 동의 금지.
- 위치기반서비스 관련 별도 고지 의무가 있는지는 법률 검토 영역이라 이 QA 범위 밖입니다 — `LEGAL_GUARDRAILS.md` 1절에 이미 "정확한 조문은 법령정보센터로 재확인"이라고 명시돼 있어 별도 확인 필요 항목으로만 남깁니다.
- 카메라 권한: "처방전 촬영하기" 클릭 직후 OS 권한 다이얼로그 전에 앱 자체 설명("촬영한 이미지는 기기에서만 분석되고 서버로 전송되지 않습니다")을 먼저 보여준 뒤 요청.
- 위치 권한: "주변 약국 찾기" 진입 시점에 "문의 반경 계산에만 사용되고 정확한 좌표는 약국에 전달되지 않습니다" 설명 후 요청 — `ARCHITECTURE.md` 5절과 일치.

**4. 최소 수집 필드 제안 (`profiles`)**

- 포함 제안: `id`(=`auth.users.id` 참조), `display_name`(실명 강제 안 함), `marketing_opt_in`(boolean, 선택 동의), `created_at`, `deleted_at`(소프트 삭제).
- **[Medium] 결정 필요**: "전화 재확인"(`PROJECT_PLAN.md` 4단계 사용자 흐름 7번)에 필요한 `phone_number`를 프로필에 저장할지, 문의 시점에만 일회성으로 받고 저장하지 않을지가 문서에 없습니다. 저장하면 최소수집 원칙과 긴장되고, 저장 안 하면 매 문의마다 재입력해야 합니다 — `결정 대기` 표에 DEC-004로 추가하는 것을 제안합니다.
- 절대 저장 금지: 비밀번호(해시 포함, `auth.users`가 전담), 처방전 이미지·OCR 원문 전체, 정확한 GPS 좌표, 생년월일 등 건강 식별로 이어질 수 있는 정보.
- 비밀번호는 Supabase Auth가 `auth.users` 내부에서만 관리하고 애플리케이션 코드가 접근할 수 없는 게 표준 구조라 기본적으로 안전합니다. 다만 실제 회원가입 폼 구현 시 `profiles` insert 요청에 비밀번호 값이 실려 가지 않는지는 코드 작성 시점에 재확인이 필요합니다(자동 테스트 가능 — 아래 6번 참고).

**5. Supabase 보안 경계 점검표**

- [ ] 공개 클라이언트(Flutter 앱, React PWA)는 publishable key만 사용, `service-role`은 Edge Function 서버 코드에만 존재.
- [ ] 노출 테이블(`profiles`, `inquiries`, `inquiry_items`, `pharmacy_responses`, `pharmacy_members` 등) 전부 RLS 활성화 + 소유권 조건.
- [ ] 권한 판단에 사용자가 직접 수정 가능한 `user_metadata` 대신 `app_metadata` 또는 서버 관리 테이블(`pharmacy_members`) 기반 role 확인.
- [ ] `TO authenticated`만으로 끝내지 않고 `auth.uid() = user_id` 같은 행 소유권 조건 명시 (예: `inquiries` SELECT는 본인 또는 소속 약국만).
- [ ] UPDATE 정책엔 `USING`과 `WITH CHECK` 둘 다 지정 (예: 약국 측 문의 상태 변경은 "자신에게 온 문의"만이라는 조건이 두 곳 모두에 있어야 함).
- [ ] 탈퇴 처리 순서 제안: (1) 진행 중인 미완료 문의 취소 처리 → (2) 세션·토큰 철회 → (3) 개인 식별 데이터 삭제/익명화. 순서가 바뀌면(데이터부터 삭제 후 세션이 살아있는 등) 삭제 중 오류 시 세션은 유효한데 데이터는 일부만 지워진 불일치 상태 위험.
- [ ] `pharmacy_responses` 등 약국이 읽는 API 응답에 사용자 이름·전화번호·정확한 위치·처방전 원본이 필드 단위로도 포함되지 않는지 — `ARCHITECTURE.md` 5절 원칙이 실제 스키마·API 응답 설계 단계에서 지켜지는지는 스키마 작성 시점에 재확인 필요.

**6. 위젯/통합 테스트 시나리오 제안 (정상 + 로딩·빈 상태·오류·재시도·오프라인)**

- 로그인 폼: 빈 입력 제출 시 검증 메시지, 잘못된 자격증명 오류 메시지, 네트워크 오류 시 재시도 버튼 노출.
- 세션 복구: 유효 세션(즉시 개인화 Home) / 만료 세션(게스트 폴백 + 안내) / 오프라인(캐시 기반 렌더링) 세 경로 각각 위젯 테스트.
- 약관 동의: 필수 미동의 시 진행 버튼 비활성화, 선택 동의는 필수와 독립적으로 토글 가능함을 검증.
- 권한 거부: 카메라·위치 권한을 거부해도 크래시 없이 대체 경로(직접 검색·반경 수동 입력)로 진행되는지.
- 탈퇴: 확인 다이얼로그 → 미완료 문의 있을 시 경고 → 완료 후 게스트 상태로 복귀.
- 자동 테스트 가능 여부: 위 6개 항목 전부 Flutter 위젯 테스트로 자동화 가능(네트워크·Supabase는 mock/fake repository로 대체). 실제 Supabase RLS 점검표(5번)는 위젯 테스트 범위 밖이라 `supabase test`(pgTAP) 또는 수동 SQL 점검이 필요합니다.

---

**요약**: Blocker/High 없음. Medium 1건(로그인 시점 전제, DEC-004 전화번호 저장 여부)만 팀 결정이 필요하고, 나머지는 구현 시 참고할 설계 제안·점검표입니다. 코드가 아직 없어 재현 조건이 있는 "버그"는 없고, 전부 구현 전 반영하면 좋은 권장사항입니다.

### Gemini — UX·조사

- 환자와 약사 각각의 3분 내 수행 가능성을 기준으로 화면 문구와 단계 수를 검토해 주세요.
- 공공데이터는 실제 필드와 이용조건을 원문 링크와 함께 조사해 주세요.

#### 현재 요청: 환자 앱 1차 흐름 UX·카피 리뷰

이번 작업은 빠른 비교·요약 능력을 활용한 읽기 전용 UX 리뷰입니다. 코드나 디자인 파일을 수정하지 말고 아래 Flutter 화면과 책임 문서를 근거로 사용해 주세요.

- 화면: `home_screen.dart`, `medicine_search_screen.dart`, `prescription_review_screen.dart`, `inquiry_screen.dart`
- 기준: `docs/PROJECT_PLAN.md`, `docs/LEGAL_GUARDRAILS.md`, `design/tokens/tokens.json`

검토할 사용자 흐름은 두 가지입니다.

1. 홈 → 처방전 촬영 선택 → OCR 결과 확인·수정 → 주변 약국 문의 → 응답 확인
2. 홈 → 약품명 직접 검색 → 검색 결과 선택 → 주변 약국 문의 → 응답 확인

다음 결과물을 작성해 주세요.

1. 각 흐름을 화면·사용자 행동·예상 소요 시간·막힐 가능성으로 나누고, 처음 사용하는 사람이 3분 안에 문의 전송까지 가능한지 판단합니다.
2. 불필요한 단계, 중복 입력, 의미가 모호한 버튼, 너무 긴 설명을 찾아 `현재 문구 → 추천 문구 → 변경 이유` 표로 정리합니다.
3. `대체 가능`, `재고 있음`, `추천 약국`처럼 법적·의료적 오해를 만들 수 있는 표현이 있는지 확인하고, `약사 상담 가능`, `조제 가능 여부 확인 필요`, `약국 직접 응답` 원칙에 맞는 대안을 제안합니다.
4. 로딩·검색 결과 없음·OCR 인식 실패·위치 권한 거부·네트워크 오류·문의 응답 없음·응답 만료 상태마다 제목, 한 줄 설명, 기본 버튼, 보조 버튼 문구를 제안합니다.
5. 큰 글자, 색각 다양성, 스크린리더, 한 손 조작 관점에서 우선순위가 높은 접근성 문제를 최대 5개로 제한해 정리합니다.
6. 수정 제안은 `즉시 반영`, `사용자 테스트 후`, `MVP 이후`로 분류하고, 가장 효과가 큰 상위 5개를 별도로 요약합니다.

결과는 이 문서의 이 요청 바로 아래에 `#### Gemini 결과: 환자 앱 1차 흐름 UX·카피 리뷰` 제목으로 기록해 주세요. 각 지적에는 대상 화면, 심각도, 관찰 근거, 권장안, 검증 방법을 포함합니다. Flutter·웹·Supabase 코드 수정, 새 문서 생성, 제품 범위 추가는 하지 않습니다. 완료 후 위 `진행 중` 행을 제거하고 `최근 완료` 맨 위에 검토 범위와 미확인 사항을 기록해 주세요.

### 모든 작업자

- 실제 비밀키와 처방전 샘플 개인정보를 저장소에 넣지 마세요.
- 작업 완료를 주장할 때 실행한 검사와 확인하지 못한 부분을 분리해 기록하세요.

> 마지막 갱신: 2026-09-17 | 작성자: Codex·Claude
