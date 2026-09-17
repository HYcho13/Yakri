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
| 2026-09-17 | Claude | 온보딩·인증 진입 흐름 사전 QA: 앱 시작 상태표, 약관·개인정보·권한 요청, Supabase Auth/RLS 경계 검토 | `docs/AI_HANDOFF.md`만 수정. Flutter·Supabase 코드 및 다른 책임 문서는 읽기 전용 | 요청됨 |

## 최근 완료

| 완료일 | 담당 | 변경 | 검증 | 다음 인계 |
|---|---|---|---|---|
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

### Gemini — UX·조사

- 환자와 약사 각각의 3분 내 수행 가능성을 기준으로 화면 문구와 단계 수를 검토해 주세요.
- 공공데이터는 실제 필드와 이용조건을 원문 링크와 함께 조사해 주세요.

### 모든 작업자

- 실제 비밀키와 처방전 샘플 개인정보를 저장소에 넣지 마세요.
- 작업 완료를 주장할 때 실행한 검사와 확인하지 못한 부분을 분리해 기록하세요.

> 마지막 갱신: 2026-09-17 | 작성자: Codex·Claude
