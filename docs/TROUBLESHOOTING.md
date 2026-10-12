# Yakri 트러블슈팅·회고 기록

## 2026-10-01 — 웹으로 찾기 진입 후 로그인 정보가 늦게 표시

- 원인: 초기 계정 조회가 서버 `auth.getUser()` 응답을 기다렸고, 인증 상태 이벤트로 이미 사용자를 받았어도 패널 로딩을 종료하지 않았다. 이전 조회 결과가 뒤늦게 최신 상태를 덮어쓸 가능성도 있었다.
- 해결: 화면 표시용 식별 정보는 저장된 세션에서 읽고 인증 이벤트 수신 시 로딩을 종료한다. 이벤트 이후에는 초기 조회 결과를 적용하지 않는다. 회원정보 조회·저장 등 보호된 작업은 서버 사용자 검증을 유지한다.
- 검증: 세션 조회 경로와 지연 초기 조회·로그아웃 경합 테스트 통과. 운영 Chrome에서 `웹으로 찾기` 진입 직후 로그인 이메일을 확인. 실제 네트워크 환경별 지연 시간은 측정하지 않았다.

## 2026-10-01 — 웹 약관 링크가 HTML 소스와 깨진 한글로 표시

- 계정 체크박스 옆 링크가 Supabase 기본 도메인의 `legal` Edge Function HTML을 직접 열었다. 브라우저에서 HTML 소스 및 잘못 해석된 한글이 표시됐다. Supabase [공식 제한](https://supabase.com/docs/guides/functions/limits)에 따르면 커스텀 도메인 없는 GET HTML 응답은 `text/plain`으로 바뀐다. HEAD 조회만으로 브라우저 GET 렌더링을 판단할 수 없다.
- 서버 원문을 `functions/legal/documents.ts`로 분리하고 `?format=json`으로 UTF-8 구조화 문서를 제공한다. 웹은 내부 `#/legal/terms`·`#/legal/privacy` 화면에서 서버 JSON을 받아 React 텍스트로 렌더링한다. 원문/버전을 웹에 복제하거나 HTML을 직접 주입하지 않는다. 동의 조회·저장도 서버 문서 버전을 기준으로 한다.
- 회귀 검증: 서버 한글·버전·문단·목록·CORS·404·405, 웹 원격 데이터/버전 표시·HTML 주입 방지·실패 후 재시도·지연된 이전 응답 무시·잘못된 응답 거부·서버 버전 동의 저장을 테스트. 실제 운영 링크를 Chrome에서 열어 제목·본문 표시를 확인했다. 향후 공개 링크 검증은 상태 코드뿐 아니라 실제 클릭과 문서 렌더링까지 확인한다.

## 2026-10-01 — 실기기 업데이트 후 증상 검색 버튼 누락

> 아래 플래그 복구는 잠정 중단 전의 해결 이력이다. 같은 날 이후 법률 검토를 위해 앱·운영 API 진입을 중단했으므로 현재 재개 절차로 사용하지 않는다. [현재 기준](LEGAL_COMPLIANCE.md)·DEC-006을 따른다.

### 현상과 원인

GreenVision 업데이트 후 라이트·다크 모두 증상 검색 버튼이 사라졌다. `main.dart`는 debug 또는 `ENABLE_SYMPTOM_SEARCH=true`일 때만 해당 Repository를 주입한다. Simulator debug와 실기기 release의 설정 차이였으며, release 빌드 명령에 플래그를 누락한 것이 원인이다.

### 해결과 재발 방지

팀 검증용 release에 플래그를 포함해 재빌드·업데이트 설치 및 실행했다. 공개 출시 기본값과 DEC-006은 유지한다. 반복 설치 시 누락되지 않도록 앱 README에 명령을 기록했다. Simulator 라이트·다크 버튼 표시 확인, 실기기 install/launch 성공. 향후 빌드 검증에는 버전뿐 아니라 활성 기능 설정도 확인한다.

## 2026-09-27 — 비교 페이지 재생 시간은 움직이지만 화면이 검게 표시

### 현상과 근거

사용자 재생 실패 제보 후 확인하니 네 MP4 모두 readyState=4, 영상 크기/길이 정상, 시간 이동에도 오류가 없었다. 그러나 1050ms 완성 프레임에서도 라이트 배경조차 표시되지 않고 검은 화면이 유지됐다. 이전의 로딩·currentTime 검사만으로 시각 재생 정상이라고 판단한 것은 부족했다. 웹뷰의 영상 표시 경로 문제로 추정하되 정확한 디코더/합성기 내부 원인은 확정하지 않았다.

### 해결과 재발 방지

현재 리뷰 HTML 두 곳에서 video를 제거하고 실제 Flutter 렌더 이미지 atlas를 Canvas에 그린다. 하나의 시계로 네 화면을 동기화한다. 영상 코덱·Blob·HTTP Range에 의존하지 않는다. 보관 원본과 앱 코드는 변경하지 않는다. 마지막 프레임은 앱의 페이드로 빈 배경이므로 리뷰에서는 종료 안내와 함께 완성 프레임으로 돌아오게 했다. 재생·정지·감속·탐색/로드 실패 3개 자동검사 통과, 웹뷰 캡처에서 실제 로고와 밝은 배경 표시 확인. 앞으로 미디어 검증은 메타데이터뿐 아니라 시작/중간/완성 화면의 픽셀 표시까지 확인한다. 구조는 ARCHITECTURE Splash 절 참조.

## 2026-09-27 — Splash가 같은 테마처럼 보이고 로고가 갑자기 붙던 문제

### 현상과 원인

v1은 라이트·다크 모두 네이비로 시작한 뒤 마지막에만 배경을 바꿨다. 또한 임시로 그린 선과 완성 PNG의 모양이 달라 서로 겹쳐지는 순간 로고를 위에 붙이는 느낌이 났다. 비유하면 다른 모양의 두 퍼즐을 투명하게 겹쳐 맞춘 셈이다.

### 해결과 검증

테마 canvas를 처음부터 유지하고 글자·리본 색을 역할별로 분리했다. 임시 선→PNG 교체를 없애고 같은 벡터의 폭과 길이를 연속적으로 변화시킨다. 움직이는 양끝은 가늘게, 합류 시점은 완만하게 조절했다. 원본 앱 아이콘은 바꾸지 않았다. 전체 161개 Flutter 테스트, 양쪽 테마 실제 렌더와 Simulator 녹화 확인. 상세 경로·타임라인은 ARCHITECTURE Splash 절.

### 미리보기에서 추가로 발견한 문제와 재발 방지

- WebKit에서 정적 서버의 영상 seekable 범위가 [0,0]이라 시간 막대를 옮겨도 처음으로 돌아갔다. 작은 로컬 MP4를 Blob URL로 전부 로드해 탐색 범위를 확보했다. 다시 확인해 630ms/1050ms 이동 정상. 앞으로 영상 미리보기는 재생 성공뿐 아니라 시간 탐색도 확인한다.
- 프레임 exporter에서 테마를 연속 변경하면 MaterialApp의 기본 테마 보간이 끼어들 수 있었다. 테스트/내보내기에서는 테마 애니메이션 시간을 0으로 고정한다. 앱의 정상 테마 전환 동작은 유지한다.
- 움직임의 완성도는 최종 스틸 한 장으로 판단하지 않는다. 중간 프레임·완성 프레임·실제 속도·감속을 함께 확인한다. 이미지 교체 대신 같은 형태를 사용한다는 회귀 검사를 추가했다.

## 2026-09-26 — 실제 e약은요 연결에서 중복 품목과 검색 건수 제한 발견

### 현상과 원인

서버 인증키 설정 후 두통 검색이 `source_unavailable`로 실패했다. 동일 키로 식약처를 직접 조회하니 정상 응답과 732개 행이 반환됐다. 페이지를 모두 확인한 결과 고유 품목기준코드는 726개였고, 중복 6개는 `itemImage`만 달랐다. 기존 서버는 동일 품목코드가 반복되면 불완전 조회로 거부했다. 또 근육통의 원천 결과 1,282개 행이 초기 1,000개 상한을 넘었다.

### 해결과 검증

표시하는 제품·효능·주의사항·상호작용·부작용·수정일 정보가 같은 동일 품목코드는 중복 제거한다. 해당 정보가 충돌하면 오류를 유지한다. 전체 조회 상한을 2,000개 행·20페이지로 늘리고, 앱은 정렬된 결과를 20개씩 페이지로 표시한다. 이는 상위 20개 추천이 아니며 모든 조회 결과에 접근할 수 있다.

실제 배포 서버에서 두통 726·치통 247·근육통 1,276·생리통 116·속쓰림 204·변비 203개 제품의 정상 응답과 효능 필드 내 검색어 포함을 확인했다. 변비 결과 중 1개는 원천 주의사항이 비어 있어 정보 없음 안내를 유지했다. 동일 의료 정보 중복 허용·상충 정보 거부의 회귀 테스트를 포함해 서버 6개 테스트 통과. 호출 결과는 확인 당시의 원천 조회이며 향후 건수·허가·판매 상태를 보증하지 않는다.

### 재발 방지

합성 fixture만으로 공공데이터의 고유성을 가정하지 않는다. 원천 행 수와 고유 품목 수를 구분하고, 동일 코드의 충돌 여부를 필드별로 확인한다. 제한 초과·네트워크 실패를 빈 검색 결과로 처리하지 않는다. 키·전체 요청 URL은 로그에 남기지 않고, 인증키 화면 PNG는 Git 제외한다.

---

## 2026-09-26 — 증상 검색 기능과 약사법 제68조 사이의 설계 경계 검토

### 개발 중 겪은 상황

홈 화면 가운데 여백을 활용하기 위해 사용자가 **현재 증상으로 빠르게 찾기**를 제안했다. 두통·치통처럼 간단한 증상을 선택하면 여러 관련 약품을 보여주고 사용자가 직접 고르는 흐름이다. 약국으로부터 돈을 받아 상단에 노출하는 방식이나 수익성 팝업은 제외한다는 조건도 있었다.

기존 YakRi의 약 추천 금지 원칙과 연결하면서, 개발 논의 초기에 이 요청을 개인별 약 추천으로 넓게 해석했다. 그 결과 최근 문의 상태·증상 메모·사용 안내라는 다른 기능을 제시했지만, 사용자가 원한 검색 흐름을 제대로 반영하지 못했다. 사용자의 재설명 이후 **증상 선택을 검색 조건으로 사용하는 정보 탐색**과 **개인의 복용 적합성을 판단하는 추천**을 구분해 다시 검토했다.

### 확인한 법적·데이터 근거

- [약사법 제68조 — 국가법령정보센터](https://law.go.kr/lsLinkCommonInfo.do?chrClsCd=010202&lsJoLnkSeq=1030404179): 의약품의 효능 등에 관한 거짓·과장광고를 금지하고, 전문의약품 등에는 광고 제한을 둔다. 확인일은 2026-09-26이다. 이 조문만으로 특정 앱 화면이 정보 제공인지 광고인지 확정할 수는 없다.
- **유료 노출 제외는 사용자 요구이자 설계 조건이다.** 돈을 받지 않는다는 사실만으로 광고 해당 여부나 약사법 준수가 자동으로 결정된다고 해석하지 않았다.
- [식약처 의약품개요정보(e약은요) — 공공데이터포털](https://www.data.go.kr/data/15075057/openapi.do): 공급실적이 있는 일반의약품의 제품명·효능·사용법·주의사항·상호작용·부작용 등을 제공한다. 효능 검색 요청 필드 `efcyQesitm`이 있음을 공식 명세에서 확인했다. 모든 일반의약품을 빠짐없이 포함하는 데이터라는 뜻은 아니다.
- 현재 YakRi 약품 카탈로그에는 효능 필드가 없다. 기존 약품명 검색에 증상 단어만 전달하거나 임의의 증상–약품 대응표를 만드는 것으로는 공식 효능 검색을 구현할 수 없다.

### 구체화한 설계 방향

사용자 요구를 다음 흐름으로 정리했다.

**홈의 현재 증상으로 빠르게 찾기 → 두통·치통 등 선택 → 공식 효능에 해당 증상이 명시된 일반의약품 목록 → 제품별 정보 확인 → 사용자 직접 선택**

1. 공식 효능 데이터에 근거해 검색한다. 증상에 조금이라도 효과가 있을 것이라는 추측으로 목록을 넓히지 않는다.
2. 결과는 약품명 가나다순처럼 설명 가능한 기준으로 정렬한다. 유료 상단 노출·팝업과 개인별 적합도 순위를 넣지 않는다.
3. 제품별 효능·주의사항·출처와 데이터 갱신 정보를 함께 제공하는 방향으로 설계한다.
4. 검색 결과를 사용자의 복용 적합성이나 치료 효과에 대한 보증으로 표현하지 않는다. 최종 복용 여부는 약사 확인으로 연결한다.
5. 실제 구현 전 제품 범위·법적 표현 문서와 API 계약을 갱신하고 공식 데이터를 연계한다.

### 당시 결과와 남은 검증

이번에 완료한 것은 **요구사항 해석의 수정과 공식 법령·API 명세 확인**이다. 증상 검색 기능을 구현하거나 실제 API 데이터로 검색 정확도를 검증한 상태는 아니다. 이 설계 방향이 법적으로 승인됐거나 약사법 준수를 확정한 것도 아니다.

공개 전에는 화면의 정보 제공/광고 구분, 노출 대상과 문구를 검토해야 한다. 구현 시에는 공식 효능 일치 여부, 주의사항 표시, 데이터 누락·갱신·검색 결과 없음 상태를 검증해야 한다. 일반의약품만 대상으로 정했다는 이유만으로 모든 광고 제한 검토가 끝나는 것은 아니다.

### 재발 방지와 발표에 활용할 내용

- 기능 이름만 보고 추천 여부를 단정하지 않고 입력·검색 근거·정렬·결과 문구·다음 행동을 나눠 검토한다.
- 사용자 요구, 공식 근거, 개발자의 해석, 법무 확인이 필요한 사항을 구분해 기록한다.
- 면책 문구만 추가하는 대신 데이터 출처와 검색·노출 방식부터 설계한다.

**발표 요약:** “홈의 빈 공간을 채우는 증상 검색 아이디어에서 출발했지만, 의료 서비스에서는 검색 결과가 추천이나 광고로 받아들여질 수 있다는 문제를 만났다. 초기에는 요청을 너무 넓게 해석했으나 사용자와 흐름을 다시 정의하고, 약사법 제68조와 식약처 공식 API를 확인해 효능 정보 검색으로 설계를 구체화했다. 법적 검토가 데이터 모델·정렬 기준·화면 문구까지 영향을 준 개발 사례다.”

---

문제가 왜 발생했고 어떻게 해결했는지, 다음 개발자가 코딩을 몰라도 이해할 수 있는 비유와 함께 보존하는 문서입니다. 현재 작업 점유와 짧은 인계는 `docs/AI_HANDOFF.md`에 기록하고, 여기에는 재사용할 가치가 있는 원인·검증·교훈만 남깁니다.

## 기록 원칙

1. 날짜와 주제를 제목에 적습니다.
2. 증상, 원인, 해결 방법, 검증 근거, 재발 방지 규칙을 가능한 범위에서 구분합니다.
3. 관련 파일이나 테스트를 근거로 남기되 비밀번호·키·개인정보는 기록하지 않습니다.
4. 같은 내용을 `AI_HANDOFF.md`에 복제하지 않고 이 문서의 해당 항목을 링크합니다.
5. 코딩 경험이 없는 팀원도 이해할 수 있는 일상 비유를 함께 적습니다.

---

## 2026-09-18 — Claude QA 협업 회고

> 이 회고는 문제·원인·해결·검증 사례가 아니라 협업 경험 기록이라 [`archive/AI_HANDOFF_ARCHIVE.md`](archive/AI_HANDOFF_ARCHIVE.md#회고-claude-qa-협업-2026-09-18)로 옮겼습니다. 이 문서에는 문제 해결 사례만 유지합니다.
## 2026-09-18 — Splash 이후 상태바 아이콘이 보이지 않은 문제

### 증상

iPhone 18 Pro에서 온보딩 화면의 배경은 밝은 회색인데 시간·Wi-Fi·배터리 아이콘이 흰색으로 표시되어 거의 읽을 수 없었습니다.

### 원인과 맥락

Splash는 어두운 배경이므로 `SystemUiOverlayStyle.light`를 사용합니다. 다음 온보딩 화면에는 AppBar가 없어서 상태바 스타일을 새로 지정할 주체가 없었고, Splash의 흰 아이콘 설정이 화면 전환 후에도 남았습니다. 화면 자체의 색상 문제가 아니라 이전 화면의 시스템 UI 상태가 다음 화면으로 이어진 생명주기 문제였습니다.

### 해결 방법

`YakriApp` 전체의 기본 상태바를 밝은 화면용 어두운 아이콘으로 지정하고, 어두운 Splash만 내부 `AnnotatedRegion`에서 흰 아이콘을 사용하도록 책임 범위를 나눴습니다. 앞으로 AppBar가 없는 밝은 화면을 추가해도 기본값이 자동 적용됩니다.

### 검증 근거

- `flutter analyze` 무결점
- Flutter 전체 테스트 35개 통과
- iOS 27.0 iPhone 18 Pro Simulator에 재설치 후 시간·Wi-Fi·배터리가 검은색으로 표시되는 화면 캡처 확인
- 관련 파일: `apps/patient_app/lib/app/yakri_app.dart`, `apps/patient_app/lib/ui/core/theme/yakri_theme.dart`, `apps/patient_app/test/widget_test.dart`

### 재발 방지 규칙

어두운 전체 화면만 자신의 `AnnotatedRegion`으로 밝은 아이콘을 요청하고, 일반 화면은 앱 공통 기본값을 사용합니다. 새 전체 화면은 밝기와 상태바 아이콘 대비를 함께 실기 확인합니다.

> **일상 비유**: 어두운 영화관에서 쓰던 야간용 표지판을 밝은 로비까지 그대로 들고 나오면 글자가 보이지 않는 것과 같습니다. 로비에는 기본 검은 글씨 표지판을 두고, 영화관 안에서만 흰 글씨 표지판으로 바꾸도록 구역을 나눈 셈입니다.

---

## 2026-09-18 — OCR 라이브러리 추가 후 iOS 시뮬레이터 설치가 통째로 실패함

> 후속 해결: 09-21 iOS OCR을 Apple Vision으로 교체해 Simulator 설치·실행을 검증했다. 이 절은 원인 규명 당시 기록이며 현재 설치 차단 상태가 아니다.

> 작성: Claude. 인증 서버 연결 확인 중 발견.

### 증상

`flutter build ios --simulator`는 성공하는데, `xcrun simctl install`이 iOS 27.0·26.5 두 런타임 모두에서 "앱 업데이트가 필요함"이라며 실패. 심지어 실패 메시지에 옛날 앱 이름이 나오는 등 캐시가 꼬인 것처럼 보였음.

### 원인

Codex가 처방전 OCR용으로 추가한 `google_mlkit_text_recognition`(및 하위 `GoogleMLKit`/`MLKitVision`/`MLKitCommon` pod)이 iOS 시뮬레이터용 arm64 바이너리를 제공하지 않음. CocoaPods가 이걸 맞추려고 앱 전체를 시뮬레이터용 x86_64 단일 아키텍처로 빌드했는데, 이 맥(Apple Silicon)의 최신 시뮬레이터 런타임이 그 x86_64 바이너리를 실행하지 못함. 이름이 이상하게 뜨는 것도 별개 캐시 문제가 아니라 이 근본적인 빌드 실패의 부산물이었음.

### 해결 방법

이번엔 원인만 규명하고 코드는 고치지 않음 — Codex가 실시간으로 같은 Podfile을 계속 만지고 있어서 충돌을 피하려고 그대로 인계함. 표준적인 해결책은 두 가지 중 하나: (a) 실기(iPhone)에서 OCR을 테스트하고 시뮬레이터에서는 이 기능만 건너뛰기, (b) `Podfile`의 `post_install`에서 MLKit 계열 타깃에만 정확히 스코프를 좁혀 `EXCLUDED_ARCHS`를 지정(주의: 앱 전체에 걸면 다시 같은 문제가 재발함).

### 검증 근거

- `flutter build ios --debug --simulator` 성공, 빌드 산출물의 `lipo -info Runner`로 `x86_64` 단일 아키텍처 확인
- 같은 바이너리를 iOS 27.0("iPhone 18 Pro")과 26.5("iPhone 17 Pro") 두 런타임에 각각 설치 시도해 동일하게 실패함을 확인(런타임 문제가 아니라 바이너리 자체 문제임을 배제)
- Rosetta 2가 이 맥에 정상 설치·실행 중임을 `pgrep oahd`로 확인 — Rosetta 미설치가 원인이 아님을 배제

### 재발 방지 규칙

네이티브 iOS 의존성(카메라·ML·결제 SDK 등)을 추가할 때는 추가 직후 반드시 시뮬레이터 설치까지 한 번 해보고 커밋합니다. 시뮬레이터를 못 쓰는 라이브러리라면 `Podfile`에서 그 타깃만 정확히 지정해 예외 처리하고, AI_HANDOFF에 "이 기능은 실기에서만 확인 가능"이라고 명시합니다.

> **일상 비유**: 새로 산 렌즈(OCR 라이브러리)가 이 카메라 바디(시뮬레이터)에는 안 맞는 마운트인데, 억지로 끼우려다 카메라 본체 전체가 안 켜지게 된 상황입니다. 렌즈만 못 쓰는 거면 그 렌즈만 빼놓고 나머지 촬영을 계속하면 되는데, 지금은 렌즈 마운트 어댑터(빌드 설정)가 카메라 본체까지 같이 망가뜨린 셈이라 어댑터 쪽만 정확히 고쳐야 합니다.

---

## 2026-09-18 — 이메일 인증 링크를 눌렀는데 흰 화면만 뜸(Mac Safari vs 시뮬레이터 Safari)

> 작성: Claude. 인증 서버 연결 검증 중 실사용자가 겪은 문제.

### 증상

회원가입 확인 이메일의 링크(`https://.../auth/v1/verify?...&redirect_to=kr.ac.daelim.yakri://login-callback/`)를 클릭했는데 앱으로 연결되지 않고 브라우저에 빈 흰 화면만 나옴.

### 원인

이메일을 iOS 시뮬레이터 안이 아니라 **Mac 자체의 메일함/Safari**에서 열었기 때문. Mac의 Safari와 iOS 시뮬레이터는 완전히 분리된 운영체제라, macOS에는 `kr.ac.daelim.yakri://`라는 커스텀 URL Scheme을 받아줄 앱이 아예 없어서 리다이렉트가 조용히 실패함. 서버 설정·앱 코드 문제가 아니었음.

### 해결 방법

동일한 링크를 `xcrun simctl openurl <시뮬레이터ID> "<링크>"`로 시뮬레이터 안에 직접 열어보니 "'앱 이름'에서 열겠습니까?" 확인창이 정상적으로 떠서, redirect·URL Scheme·Supabase 설정 전부 문제없음을 확인함.

### 검증 근거

- 같은 토큰이 든 동일 링크를 `simctl openurl`로 시뮬레이터에 직접 열어 정상 동작(확인창 노출) 확인
- 토큰은 1회성이라 재사용 검증 시 소모되었을 수 있어, 이후 테스트는 새 가입으로 재검증 권장

### 재발 방지 규칙

딥링크·커스텀 URL Scheme을 테스트할 땐 반드시 **그 앱이 설치된 바로 그 기기(시뮬레이터든 실기든)의 브라우저/메일 앱**에서 링크를 열어야 합니다. 확인 이메일을 시뮬레이터의 Mail 앱에 실제 계정으로 받거나, 링크를 복사해 시뮬레이터의 Safari 주소창에 직접 붙여넣어 테스트합니다.

> **일상 비유**: 우리 집 현관 비밀번호를 옆집 현관에 입력하고 "왜 안 열리지?" 하는 상황과 같습니다. 초인종(딥링크)은 반드시 그 집(그 기기) 대문에 눌러야 응답이 옵니다.

---

## 2026-09-21 — Android 12+ Splash 속성 때문에 release 리소스 링크가 실패함

### 증상

NDK 28.2 설치 후 `flutter build appbundle --release`가 `android:attr/postSplashScreenTheme not found`로 실패했습니다. compileSdk와 targetSdk는 36이었고 Android 36 platform도 정상 설치돼 있어 SDK 버전을 올려도 해결될 문제가 아니었습니다.

### 원인

`values-v31/styles.xml`의 `postSplashScreenTheme`에 `android:` 네임스페이스가 붙어 있었습니다. 이 이름은 현재 사용하는 Android framework 속성이 아니며, AndroidX SplashScreen의 `Theme.SplashScreen` 구성에서는 네임스페이스 없이 쓰는 라이브러리 속성입니다. 이 앱의 `LaunchTheme`는 platform 테마를 상속하고 AndroidX SplashScreen 테마를 사용하지 않습니다. 앱 시작 뒤 테마 전환은 `AndroidManifest.xml`의 `io.flutter.embedding.android.NormalTheme` 메타데이터가 이미 담당합니다.

### 해결 방법

잘못된 `android:postSplashScreenTheme` 항목을 제거하고 Android 12+의 platform 속성인 `android:windowSplashScreenBackground`와 `android:windowSplashScreenAnimatedIcon`만 유지했습니다.

### 검증 근거

- 실패 전 compileSdk/targetSdk 36과 NDK 28.2.13676358 사용을 Gradle 명령에서 확인
- Android 36 `android.jar`와 source properties 설치 상태 확인
- 관련 파일: `apps/patient_app/android/app/src/main/res/values-v31/styles.xml`, `apps/patient_app/android/app/src/main/AndroidManifest.xml`

### 재발 방지 규칙

Android 12+ Splash 속성을 추가할 때 platform 속성(`android:`)과 AndroidX 라이브러리 속성(네임스페이스 없음)을 섞지 않습니다. 테마 parent와 dependency가 실제로 AndroidX SplashScreen을 쓰는지 먼저 확인하고 release resource linking까지 실행합니다.

> **일상 비유**: 같은 이름의 스위치라도 건물 공용 전기함용과 방 안 조명용의 배선 규격이 다릅니다. 방 안 스위치 이름표를 공용 전기함 단자에 붙여 놓으니 전기 기술자가 연결할 단자를 찾지 못한 셈입니다.

---

## 2026-09-21 — 한국어 OCR만 넣은 release 빌드가 R8에서 멈춤

### 증상

Splash 리소스 문제를 해결한 다음 `minifyReleaseWithR8`이 중국어·데바나가리·일본어 `TextRecognizerOptions` 클래스를 찾지 못했다며 App Bundle 빌드를 중단했습니다.

### 원인과 해결

`google_mlkit_text_recognition` 플러그인은 지원하는 모든 문자 모델을 `compileOnly`로 참조하지만, YakRi 앱은 필요한 한국어 모델만 `implementation`으로 포함합니다. 사용하지 않는 세 언어 모델을 모두 번들에 넣는 대신 Android Gradle Plugin이 생성한 정확한 6개 `-dontwarn` 규칙을 `android/app/proguard-rules.pro`에 추가하고 release 빌드가 그 파일을 사용하도록 연결했습니다.

### 검증 근거와 재발 방지

- 수정 후 `flutter build appbundle --release` 성공, 69.5MB AAB 생성
- `jarsigner -verify`로 실제 keystore가 없어 산출물이 미서명임을 별도 확인
- OCR 문자 모델을 추가·제거할 때는 `dependencies`와 선택적 클래스 R8 규칙을 함께 검토합니다. R8 전체 경고 억제나 `minifyEnabled=false`로 우회하지 않습니다.

> **일상 비유**: 한국어 사전만 챙겨 여행하는데 안내 책자가 중국어·일본어·데바나가리 사전도 선택 사항으로 언급해, 짐 검사기가 “책이 없다”고 출발을 막은 상황입니다. 쓰지 않는 사전이라는 사실만 정확히 알려 주고 한국어 사전은 그대로 챙긴 셈입니다.

---

## 2026-09-21 — 앱이 시뮬레이터에 설치조차 안 되던 문제 (Google ML Kit)

> 작성: Claude. 며칠간 "iOS 시뮬레이터 설치 실패"로만 기록돼 있던 문제의 원인을 끝까지 추적해 해결한 기록입니다.

### 증상

`flutter build ios --simulator`는 **성공**하는데, 막상 시뮬레이터에 설치하면 실패했습니다. iOS 27.0·26.5 두 런타임 모두 동일. 기기에 설치하려 해도 코드서명이 없어 확인이 불가능했고, 홈 화면에 남은 아이콘을 누르면 "'YakRi Patient'의 업데이트가 필요함 — 해당 앱을 이 iOS 버전에서 사용하려면 개발자가 업데이트해야 합니다"라는 엉뚱한 안내만 떴습니다.

### 원인

두 단계였습니다.

1. **ML Kit은 시뮬레이터용 arm64 바이너리를 주지 않습니다.** `lipo`로 보면 `x86_64 arm64` 둘 다 있는 것처럼 보이지만, `otool`로 각 슬라이스의 플랫폼을 찍어보면 `x86_64 → platform 7(시뮬레이터)`, `arm64 → platform 2(기기)`였습니다. 즉 **시뮬레이터용은 인텔(x86_64)뿐**입니다.
2. **그 제약이 앱 전체로 번졌습니다.** `MLKitVision.podspec`이 `user_target_xcconfig`에 `EXCLUDED_ARCHS[sdk=iphonesimulator*] = arm64`를 선언하는데, `user_target_xcconfig`는 **앱 타겟(Runner)에까지 전파**됩니다. 그래서 앱 전체가 x86_64로만 빌드됐고, arm64로 도는 Apple Silicon 시뮬레이터가 이를 설치하지 못했습니다. Xcode 15부터 Rosetta 시뮬레이터가 빠져 우회로도 없었습니다.

> **일상 비유**: 220V 나라에 이사 왔는데 가전 하나가 110V 전용이었습니다. 그 가전 하나 때문에 **집 전체 배선을 110V로 바꿔버린** 격입니다. 결국 다른 멀쩡한 가전까지 전부 못 쓰게 됐고, 진짜 문제는 "집 배선"이 아니라 "그 가전 하나"였습니다.

### 해결

iOS OCR을 **Apple Vision**으로 교체했습니다. Vision은 OS에 포함된 시스템 프레임워크라 아키텍처 제약이 원천적으로 없습니다.

- `ios/Runner/PrescriptionTextRecognizer.swift` — Vision 기반, `ko-KR`+`en-US`
- `android/.../MainActivity.kt` — Android는 ML Kit 유지(Gradle로 받으므로 이 문제가 없음)
- `lib/data/services/prescription_text_recognizer.dart` — 두 플랫폼 공통 채널 래퍼
- `google_mlkit_text_recognition` 의존성과 Podfile의 MLKit pod 제거
- Vision의 한국어 인식(revision 3)이 iOS 16부터라 배포 타깃 15.5 → 16.0

민감정보 마스킹(`PrescriptionTextSanitizer`)은 인식 엔진과 무관한 순수 Dart 로직이라 그대로 두었고, 테스트도 그대로 통과합니다.

### 검증 근거

- 슬라이스 플랫폼을 `otool -arch <arch> -l`로 직접 확인(platform 7 vs 2)
- 프로젝트의 모든 Pod를 훑어 arm64 시뮬레이터를 제외하는 것이 ML Kit 계열 4개뿐임을 확인
- `pod trunk info GoogleMLKit`으로 9.0.0이 최신임을 확인 → 업그레이드로는 해결 불가
- Apple Vision의 한국어 지원을 이 Mac에서 `VNRecognizeTextRequest.supportedRecognitionLanguages`로 직접 실행해 확인
- 교체 후: 시뮬레이터 빌드 `x86_64 arm64`, 기기 릴리스 빌드 `arm64`, 앱 번들 내 MLKit 프레임워크 0개, iPhone 18 Pro 시뮬레이터에 실제 설치·실행 성공
- `dart format` 무변경, `flutter analyze` 무결점, `flutter test` 62/62

### 재발 방지 규칙

1. **iOS 의존성을 추가하기 전에 시뮬레이터 arm64 슬라이스 유무를 먼저 확인합니다.** `lipo -archs`만으로는 부족하고, `otool -arch arm64 -l <바이너리> | grep platform`으로 슬라이스의 **플랫폼**까지 봐야 합니다(7=시뮬레이터, 2=기기).
2. **`user_target_xcconfig`에 `EXCLUDED_ARCHS`를 선언하는 pod는 앱 전체에 영향을 줍니다.** 새 pod를 넣을 때 podspec의 이 필드를 확인합니다.
3. "빌드는 되는데 설치가 안 된다"는 증상은 코드 문제가 아니라 **아키텍처 불일치**를 먼저 의심합니다. `lipo -archs <빌드된 앱>`과 `uname -m`을 비교하면 1분 안에 판별됩니다.
4. 동등한 기능을 하는 **시스템 프레임워크**가 있으면 서드파티 바이너리보다 우선 검토합니다. 배포 형식·아키텍처·수명주기 문제가 구조적으로 사라집니다.

## 2026-09-26 — Supabase 로컬·원격 마이그레이션 버전 불일치

- **현상:** `supabase db push --linked --dry-run --skip-vault`가 원격 `20260922125809`, `20260925065819`에 해당하는 로컬 파일이 없다는 이유로 중단됐다. 로컬에는 각각 `20260922200000`, `20260925064448`이 있지만 같은 내용인지 대조하기 전에는 이력을 repair하지 않는다.
- **이번 처리:** 새 동의 철회 RPC만 MCP `apply_migration`으로 적용했다. 로컬 신규 파일은 실제 원격 적용 버전 `20260926014617`로 맞췄으며, 익명 실행 차단·호출자 RLS·본인 철회·서버 시각·재동의 복구를 롤백 트랜잭션으로 확인했다.
- **재발 방지:** 원격 적용 도구가 생성한 실제 마이그레이션 버전과 저장소 파일명을 즉시 맞춘다. 다음 CLI push 전에는 기존 두 버전 쌍의 SQL을 대조하고, 원격 적용된 내용을 다시 실행하거나 이력을 임의로 제거하지 않는다. 이 불일치는 아직 별도 정리가 필요하다.


## 공식 낱알사진 전수 검사에서 HTTP 실패를 사진 미제공으로 오판 (2026-09-26)

### 증상

공식 API에 사진 주소가 있는 다수 품목이 대량 HTTP 검사에서 실패했고, 처음에는 이를 사진 없음으로 집계했다.

### 원인 확인

동일 표본은 curl·YakRi/1.0 클라이언트에서 정상 JPEG를 반환했다. 요청 헤더 차이를 먼저 의심했으나, HTTP 상태를 추가 기록한 재검사에서 잔여 실패 대부분이 429 요청 제한임을 확인했다. 따라서 헤더만 원인이라고 확정하지 않고, 대량 요청 실패를 실제 사진 미존재와 분리했다. 원천 서버 내부 정책이나 네트워크 계층 원인은 추정해 단정하지 않았다.

### 해결

앱·검증 도구는 동일한 YakRi 클라이언트 헤더를 사용한다. 공식 URL을 보존하되 verified(이미지 응답 확인)/pending(요청 제한·일시적 오류)/unavailable(주소 미제공)로 분리한다. 429를 받으면 즉시 추가 검사 요청을 중단하고 중간 결과를 저장한다. 제한이 해소된 뒤 재개할 수 있다. 앱은 결과 페이지의 사진만 요청하고 로딩 오류를 안내한다.

### 검증과 재발 방지

HTTP 200만 보지 않고 JPEG/PNG/GIF/WebP signature를 확인한다. 헤더 처리·429 단일 요청 중단·공식 주소 pending 보존을 회귀 검사한다. 정확한 공식 품목코드/보험코드로 연결하며 이름만으로 사진을 자동 확정하지 않는다. 최종 품목/URL 집계·미확인 범위는 [사진 전수 보고서](reports/MEDICINE_PHOTO_AUDIT_2026-09-26.md)에 유지한다. 사진 전부의 응답 검증 또는 육안 검수 완료로 발표하지 않는다.

## 2026-09-26 — 앱 화면 전환이 웹과 달리 겹쳐 보임

- **증상:** 로그인·페이지·OCR/문의 단계 전환에서 이전 텍스트와 새 텍스트가 겹치고 타이밍이 일관되지 않음.
- **원인:** 웹은 `App.tsx`에서 170ms 퇴장을 기다린 뒤 콘텐츠를 교체하고 420ms 등장하지만, Flutter는 primary/secondary 애니메이션과 AnimatedSwitcher의 서로 다른 in/out duration을 동시에 실행했다. root MaterialPageRoute의 플랫폼 기본 전환도 별도였다.
- **해결:** 웹의 커브·이동·scale·blur를 유지하며 590ms 전체 구간을 170/420으로 분리. root/일반 route를 같은 renderer로 맞춤. 단계 전환은 웹 contentSwap(380ms·10pt)과 같이 새 내용만 그린다. 전환 중 입력 차단·숨겨진 내용의 접근성 제외·시스템 동작 줄이기 적용.
- **검증:** 새 텍스트가 퇴장 구간에서 숨겨지는 테스트, 전환 중 버튼 입력 차단, route·로그인·단계별 기존 테스트 통과. 실기기 시각적 감각·프레임 비용은 별도 확인 필요.
- **재발 방지:** 웹 디자인 의도를 시간/커브만 복사하지 않고 콘텐츠 교체 순서와 입력 잠금까지 비교한다. 토큰은 `design/tokens/tokens.json`과 `YakriMotion`에 대응.

## 2026-09-27 — 약국 위치·주소 설정 후 붉은 오류 화면

- **증상:** 증상 선택→약 선택→주변 약국 찾기/주소 설정에서 Flutter `_dependents.isEmpty` 단언 오류.
- **재현:** 주소 입력 시트를 열고 주소를 입력한 뒤 확인. 최초 예외는 `A TextEditingController was used after being disposed`였고 화면 해제 중 후속 단언 오류가 이어짐.
- **원인:** `showModalBottomSheet`의 반환 Future는 pop 결과가 확정되면 끝나며 시트 역방향 애니메이션 종료와 동일하지 않음. 호출자가 결과 직후 controller를 해제했지만 아직 표시 중인 TextField가 controller를 사용함.
- **해결:** `_InquiryAddressSheet` StatefulWidget이 자체 controller를 소유하고 dispose에서 해제. 시트 내부에서 자체 BuildContext를 사용해 닫는 동안 호출자 컨텍스트에 의존하지 않음. 임의 대기 시간이나 예외 숨기기로 우회하지 않음.
- **검증:** 수정 전 주소 닫기 회귀 테스트 실패(컨트롤러 예외 포함), 수정 후 통과. 홈 두통→약 상세→약품명 검색→문의 확인→주소 입력→범위 설정 전체 위젯 흐름 통과. 전체 Flutter 123개·정적 분석 통과. Simulator debug 시작 화면 정상 확인. 실제 위치 권한/네트워크/참여 약국 API까지 재검증 완료로 주장하지 않음.

## 실기기 위치 허용 후 주변 약국 0곳 표시 (2026-09-27)

- 증상: 실기기 위치를 허용해도 문의 범위 1/2/3km가 0곳이며 영업 중인 주변 약국이 없는 것처럼 보임.
- 원인: 앱이 일반 약국 탐색 대신 실제 문의 가입 약국 수만 조회. 해당 RPC는 검증된 가입 약국+활성 staff를 요구하며 원격 실제 문의 약국/활성 staff가 모두 0. 공개 directory 25,820건과 구분하지 않은 화면이 문제. 영업시간은 조회하지 않았는데 영업 중 문구도 붙어 있었음. GPS 자체의 장애라고 단정할 근거는 없음.
- 해결: 문의 전 공개 위치 지도와 문의 가능 수를 분리. 제목을 주변 약국 찾기로 바꾸고 허위 영업 중 안내 제거. 공개 위치를 검증된 좌표에 동일한 핀으로 표시하며 전화 확인 가능. 가입하지 않은 약국을 문의 가능으로 바꾸거나 가짜 staff를 생성하지 않음.
- 검증: 원격 anon 공개 조회에서 대림대 부근 테스트 좌표 1km 약국 25곳 확인. 참여 0이어도 공개 위치 표시·문의 발송 비활성, 좌표 연결, 반경 변경 경쟁, 오류와 빈 결과 구분 회귀 검사. 전체 Flutter 139개/analyze 통과. 사용자 실기기 실제 GPS·지도 화면 확인은 업데이트 후 필요.
- 재발 방지: 약국 위치/현재 영업 여부/앱 문의 가능/약품 응답은 별도 데이터로 취급. 실시간 증거 없는 상태 문구를 붙이지 않는다.

## 지도 핀 겹침과 반경 0곳 혼동 (2026-09-27)

- 증상: 지도에 공개 약국이 보이지만 반경 버튼은 문의 가입 수 0곳을 표시하고, 큰 흰 원형 핀이 겹쳐 위치를 읽기 어려움.
- 원인: 공개 위치와 앱 문의 가입의 다른 집계를 같은 화면에 모호하게 표시. 지도 IconButton이 전역 버튼 배경 스타일을 상속함.
- 해결: 반경 버튼은 공개 주변 약국 수로 변경하고 앱 문의 가입 0곳은 별도 안내. 안내를 제목과 전화 문의 문장으로 분리. 핀은 작은 공통 표시와 투명 터치 영역으로 교체하고 밀집 위치는 숫자로 묶어 확대/선택 제공. 테마 처리는 타일과 사진 프레임에 한정한다.
- 검증: 전체 Flutter 145개 통과. 묶음에서 약국 누락 없음·긴 연쇄 병합 방지·확대와 최대 줌 선택·반경 캐시/경쟁·라이트/다크 타일·사진 원본 무필터 검사 포함. 실제 문의 가입을 생성하거나 발송 조건을 완화하지 않음.

## 홈 닉네임 로딩 후 화면 밀림 (2026-09-27)

- 증상: 홈이 먼저 나타난 뒤 닉네임 인사가 추가되며 아래 모든 콘텐츠가 밀림.
- 원인: 비동기 fetchDisplayName 완료 전에는 인사말 Text와 간격이 위젯 트리에 없었음.
- 해결: 로그인 상태에서 첫 프레임부터 일반 인사말을 표시하고 닉네임 완료 후 같은 Text의 문구만 교체. 한 줄/말줄임으로 긴 닉네임의 높이 변화도 방지. 비로그인 상태는 기존 레이아웃 유지.
- 검증: Completer로 닉네임 응답을 지연시킨 뒤 긴 이름 반환 전후 콘텐츠 좌표 동일 확인. 홈 6개·전체 146개 테스트, 정적 분석/포맷/diff check 통과.

## 반투명 설정 헤더와 계정 글자 겹침 (2026-09-27)

- 증상: 스크롤 시 설정 제목 뒤 내 계정·이메일이 선명하게 보여 같은 층처럼 보임.
- 원인: 헤더 필터 마스크가 전체 높이의 52%부터 감쇠하고 배경 alpha도 낮아 toolbar 글자 영역까지 투명해짐.
- 해결: 제목 높이 전체에서 높은 canvas 불투명도와 blur 유지, 아래 확장 28px에서만 fade. 공통 스크롤 viewport도 남은 내용 방향에만 18px 페더 적용.
- 검증: 스크롤 시작/중간/끝 페더, 터치 전달·정적 화면 테스트 추가. 전체 Flutter 150개 통과. 키보드/큰 글자 layout 알림 중 setState 오류를 재현하여 post-frame 병합으로 수정.

## 홈 기기별 큰 여백·증상 펼침 부자연스러움 (2026-09-27)

- 증상: iPhone 16 Pro Max 실기기에서 증상 카드를 열지 않아도 내 활동 앞 여백이 크고, 펼침 중 주변 버튼 이동이 버벅거리는 느낌.
- 원인: minHeight 제약과 Column.spaceBetween이 남은 viewport 높이를 카드/활동 사이에 분배. 기기 논리 크기·텍스트 설정 차이가 여백 차이를 드러냄. AnimatedSize와 별도 콘텐츠 전환이 동시에 동작하여 높이와 이동 진행이 달랐음. 실기기 프레임 로그 측정 없이 GPU 병목으로 단정하지 않음.
- 해결: 콘텐츠 상단 정렬과 활동 앞 32px 간격. YakriExpandablePanel 하나의 380ms cubic 타임라인으로 높이/이동/opacity 갱신, 접힐 때 터치·접근성 제외.
- 검증: 펼침 중 후속 콘텐츠 좌표 단조 증가·완료 높이·접힘 복귀, 큰 화면 일정 간격 회귀 테스트. 전체 Flutter 154개·analyze 통과. 실기기 프레임 부드러움은 사용자 확인 필요.

## 웹 소개 히어로 마침표 잘림 (2026-09-27)

- 증상: ‘이제 확인부터.’ 끝 마침표가 반쪽처럼 보인다는 사용자 캡처. Claude 수정 완료 확인 후 Codex가 이어받음.
- 관찰: 현재 로컬은 Claude의 글자 padding/clip 확장으로 점 전체가 표시됨. 다만 .introTitleChar가 h1의 -.092em 자간을 상속하여 점 요소 폭이 실제 glyph보다 좁음(1526px viewport에서 요소 약 28.97px, glyph 오른쪽 약 31.22px). 캡처가 어느 빌드에서 발생했는지는 확인하지 않았으므로 최신 로컬 재현으로 단정하지 않음.
- 보강: 마침표에만 introTitlePunctuation 적용, letter-spacing:0 및 padding-right:.08em. 한글 자간·제목 크기·들여쓰기·모션과 Claude의 기존 clip 보강은 유지. 요소 약47.89px로 점 전체 폭 확보. 다른 제목용 introStop 스타일은 변경하지 않음.
- 검증: Chrome·WebKit에서 390/768/1024/1280/1440/1526px, 라이트/다크 총24조건 통과. clip-path:inset(0)을 강제로 적용해도 glyph 폭 확보·viewport 내 표시·수평 overflow 없음 확인. WebKit 다크 캡처 육안 확인. 웹54개·typecheck·build·diff check 통과. WebKit 테스트는 실제 Safari 앱 직접 확인과 구분한다. 공개 사이트 배포는 이 작업에 포함하지 않음.


## 지도에서 선택한 약국이 문의 화면으로 전달되지 않음 (2026-10-07)

- **증상:** 지도 핀을 눌러 약국 정보를 확인했지만 문의 화면에서 약국을 다시 선택해야 했다. 접수 후에도 약국 선택 제목이 남고 수신함 URL·전체 문의 번호가 본문에 노출됐다. 위치 권한을 허용한 뒤에도 위치 안내가 반복됐다.
- **원인:** 지도 내부 `_selectedId`와 문의 설정 화면이 분리됐으며 문의 화면 생성 시 약국 ID를 전달하지 않았다. 위치 진입은 OS 권한 확인 없이 안내 단계로 고정됐다.
- **해결:** 지도 선택 콜백·부모 선택 ID·문의 화면 초기 선택을 연결했다. Kakao/OSM 단일 핀은 선택 시 체크로 바뀌며 약국 카드에 선택 표시가 나타난다. 반경·위치를 변경하거나 목록에서 사라진 약국은 선택을 해제한다. 선택 전 문의 버튼은 비활성화하고, 선택된 약국의 확인 화면에서는 재선택 없이 명시적으로 문의를 보낸다.
- **권한 처리:** Repository에서 OS 현재 권한을 요청 없이 조회한다. 허용 상태에서는 로딩 후 주변 약국 화면으로 이동하고, 거절·조회 실패는 안내 및 주소 입력으로 복구한다. 허용 상태를 임의 저장하거나 백그라운드 위치 권한을 요구하지 않는다. OS의 일회성 허용이 만료되면 현재 권한 상태를 다시 따른다.
- **화면:** 접수/취소/응답 상태별 제목, 약국·문의 약품 카드, 자동 갱신 안내, 새로고침·취소를 표시한다. 웹 수신함 URL은 제거하고 전체 문의 번호는 펼치는 상세 정보에 둔다. 운영 담당자 응답과 실제 약국 확인 안내는 유지한다.
- **검증:** Flutter188개·정적 분석·format 통과. 지도 콜백/체크 표시, 기존 권한 허용/거절, 지도 선택→문의 확인→선택 약국 저장, 취소/자동 응답 갱신/만료, 320px·글자2배·라이트/다크 검증 포함. iOS release24.8초/61.6MB 및 codesign 검증 통과. GreenVision 설치sequence3728·실행 성공. 실제 OS 권한 팝업·Kakao 네이티브 핀 외관·실제 계정 문의 왕복은 기기 QA에서 확인한다.
- **재발 방지:** 지도 선택을 부모 상태로 전달하는 테스트와 약국 ID가 저장까지 유지되는 흐름 테스트를 유지한다. 설치·실행 결과와 실제 화면 QA는 구분한다.


## 약국 선택 뒤 문의 버튼 도달과 지도 축소 조작 (2026-10-07)

- **증상:** 약국을 선택해도 아래 문의 버튼이 보이지 않아 추가 스크롤이 필요했다. 기기에서 지도 확대 뒤 두 손가락 축소가 작동하지 않는다는 사용자 보고가 있었다.
- **확인:** 기존 OSM 지도에는 pinchZoom 플래그가 이미 포함돼 있었고 Kakao SDK1.3.1도 기본 forceGesture=true였다. 따라서 실기기 축소 실패의 정확한 원인은 로컬 소스만으로 확정하지 않았다.
- **개선:** 반경 화면에 ScrollController를 두고 명시적 약국 선택 후 새 레이아웃 프레임에서 문의 버튼까지 이동한다. 모션 줄이기는 jumpTo를 사용한다. 공개 위치만 보는 경로·선택 해제에는 자동 이동하지 않는다. Kakao 단일 핀 선택도 공통 선택 햅틱을 한 번 실행한다.
- **지도:** Kakao 초기화에서 zoom·두 손가락 탭 축소·pan을 명시적으로 허용했다. Kakao/OSM 모두 확대·축소·주변 약국 전체 보기 버튼을 추가해 확대 상태에서 복귀할 수 있게 했다. 전체 보기 시 기존 Kakao 핀을 제거·다시 그리며 중복을 방지한다.
- **검증 범위:** OSM 실제 두 포인터 pinch 축소, 축소 버튼, 전체 보기, 선택 햅틱 한 번, 약국 선택→추가 수동 스크롤 없이 문의 버튼 터치→선택 대상 저장, 모션 줄이기 흐름을 위젯 테스트로 확인한다. 실제 Kakao 네이티브 pinch·햅틱 촉감·스크롤 외관은 GreenVision 사용자 QA로 확인해야 한다.

- **최종 실행 결과:** Flutter190개·analyze·format·iOS release20.1초/61.6MB·codesign 검증 통과. GreenVision unavailable로 이 변경의 설치/실기기 QA는 대기. 로그 `/private/tmp/yakri-map-scroll-final-tests.log`, `/private/tmp/yakri-map-scroll-ios.log`.

- **기기 업데이트:** 후속 요청으로 GreenVision 재연결 확인 후 최신 빌드 설치sequence3736·실행PID24534 성공. 설치/실행 JSON은 `/private/tmp/yakri-map-scroll-install.json`, `/private/tmp/yakri-map-scroll-launch.json`. 실제 Kakao 핀치·자동 스크롤·햅틱은 사용자 QA 대기.

## 로컬 DB 테스트 환경 구성과 SQL 검증 스크립트의 데이터 전제 (2026-10-07)

- **배경:** 이 Mac에 Docker·Supabase CLI가 없어 `backend/supabase/tests`의 DB 테스트를 로컬에서 한 번도 실행하지 못했다. 사용자 승인으로 Claude가 OrbStack(Docker 호환 런타임)과 Supabase CLI 2.120.0을 Homebrew로 설치했다.
- **실행 방법(로컬 전용):** `backend/`에서 `supabase start --workdir . -x studio,imgproxy,mailpit,edge-runtime,logflare,vector,supavisor,realtime,storage-api,postgres-meta` → `supabase test db --workdir . supabase/tests/database/*.sql`. `link`·`db push`·`--linked`는 사용하지 않는다. 원격 마이그레이션 이력 불일치(위 기록)가 남아 있다.
- **결과:** 빈 로컬 Postgres 17에 마이그레이션 22개가 오류 없이 적용됐다. pgTAP 5파일 105개 테스트 PASS.
- **증상:** `tests/demo_inquiries.sql`, `tests/staff_response_bridge.sql`은 빈 DB에서 각각 `user_agreements.user_id` NOT NULL 위반, `invalid input syntax for type uuid: ""`로 실패했다.
- **원인:** 두 스크립트는 pgTAP이 아니라 관리자용 검증 SQL이며, 기존 `profiles` 2명 이상과 좌표 (37.641, 126.671) 반경 1km 안의 데모 참여 약국이 이미 있다고 가정한다. 코드 결함이 아니라 데이터 전제 문제다.
- **해결:** 로컬 DB에만 합성 픽스처(auth 사용자 2명 `fixture-*@example.test` → 트리거로 profiles 생성, 약국 `LOCAL-FIXTURE-1`)를 넣은 뒤 `docker exec -i supabase_db_backend psql -U postgres -v ON_ERROR_STOP=1 < 파일`로 실행해 두 스크립트 모두 PASS. 스크립트 자체 데이터는 rollback된다.
- **재발 방지:** 두 스크립트를 새 환경에서 돌릴 때는 위 픽스처가 먼저 필요하다. 원격 DB에 픽스처를 넣지 않는다. 필요하면 스크립트 앞에 픽스처 생성 블록을 넣는 개선을 별도 작업으로 검토한다. 테스트 후 `supabase stop --workdir .`으로 컨테이너를 정리한다.


## 문의 접수 완료 피드백이 텍스트에만 의존함 (2026-10-07)

- **증상:** 문의를 보낸 뒤 접수 문구만 바뀌어 성공 상태가 충분히 드러나지 않았다.
- **개선:** 서버 저장 성공 후 원형 테두리·체크 그리기, 기존 홈 모션 토큰을 사용한 슬라이드/페이드와 작은 스케일 진입을 추가했다. 성공 햅틱은 mediumImpact 한 번이며 성공 화면 상단으로 이동해 완료 표시가 보이게 한다. 약국의 실제 수신/재고 확인으로 오해하지 않도록 저장 완료와 담당자 확인 대기를 구분한다.
- **반복/접근성:** 동일 문의 위젯 상태를 유지해 자동 조회·재빌드·스크롤 복귀에 모션을 재생하지 않는다. 저장 실패 시 성공 표시·햅틱을 발생시키지 않는다. 모션 줄이기에서는 첫 프레임부터 정적 체크를 표시하며, 취소/만료 상태는 중립 아이콘으로 전환한다.
- **검증:** Flutter193개·analyze·format 통과. 실패→재시도 저장 성공→자동 조회 시 햅틱 한 번, 모션 진행/완료/재빌드 유지, 모션 줄이기 즉시 완료, 320px·글자2배 라이트/다크 기존 흐름 포함. 실제 모션 외관·햅틱 촉감은 실기기 QA에서 확인한다.
- **수정 경로:** `apps/patient_app/lib/ui/features/search/widgets/inquiry_receipt_hero.dart`, `views/demo_inquiry_screen.dart`, 관련 위젯 테스트. 데이터/서버/웹 변경 없음.

- **기기 적용:** iOS release23.2초/61.6MB·서명 검증 통과. GreenVision 설치sequence3744·실행PID24629 성공. CoreDevice 초기 조회 시간 초과는 재조회 성공으로 해소. 로그 `/private/tmp/yakri-receipt-motion-ios.log`, 설치/실행 JSON `/private/tmp/yakri-receipt-motion-install.json`, `/private/tmp/yakri-receipt-motion-launch.json`.


## 오타·미확인 약품명이 확인 완료로 표시되어 문의 가능 (2026-10-07)

- **재현/원인:** 실기기 `타이레눌` 입력 후 제품명 확인 완료·문의 진행 가능. 원격 `search_medicines` 조회는 오타0건/`타이레놀`2건이었다. 검색 오류가 아니라 `MedicineSearchScreen._submit`이 임의 문자열을 그대로 넘겼으며, 다음 화면이 조건 없이 확인 완료로 표시한 것이 원인이다. OCR 수동 확인도 공식 품목 확인 없이 문자열만 넘기는 동일 우회 경로였다.
- **앱 수정:** 활성 기준정보의 검색 결과를 명시적으로 선택해야 문의 버튼이 활성화된다. 제품 코드와 정식 표시명을 함께 전달하고, 입력 수정 시 선택을 해제한다. 빈 결과·검색 실패·아직 조회 중인 오래된 결과 클릭·키보드 제출은 미확인 문의로 넘어가지 않는다. 자유 입력으로 계속하라는 메시지를 삭제했다. OCR 결과도 각 약품마다 기준정보 결과를 선택해야 다음 단계로 이동한다. 코드 없는 문의 설정은 계속하기/전송을 차단하고 확인 필요로 표시한다.
- **서버 수정:** `20261007115710_require_verified_inquiry_medicines.sql` 원격 적용. 새 demo inquiry 및 live inquiry item INSERT 시 제품 코드·표시명이 활성 `public.medicines`와 정확히 일치해야 저장된다. 기존 기록은 삭제하거나 변경하지 않는다. 인증·동의·반경·소유권 체크는 기존 RPC에 유지된다. 새 trigger 함수는 SECURITY INVOKER·빈 search_path, PUBLIC/anon/authenticated EXECUTE 회수로 구성한다.
- **계약/검증:** API MedicineItem에 productCode 필수 명시. Flutter196개·analyze·format 통과. 오타/미선택/선택 후 수정/OCR 미확인·정상 선택 문의/기존 기능 회귀 포함. 원격 rollback 검증에서 코드 누락·가짜 코드·이름 불일치·비활성 품목·live 미확인 이름5건 거부와 정상 demo/live 저장 확인. 기존 demo inquiry 및 staff response bridge SQL 검증도 새 코드 fixture로 모두 통과·rollback. 실제 사용자 데이터·테스트 권한/증빙 변경은 남기지 않았다.
- **자료 경계:** 현재 22,045품목 카탈로그는 심평원 약제급여목록표 기반이다. 활성 기준정보 일치 검증은 최신 식약처 허가/취소 상태의 실시간 검증과 다르며 허가 확인 완료라고 표시하지 않는다. 카탈로그 미수록은 약품 부존재를 단정하지 않고 미확인으로 안내한다. 품목 허가 상태 연동은 별도 데이터 보강이 필요하다.
- **보안 점검:** Supabase advisors에서 새 trigger 관련 경고 없음. 기존 비노출 증빙 RLS 무정책·공개 count SECURITY DEFINER·인증 RPC SECURITY DEFINER·유출 암호 방지 설정 관련 알림은 기존 별도 검토 항목이며 이번 수정에서 임의 권한 변경하지 않았다.

- **빌드/설치 상태:** iOS release19.7초/61.7MB·codesign 검증 통과. devicectl 제한 환경 초기화 시간 초과는 제한 밖 재조회로 해소했지만 GreenVision 설치4000/connection reset 실패. 잠금 해제·케이블 재연결 요청 후 설치 대기. 설치 성공으로 기록하지 않는다. 로그 `/private/tmp/yakri-medicine-identity-tests.log`, `/private/tmp/yakri-medicine-identity-ios.log`, `/private/tmp/yakri-medicine-identity-install.json`.

- **후속 무선 적용:** 사용자 요청으로 wireless details 재확인(localNetwork/paired/connected), 케이블 재연결 없이 최신 수정 릴리즈 설치sequence3752·실행PID25255 성공. 위 설치 대기 상태 해소. 실제 `타이레눌` 입력·제품 선택·수정 해제는 사용자 기기 QA 대기. JSON `/private/tmp/yakri-wireless-details.json`, `/private/tmp/yakri-medicine-identity-install.json`, `/private/tmp/yakri-medicine-identity-launch.json`.


## 약국 선택 자동 스크롤이 최하단으로 갔다가 되돌아옴 (2026-10-07)

- **사용자 보고:** 실기기에서 선택 후 끝까지 스크롤된 다음 화면에 맞게 되돌아오는 움직임이 보였다.
- **확인한 구조:** 반경 화면은 지연 배치 ListView였고, 선택 카드가 삽입된 첫 프레임의 maxScrollExtent를 animateTo 목표로 삼았다. 이 값은 미배치 자식 높이를 추정하므로 이후 실제 배치/길이 변경 시 끝 위치 보정이 발생할 수 있었다. 이전 테스트는 최종 버튼 노출만 확인해 중간 역방향 이동을 검사하지 않았다.
- **수정:** 유한한 반경 화면 요소를 SingleChildScrollView/Column으로 실제 배치한다. GlobalKey로 문의 버튼의 렌더 위치를 구하고 RenderAbstractViewport.getOffsetToReveal로 필요한 이동량만 계산한다. 버튼 아래16px 여유를 포함해 버튼 노출 위치에서 멈추고 스크롤 경계를 clamp한다. 버튼이 이미 보이면 추가 이동하지 않는다. 선택 요청 번호로 이전 프레임의 요청을 무효화하며 모션 줄이기에서는 동일 목표로 jumpTo한다.
- **재발 방지:** 자동 이동을 프레임별로 샘플링해 단조 증가·역방향 보정 없음, 페이지 끝 미도달, 완료 후1초 위치 유지, 버튼 실제 터치·선택 대상 저장을 검증한다. 390x844/430x932 및 320x740 글자2배·모션 줄이기 조건을 포함한다. 실기기 모션 외관은 별도 확인한다.

- **검증 결과:** Flutter198개·analyze·format 통과. 위4가지 화면/모션 조합에서 프레임별 역방향 이동 없음·페이지 끝 미도달·1초 안정 유지 확인. 새 전체 배치로 드러난 좁은 반경 카드 제목/체크 Row 넘침은 Wrap으로 보완했다. 로그 `/private/tmp/yakri-scroll-settle-tests.log`.

- **기기 적용:** iOS release20.5초/61.7MB·서명 통과. GreenVision localNetwork/paired/connected 확인 후 무선 설치sequence3760·실행PID25304 성공. 로그 `/private/tmp/yakri-scroll-settle-ios.log`, `/private/tmp/yakri-scroll-settle-install.json`, `/private/tmp/yakri-scroll-settle-launch.json`. 실제 외관은 사용자 QA 대기.


## 긴 등록명이 한 줄 입력창에 들어가 가독성이 낮음 (2026-10-07)

- **사용자 보고:** 타이레놀 선택 후 제형·성분·규격을 포함한 전체 등록명이 TextField 한 줄에 들어가 앞부분이 밀리고 내용을 읽기 어려웠다.
- **수정:** 선택 전 입력창은1~3줄로 줄바꿈한다. 선택 후에는 입력창과 후보 목록 대신 선택 약품 카드를 표시한다. 첫 괄호 전 주 제품명을 제목으로 표시하고 나머지 등록명 정보를 들여쓴 별도 텍스트로 둔다. `_(...)` 규격 구분은 줄바꿈으로 표시하며 성분·규격·제조사 필드도 각각 표시한다. 검색 후보에도 같은 이름 표시 컴포넌트를 적용하고 부가정보2줄 생략을 없앴다.
- **식별 경계:** 서방정/8시간 등 제형 표현은 제목에 그대로 남긴다. 이 분리는 UI 표시 전용이며 원본 displayName/productCode를 변경하지 않는다. 문의 RPC에는 전체 원래 이름과 코드가 전달된다. `약품 다시 검색`은 이전 검색어를 복원하고 선택 확인 상태를 해제해 재선택을 요구한다.
- **검증:** Flutter202개·analyze·format 통과. 주 이름/성분/규격 보존, 320px 글자2배 라이트/다크 표시, 긴 실제 형식 선택→문의 초안 원본 이름/코드 보존, 다시 검색 후 입력 수정 시 문의 잠금 포함. 실제 기기 외관은 설치 후 사용자 확인한다.
- **수정:** `medicine_search_screen.dart`, `widgets/medicine_catalog_name.dart`, 관련 위젯·포맷 테스트. 서버/API/약품 원본 데이터 미변경.

- **기기 적용:** iOS release20초/61.7MB·서명 통과. GreenVision 무선 설치sequence3768·실행PID25370 성공. 로그 `/private/tmp/yakri-medicine-name-layout-tests.log`, `/private/tmp/yakri-medicine-name-layout-ios.log`, 설치/실행 JSON 동일 접두사. 실제 외관 사용자 QA 대기.


## 약품 검색 중 문의 버튼이 키보드 위로 올라옴 (2026-10-07)

- **증상:** 약품명 입력 중 하단 `주변 약국에 문의하기` 버튼이 키보드 바로 위에 따라 올라와 검색 결과 공간을 줄였다.
- **원인:** `bottomNavigationBar`에 `MediaQuery.viewInsets.bottom`만큼 수동 패딩을 넣어 키보드 높이만큼 액션을 올리고 있었다. 기존 위젯 검사도 키보드 위 노출을 기대했다.
- **수정:** `medicine_search_screen.dart`에서 실제 키보드 inset이 양수이면 하단 액션 전체를 생략한다. inset이0으로 복귀하면 기존 위치에 다시 표시한다. 약품 선택 시 unfocus와 확인된 약품만 문의 가능하게 하는 규칙은 유지했다. 선택 전·선택 전용 경로도 같은 표시 조건을 사용한다.
- **검증:** 해당 화면 위젯7개·전체Flutter203개, format/analyze 통과. 키보드 표시 중 버튼 없음, 결과 선택 후 키보드 닫힘까지 숨김 유지, 닫힌 뒤 하단 활성 버튼 복귀·문의 화면 이동, 미선택 닫힘 시 비활성 복귀, 재열기·검색어 보존을 검사했다. 전체 테스트 최초 시도는 샌드박스 로컬 소켓 권한으로 실패했으며 허용 후 재실행 통과. 로그 `/private/tmp/yakri-keyboard-action-tests.log`.
- **기기 적용:** iOS release23.1초/61.7MB·codesign 검증 통과. GreenVision 설치sequence3776·실행PID25420 성공. `/private/tmp/yakri-keyboard-action-install.json`, `/private/tmp/yakri-keyboard-action-launch.json`.
- **남은 확인:** 실기기에서 검색창 입력→키보드 위 버튼 없음→결과 선택→키보드 닫힘→하단 문의 버튼 복귀, 화면 이동·다시 검색 시 외관을 확인한다. 실기기 입력 애니메이션을 직접 확인한 상태는 아니다.


## 앱 내부 언어 선택과 스플래시 언어 복원 (2026-10-08)

- **요구:** 기기 언어를 기본으로 따르되 설정 탭에서 한국어/English를 선택하고, 한국어 스플래시는 약리·영어는 YakRi를 표시한다.
- **구현:** 도메인 enum→SharedPreferences Repository→LanguageController/InheritedScope→루트 MaterialApp.locale·공식 Flutter delegates/ARB 구조를 추가했다. 저장된 선택을 main에서 먼저 복원해 첫 Splash 프레임에 적용한다. 수동 언어는 기기 변경보다 우선하며 System은 한국어 기기ko/나머지en으로 해석한다. 저장 실패 시 기존 선택을 유지하고 재시도 안내, 잘못된 저장값은System으로 복구한다.
- **UI:** 설정→앱 사용→앱 언어에서3가지 선택. 홈/설정 기본 문구·인사·탭, 언어 화면·스플래시에 ARB 문자열 적용. 기존 모션/테마·로그인·현재 경로는 유지된다. 작은 영어 화면의 활동 제목/바로가기 Row는 Expanded/Flexible로 보완했다.
- **범위:** 인증/계정·검색/문의·OCR·담당자 업무 등 일부 문구는 아직 한국어다. 언어 화면에 일부 화면이 한국어로 남는다는 안내가 있다. 공식 약품명·세부정보·약관 원문은 임의 번역하지 않는다. 전체 앱 영어 번역 완료로 표시하지 않는다. 추가 범위는 [제품 계획](PROJECT_PLAN.md#앱-언어-선택-2026-10-08) 참조.
- **검증:** Flutter210개·analyze·format 통과. 언어 선택→현재 화면/홈 반영·재로그인 불필요, 저장 복원/잘못된 값/쓰기 실패, 기기 변경 추종/수동 우선, Korean/English Splash 첫 프레임, 320px 글자2배 영어/언어 선택 검증. 기존 한국어 테스트는 Korean 기기 fixture를 명시하고 언어별 테스트는 각 OS locale을 변경한다. 국제화 delegates로 한국어 뒤로 툴팁이 실제 번역돼 기존 테스트도 수정했다.
- **패키지:** flutter_localizations SDK·intl0.20.3·gen-l10n 적용, unrelated package upgrade 없음. 초기 제한 환경 pub get DNS 실패는 승인된 네트워크 접근으로 재실행해 해결했다. 구조는 [Flutter 공식 문서](https://docs.flutter.dev/ui/internationalization)를 확인했다.

- **빌드/기기:** iOS release22.8초/62.1MB·codesign 통과. Android debug21.8초 성공(SDK XML 버전 경고 있으나 빌드 통과; 실제 Android 기기 QA 아님). GreenVision wired/paired/connected 확인 후 설치sequence3816 성공. 실행은 기기 잠금 오류10002/Locked로 미확인. 실제 언어 전환·저장 재실행은 사용자 확인 대기. 로그 `/private/tmp/yakri-app-language-tests.log`, `/private/tmp/yakri-language-ios.log`, `/private/tmp/yakri-language-android.log`, 설치/실행 JSON 동일 접두사.


## 로그인·회원가입 모드 전환이 즉시 바뀜 (2026-10-08)

- **원인:** 모드 bool에 따라 Scaffold AppBar·본문 패딩·가입 추가 항목을 즉시 삽입/제거했다. 폼 Column의 key도 모드마다 바뀌어 공유 입력칸 Element가 교체됐다.
- **개선:** 상단 뒤로 버튼 공간·본문 상단 간격을 기존 contentSwap/slide 토큰으로 보간한다. 제목·설명에는 기존 fade-through/slide, 회원가입 추가 필드에는 공통 ExpandablePanel의 높이·투명도·slide 한 타임라인을 적용한다. 이메일·비밀번호 폼 key는 고정해 Element와 컨트롤러 값을 유지하며 모드 변경 시 키보드 포커스를 정리한다. 닫히는 가입 항목의 포인터/접근성은 제외한다.
- **접근성/검증:** 모션 줄이기에서는 움직임을 건너뛴다. 초기 구현의 AnimatedSize duration0은 현재 SDK에서 performLayout 중 재변경 오류를 재현해, reduced motion에서는 AnimatedSize 자체를 사용하지 않는 경로로 수정했다. Flutter213개·analyze·format 통과. 중간 프레임 fade/높이 변화, 공유 이메일 Element 동일성/이메일·비밀번호 보존, 가입→로그인 복귀, 모션 줄이기, 320px 글자2배 빠른 반전 검증. 기존 로그인·가입·동의·이메일 인증 회귀 포함.
- **범위:** AuthScreen·위젯 테스트 변경, 인증 Repository/API/계정 정보 미변경. 실제 모션 외관·키보드 전환은 기기 QA에서 확인한다.

- **빌드/기기 적용:** iOS release21.2초/62.1MB·codesign 및 Android debug7.7초 통과. GreenVision wired/paired/connected 확인 후 설치sequence3824·실행PID27493 성공. 실제 모션/키보드 QA는 사용자 대기. 로그 `/private/tmp/yakri-auth-motion-tests.log`, `/private/tmp/yakri-auth-motion-ios.log`, `/private/tmp/yakri-auth-motion-android.log`, 설치/실행 JSON 동일 접두사.


## 라이트 로그인 화면에서도 구형 다크 브랜드 이미지 표시 (2026-10-08)

- **원인:** 인증 화면만 `yakri-brandmark.png` 구형 검은 배경 이미지를 고정 사용했다. 기기 홈 아이콘의 appearance 설정과 별개인 앱 내부 Image.asset이었다.
- **수정:** Theme.of(context).brightness 기준으로 기존 승인 `app_icon_light.png`/`app_icon_dark.png`를 선택한다. 이미지 자체는 수정하지 않고 pubspec에 두 에셋을 등록했다. 로그인/가입 모두 같은 헤더를 사용한다. 화면용36px 크기에 맞춰 DPR 기반 디코딩 크기를 지정한다.
- **검증:** Flutter214개·analyze·format 통과. 라이트→다크 전환·가입 모드 전환·다크→라이트 전환에서 실제 AssetImage 경로 확인. 관련 고정 에셋 사용처는 AuthScreen 한 곳이었다. 실제 외관은 기기 적용 후 사용자 확인한다.

- **기기 적용:** iOS release21.8초/62.3MB·서명·Android debug8.3초 통과. GreenVision 설치sequence3832·실행PID27558 성공. 로그 `/private/tmp/yakri-auth-theme-icon-tests.log`, `/private/tmp/yakri-auth-theme-icon-ios.log`, `/private/tmp/yakri-auth-theme-icon-android.log`, 설치/실행 JSON 동일 접두사.


## 웹 가입 인증의 localhost 복귀와 완료 화면 누락 (2026-10-08)

- **재현:** 사용자 메일 링크가 localhost:3000으로 돌아가고 otp_expired를 표시. 웹 signUp에 emailRedirectTo가 없었고, 원격 Auth Site URL이localhost:3000·허용 주소는 모바일URI뿐임을 config pull로 확인했다.
- **수정:** 명시적 일반/담당자 운영 콜백 지정, 서버 Site URL과 정확한 콜백 허용 목록 수정. 모바일URI·이메일확인 필수·OTP·권한 설정 유지. 재발송 버튼·60초 재시도 제한·만료 안내 추가. 만료된 기존 링크 자체를 재활성화하지 않는다.
- **완료 UX:** EmailVerificationPage에서 서버 getUser의 email_confirmed_at 확인 후 체크 표시·완료 문구·일반/담당자 다음 행동 표시. 확인 중에는 성공 표시 없음. 오류 fragment가 있으면 유효한 기존 로그인과 관계없이 해당 링크의 실패를 안내한다. 세션 없음/미인증/네트워크/15초 지연은 로그인·재발송·재시도 동작 제공. 모션 줄이기와 제목 포커스 적용.
- **운영 확인:** config diff 재조회 및 무효 진단 토큰 HTTP302에서 일반·담당자 운영URL과otp_expired 확인. 실제 사용자 토큰 사용·메일 발송·자동 인증 우회0건. Chrome에서 만료 안내/재발송 버튼과 담당자 가입 화면의 실제 AX 상태를 확인했다. 성공 화면은 자동 테스트로 확인했으며 새 실제 메일 클릭 왕복은 사용자 QA로 남긴다.
- **검증:** 웹103개 테스트·TypeScript·Vite build·신규 파일Prettier·git diff --check 통과. 로그 `/private/tmp/yakri-auth-completion-tests.log`, `yakri-auth-completion-build.log`. 서버 설정 원본은 접근 제한 임시 폴더에 보존하고 비밀값을 코드/문서로 복사하지 않았다.
- **공식 근거:** https://supabase.com/docs/guides/auth/redirect-urls 및 https://supabase.com/docs/reference/javascript/auth-resend. 변경 전 changelog의 관련 Auth 항목 확인. self-hosted 전용 외부주소 변경은 이번 hosted 프로젝트에 적용하지 않는다.

## 웹 약국 담당자 회원가입 진입 없음 (2026-10-08)

- **원인:** 웹 StaffWorkspacePage는 로그인과 앱 등록 안내만 제공했다.
- **수정:** 약국포털에서 `#/pharmacy-signup` 진입 추가. StaffEnrollmentPanel에서 가입·로그인·메일 재발송·필수 약관 확인·약국/증빙 등록·pending/반려/권한 연결 대기 표시. 등록 후 원문 번호 입력 제거. 화면·Repository는 기존 서버 계약을 사용하며 변경된 DB스키마/권한 없음.
- **검증:** 동의 전 가입/증빙 접수 차단, 인증 대기 상태, pending 접수·마스킹, 승인 전 문의 조회0회, approved 등록만으로 권한 획득 불가, RPC 매개변수·담당자 callback 테스트 통과. 원격 함수2개와 신청/비공개 증빙 테이블RLS·anon조회/클라이언트직접insert차단을 읽기전용 조회로 재확인했다. 실제 번호·실사용자 등록은 제출하지 않았다.
- **후속:** 실제 담당자 메일 인증 → 등록 → 운영자 자격/소속 검토 → 업무 권한 연결 → 두 계정 문의 왕복. 수집·보관 최종 운영 정책은 기존 출시 체크리스트 범위 유지.

## 웹 로고가 테마와 불일치 (2026-10-08)

- **원인:** 헤더와 파비콘이구형 검은 배경 yakri-brandmark.png를 고정 사용했다.
- **수정:** 기존 승인 앱의라이트·다크 원본을 웹public에복사하고 picture/source와파비콘media로기기색상모드를따르게했다. 기존PWA기본아이콘은라이트로교체하고 서비스워커캐시v24로갱신했다. 원본이미지재디자인없음.
- **검증 범위:** 원본두이미지육안확인·내용일치, 실제운영자산배포확인. 브라우저라이트/다크전체화면전환및실제메일성공UI는사용자와추가확인할항목이다.

- **최종 운영 배포:** https://fb6361d5.yakri-demo.pages.dev (운영 주소 https://yakri-demo.pages.dev). 일반 웹 `#/web`, 담당자 가입 `#/pharmacy-signup`, 인증 콜백 `?auth_callback=1` / `?auth_callback=staff`. 실제 인증 성공은 서버 확인 후에만 표시한다.


## 약국 담당자 가입이 번호 입력만으로 진행됨 (2026-10-08)

- **요구/기존 상태:** 일반 이메일 가입 뒤 숫자 형식만 확인해 pending 증빙을 접수했다. 실제 면허·사업자 공식 조회는 없었다. 번호만 넣고 가입 신청이 진행되는 흐름을 사용자 요청으로 보강했다.
- **공식 연결:** 사용자 제공 사진의 국세청 키를 로컬 OCR로 읽어 서버 secret에만 저장했다(원문 출력/코드 저장 없음). 공식 swagger의 POST validate, b_no/start_dt/p_nm/b_nm/b_adr, valid01/active01을 확인했다. 존재하지 않는 공식 예시 번호로 공급자 APIHTTP200/valid02 연결 검증, 배포된 Edge에는 가짜 번호HTTP422/business_mismatch 확인. 실제 정상 약국의 번호·대표자·개업일자 조회는 아직 사용자 QA가 필요하다.
- **앱:** 약국 담당자 회원가입은 필수 사업자 정보·조회 동의를 받고 조회 통과 전에 signup 버튼을 잠근다. 이메일/입력/유형/모드 변경과 유효시간 만료는 확인을 무효화한다. 늦게 온 다른 이메일 조회 결과는 무시한다. 가입 의도를 인증 요청 전에 저장해 첫 로그인 게이트와 경쟁하지 않는다. 일반 사용자 가입에는 이 절차를 적용하지 않는다.
- **서버:** 활성 공개 약국 이름/주소 대조 후 국세청 입력 일치·계속 사업을 확인한다. 비공개 암호화 번호/이메일·HMAC 인덱스로1시간 티켓을 발급한다. 대표자·개업일자는DB/로그에 저장하지 않는다. 신청RPC는 확인된auth이메일·동일약국·미만료/미사용 기록을 강제한다. 사업자 증빙 번호를 바꾸면 차단한다. 미검증 기존pending은 조회 후에만 업데이트한다. 번호/이메일을 화면이나 응답에 그대로 반환하지 않는다.
- **접근/정리:** API 키는NTS_API_KEY 서버secret만 사용한다. 기록 helper는service_role만 실행, private schema/tables는일반사용자 접근 불가. 이메일/IP 가명키/전체 조회 한도 및5분 Cron의 만료 티켓·1일 지난 가명 한도 기록 삭제. auth 계정 삭제 트리거로 확인티켓도 제거한다. 사업자 확인은 면허·실제소속 승인과 구분하며 권한을 자동 부여하지 않는다.
- **검증:** Flutter217·analyze/format·Deno10·check 통과. 원격rollback에서 ACL/이메일 소유권/마스킹/번호 불일치/만료/1회소비/pending/조회한도/계정삭제 확인. 기존 staff response bridge도 새 trusted fixture로통과. 테스트의정상조회는명시적Mock/관리자fixture이며 실제국세청정상약국조회라고표시하지않는다. 기존운영자권한은최종실제면허확인을뜻하지않는다.
- **남은 확인:** 실제 정상약국정보→조회→이메일확인→증빙신청·면허/소속 공식검토와 승인관리 UI, 웹 담당자 등록에동일조회 UI 연결. 기존 웹/API의미조회신청도서버에서차단된다.
- **자료:** [국세청 API 안내](https://www.data.go.kr/data/15081808/openapi.do), [공식 swagger](https://infuser.odcloud.kr/api/stages/28493/api-docs?1728017570963). 개인서비스키·실제사업자번호·대표자명을문서에기록하지않는다.

- **빌드/배포 상태:** iOS release20.5초/62.4MB·codesign 통과. 신규Edge ACTIVE v1, DB migration3건/정리Cron 활성. 키 임시파일은 서버secret저장 후 제거, 사용자 원본사진은 유지. GreenVision paired이나 tunnel unavailable로 설치 대기. 실제 정상 약국의 양성 조회·기기 흐름은 미확인.

- **후속 설치 시도:** 사용자 같은Wi-Fi 응답 후 GreenVision 재조회도 paired/transport none/tunnel unavailable였다. 설치4016 요청 상태 불충족으로 실패, 최신 직원사업자검증 빌드 설치는 미완료. 잠금 해제·앱 실행 유지/필요시 케이블 연결 요청. Android debug7.5초 빌드 통과. 로그 `/private/tmp/yakri-staff-business-ios.log`, `/private/tmp/yakri-staff-business-android.log`, `/private/tmp/yakri-staff-business-install.json`.

- **재연결 적용:** 사용자 재연결 후 최신 사업자 확인 가입 빌드 설치sequence3840·실행PID29584 성공. 이전4016 설치 대기 해소. 실제 정상 약국 등록증 정보 조회·가입/증빙 신청은 사용자 QA 대기. 설치/실행 JSON `/private/tmp/yakri-staff-business-install.json`, `/private/tmp/yakri-staff-business-launch.json`.


### 일반 사용자 문의 상태 변경 경로 제거 (2026-10-08)

이전 프로젝트 데모 `내 문의`에 소유자 수신 확인 버튼과 `receive_demo_inquiry` 실행 권한이 남아 있었다. 담당자 전용 요구에 따라 소유자 화면에서 버튼·Repository 메서드를 제거하고 서버 실행 권한도 철회했다. 본인 상태 조회와 취소는 유지한다. 승인 담당자는 `receive_demo_operator_inquiry`와 `respond_demo_inquiry`를 사용하며 서버 권한 검사를 거친다. `staff_only_receipt.sql`의 합성 계정 롤백 검증으로 일반 계정 차단·승인 담당자 성공·철회 후 차단을 확인했다.

공유 테스트 fake에 추가한 `pending` 필드가 가입 테스트의 `Completer<DateTime>`와 충돌했으므로 문의 조회용 필드는 `pendingInquiries`로 분리했다. 전체 Flutter 회귀 검사를 다시 실행해 통과했다.


### 한국어 회원가입 로고 옆 이름이 영문으로 남음 (2026-10-08)

앱의 한국어 `appName`은 이미 ‘약리’였지만 인증 화면의 브랜드·안내 문구가 `YakRi` 문자열을 직접 사용했다. 본문·상단 브랜드와 이름이 들어간 가입/로그인 안내를 공통 언어 설정으로 연결했다. 로그인/가입 모드의 이름 검사는 직접 문자열 대신 앱 언어의 `appName`을 기준으로 유지한다. 회원가입 스크롤 상단 전환은 실제 로고 위치를 측정하며 작은 화면·2배 글자·라이트/다크·역스크롤·동작 줄이기를 위젯 테스트로 검사한다.


## 사업자 확인만으로 약사 신청을 대신할 수 있음 (2026-10-09)

- 증상: 사업자/개설/면허 증빙 중 하나를 고르는 기존 폼으로는 사업체 확인과 개인 약사 자격을 구분하지 못했다. 신청 접수는 있었으나 운영자 검토 화면과 실제 권한 연결 흐름이 없었다.
- 원인: 사업자 조회·암호화 번호 접수·프로젝트 운영자 권한만 연결되어 면허/본인/소속 확인이 독립된 승인 절차가 아니었다.
- 해결: 이름·면허번호·면허/소속 자료를 별도 동의 후 접수하는 RPC·비공개 파일·웹 관리자 검토/승인/반려/철회를 구현. 기존 번호-only RPC의 사용자 실행을 철회하고 약국별 소속 승인 권한을 서버에서 검사했다.
- 검증: Flutter226·웹111·Deno6, 원격 합성 SQL 권한/증빙/마스킹/범위/철회/세션/동시검토 검증 rollback. 실제 면허 진위는 운영자가 확인하며 자동 조회와 구분한다. 배포·QA 근거는 [보고서](reports/PHARMACIST_MANUAL_REVIEW_2026-10-09.md).


## 로그인 상태에서 운영자 홈으로 돌아갈 수 없음 (2026-10-09)

일반 사용자 화면 전환 후 로컬 patientMode가 유지되어 운영자/약국 업무 재진입 버튼이 없었다. 내 계정에 현재 서버 역할별 재진입 액션을 추가하고 진입 전 권한·계정 동일성을 다시 검사했다. 앱·웹은 각각 로그인 세션을 유지한다. Flutter236·analyze·iOS/Android·철회 후 재진입 차단 테스트 통과. [검증 기록](reports/PHARMACIST_MANUAL_REVIEW_2026-10-09.md#로그인-유지-중-업무-화면-재진입-보완-2026-10-09) 참조.


## 관리자 로그인 기본 화면이 일반 웹으로 열림 (2026-10-09)

웹의 일반 로그인 패널은 역할을 확인하지 않고 검색 접근을 열었다. 서버 역할 확인 후 관리자/담당자 기본 홈으로 이동하도록 수정했다. 관리자 설정에서 선택한 일반 모드만 계정별 세션 예외로 허용하고 재로그인하면 예외를 지운다. 앱 관리자 홈의 직접 일반 전환 버튼도 설정으로 옮겼다. Flutter237·웹116·analyze/TypeScript·iOS/Android 검증 통과. [적용·QA](reports/PHARMACIST_MANUAL_REVIEW_2026-10-09.md#관리자-로그인-기본-홈과-설정-전환-2026-10-09) 참조.


## 앱 관리자 검토가 외부 웹으로 이동함 (2026-10-09)

관리자 홈의 CTA가 브라우저를 열어 앱·웹 재로그인이 필요했다. 동일 RPC·권한 검사로 네이티브 목록/상세/비공개 증빙 사진·PDF·검토 결과 저장 화면을 연결했다. 기존 테마·모션·반응형 컴포넌트를 재사용하고 원문정보/이미지55초 및 앱 이탈 숨김을 적용했다. Flutter247·analyze·두 테마/승인 조건/권한거부·PDF 실제 메모리 렌더·원격SQLrollback·iOS/Android 통과. [실기기 적용 및 남은QA](reports/PHARMACIST_MANUAL_REVIEW_2026-10-09.md#앱-내부-관리자-검토-ui-2026-10-09-pf-04).


## 관리자 홈에 가입 검토만 있고 운영/CS 관리가 없음 (2026-10-09)

역할별 홈과 가입 검토는 있었으나 문제 문의·약국 접수/응답 중지·고객지원 처리가 빠져 있었다. 실제 현황과 문의/약국/CS/운영 이력 모듈을 네이티브로 연결하고 DB 트리거·권한·사유/충돌 검사를 적용했다. CS는 본인 격리·별도 동의·암호화·답변 이력으로 제공한다. Flutter251·원격 합성 SQL rollback·iOS/Android 검증 통과. [구현/QA](reports/ADMIN_OPERATIONS_2026-10-09.md).


## 약국 담당자 문의함이 임시 평문 목록처럼 보임 (2026-10-09)

역할·응답 현황·필터·긴 설명·로그아웃이 같은 위계로 이어져 빈 상태와 실제 업무 조작을 구분하기 어려웠다. 공통 테마의 역할 배너·현황/문의/빈 상태 카드와 상단 업무 메뉴로 재구성했다. 기존 권한/전송 조건은 유지하며 Flutter253·라이트/다크/큰 글자·iOS/Android·GreenVision/Simulator 설치·Device Hub 실제 빈 화면 확인. [변경/QA](reports/STAFF_WORKSPACE_UX_2026-10-09.md).


## 약국 계정 연결신청을 약품 문의 전송으로 오해함 (2026-10-09)

- 제보: 관리자 계정으로 웹에서 약국 신청 후 프로젝트 담당자 앱에 도착한 문의가 없었다.
- 실제 상태: 해당 사용자의 약품 문의는 demo_inquiries/일반 inquiries 모두0. 캡처는 #/pharmacy의 ‘약국 계정 연결 요청’이고 pharmacy_claim_requests에 연결신청1건 pending으로 실제 저장돼 있었다. 새 staff_registration_requests(면허/소속 신청)과도 별도인 기존 경로다. 연결신청 미저장/문의함 수신 장애로 판단하지 않는다.
- 조치: 웹 제목을 ‘약국 계정 연결 신청을 접수했어요’로 명확히 하고 약품 문의가 아니며 담당자 문의함으로 전송되지 않는다는 안내·앱 전송 절차를 추가했다. 데이터·권한·승인 상태는 바꾸지 않았다.
- 검증: 웹116·TypeScript/Vite build·diff 통과 및 웹 배포. 실제 QA 문의는 일반 사용자 앱에서 검증 약품/주변 약국 선택→최종 문의 보내기→접수 완료/문의ID 확인 후 다른 담당자 계정에서 확인해야 한다. 웹 일반 페이지는 현재 조회이며 실제 약품 전송 기능은 후속이다. 기존 약국 연결신청을 최신 관리자 면허 심사와 통합할지 정책/운영 범위는 별도 후속이다.

## 모의 약국을 관리자 승인 전에 연결한 문제 (2026-10-09)

- 증상: 시연 연동 준비 중 승인하지 않은 다울약국이 담당자 선택 목록에 연결됨.
- 원인: 기능 구현 허용을 개별 신청 승인으로 해석하고 연결 데이터를 미리 생성함.
- 해결: 즉시 연결 해제·검토 대기 유지. 서버 승인 상태/활성 관리자 세션/명시 확인을 강제하고 직접 connector 실행권한 철회. 승인 전 발신/수신 목록은 숨김.
- 검증: 원격 pending·문의0건·연결 비활성 확인. 승인 전 차단 및 승인 후 임의 이름 문의 왕복 SQL rollback, 웹 승인 체크 테스트 통과.
- 재발 방지: 시연 환경 준비와 개별 신청 승인은 분리한다. 실제 검토/승인은 운영자가 UI에서 수행한다. [전체 기록](reports/PROJECT_PHARMACY_DEMO_2026-10-09.md).

## 웹 연결 신청이 앱 관리자 가입 검토에 표시되지 않음 (2026-10-09)

- 증상: 웹 신청 접수 완료인데 관리자 목록/홈 대기는 0, 웹 관리자는 인증 확인 로딩에 머무름.
- 원인: 웹 claim과 증빙 기반 staff 신청 조회·집계가 분리되어 앱에서 claim 조회 누락. 인증 상태 이벤트 중복 초기화 및 상한 없는 대기도 확인.
- 해결: 앱 claim 검토 연결/홈 집계 포함, 웹 공유 Auth·중복 이벤트 방지·15초 상한/재시도·명확한 목록 제목.
- 검증: Flutter257/웹124, 합성 pending 집계/명시 승인 SQL rollback. 실제 신청은 pending 유지. [전체 기록](reports/ADMIN_WEB_CLAIM_VISIBILITY_2026-10-09.md).


### 웹 브랜드 글자가 붙고 OS 다크에서 밝은 모드를 선택할 수 없음 (2026-10-10)

`.brand`의 -.04em 위에 `.siteShell .brand`의 -.07em이 적용되어 헤더 문자가 과도하게 붙었다. 두 규칙을 공통 .015em 토큰으로 변경했다. 기존 OS-only dark media 팔레트는 루트 data-theme 선택으로 연결하여 기기가 다크여도 화이트를 유지할 수 있게 했다. 헤더의 화이트/다크/기기 설정 선택·저장/복원·탭 동기화·저장 실패 fallback을 검사했다. 로고 이미지도 OS picture media 대신 실제 선택 테마에 연결한다. 운영자 로그인·신청 데이터는 변경하지 않았다.

## portalState 공통 CSS 충돌과 감사 재현 오류 (2026-10-10)

업무용 문의/로딩/로그인에 소개 페이지용2열·큰 제목·최소 높이가 적용되어 비율이 깨졌다. 공통 선택자 범위를 분리하고 최종 업무 스타일로 너비/여백/상태를 통일했다. 권한 거절 후 문의 잔존, dispose 후 늦은 응답, 생성 문서 미포맷, CLI 문서 불일치, 사업자번호 길이 충돌도 재현 근거와 함께 수정했다. [감사 항목별 수정·검증](reports/PROJECT_AUDIT_FIXES_2026-10-10.md) 참조.


### 헤더의 테마 입력창이 내비게이션과 어울리지 않음 (2026-10-10)

화면 테마 select를 상단에서 제거하고 ‘내 정보 → 설정 → 웹 화면 설정’의 세 선택 버튼으로 이동했다. srOnly는 접근성용 숨김 레이블이며 전역 접근성 스타일은 유지했다. 비로그인도 내 정보 메뉴에서 설정에 접근하고, 기존 로그인/역할별 업무 링크는 같은 메뉴에 유지한다. 테마 저장 로직은 재사용하며 계정 권한에는 영향을 주지 않는다. 메뉴 복귀·Escape 닫기·선택 상태 및 헤더 로고 동기화를 자동 검사했다.


### 웹 브랜드 이름의 한국어·영어 선택 (2026-10-10)

헤더 YakRi 문자열을 공통 브랜드 표시 언어 상태에 연결했다. 기본은 약리, English 선택은 YakRi이며 재방문/탭 동기화/저장 차단 fallback을 검사한다. 브랜드 표시 언어 버튼은 기존 웹 설정 내부에 두고 상단에는 새 입력창을 추가하지 않는다. 앱의 표시 방식과 대응하지만 앱 로컬 설정과 웹 브라우저 설정이 서버 계정으로 동기화되는 기능은 포함하지 않는다.


### THE PROBLEM 내용이 아래로 처지고 목록 시작선이 달라 보임 (2026-10-10)

사용자 캡처의 소개 문제 섹션을 현재 CSS·Git 저장본·9/24 리팩터링 전 보관 README와 대조했다. 가장 이른 해당 규칙 기록은2026-09-25 `deb2be6` 저장본이며 `.introProblemGrid`의 `align-items:end`와 `margin-top:clamp(94px,15vw,220px)`가 이미 존재했다. 제목은 shared clamp(58px,7vw,112px)로 여러 줄이 되므로 아래 기준 정렬이 상대적으로 짧은 오른쪽 목록을 더 아래로 밀었다. 최근 테마/헤더 diff는 해당 grid 값을 변경하지 않았다.

시작선 정렬로 변경하고 상단 간격48~96px·제목48~96px·섹션 최소 높이640px·tablet gap40px로 보완했다. 스크롤 효과는 그대로다. 헤더는 심볼만 남기고 desktop40/mobile34px로 확대했다. CSS/문서·TypeScript·기존 웹149+언어6=155개 회귀를 검사한다. Chrome 화면 확인은 사용자 동시 조작으로 중단되어 최신 외관 비교는 추가 확인 대상이다. 실제 렌더 완료를 자동 테스트 결과로 대신 주장하지 않는다.


## 2026-10-11 — 완료 응답 미복원·웹 취소 부재·사진 무한 대기

담당자 화면이 로컬 draft만 표시해 새로고침 뒤 저장 응답이 사라져 보였다. 완료 건은 서버 응답으로 표시하고 수정 컨트롤을 비활성화했다. 기존 본인 취소 RPC를 웹 두 화면에 연결하고 수신 경합을 재조회한다. 문의함 유효시각을 추가했다. 사진 목록·이미지에는10초 제한/재시도를 추가했다. 웹166·타입/빌드/포맷 및 배포본 실제 Chrome/Safari 재검사 통과. [상세 근거](reports/LIVE_UI_QA_FIXES_2026-10-11.md).
