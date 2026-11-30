# YakRi (약리)

## 디자인 목업

<p align="center">
  <img src="docs/images/mockup-patient-app.png" alt="YakRi 환자 앱 시작 화면 목업" height="520">
  <img src="docs/images/mockup-pharmacy-terminal.png" alt="YakRi 약국 단말기 문의 응답 화면 목업" height="520">
</p>

<p align="center">환자 앱 · 약국 단말기 (화면의 데이터는 예시입니다)</p>

## 현재 상태 (2026-10-14 인계 보드 기준)

- 졸업 프로젝트 YakRi 저장소입니다. GWDC AgentGuard와 별도 프로젝트입니다.
- 환자 앱·환자 웹·약국 PWA·문의 API는 개발 구현 단계입니다. 공개 약국 디렉터리와 실제 문의 참여 약국은 구분합니다.
- 증상 기반 제품 검색은 10-01부터 잠정 중단, 홈에서는 `주변 약국 빠르게 찾기`를 제공합니다.
- 공식 낱알 사진 연결과 포장 사진 UI는 구현됐으나 승인된 포장 사진은 0품목입니다.
- 최근 실기기 설치·배포는 [인계 보드](docs/AI_HANDOFF.md), 남은 실기기 OCR·지도·약국 자격/운영·스토어 검증은 [출시 체크리스트](docs/RELEASE_CHECKLIST.md)를 확인합니다.


> **"사용자에게 약을 찾는 길을 잇다"**<br />
> 藥(약)과 里(길/거리)의 뜻을 담아, 처방약 재고·조제 상담 가능 여부를 주변 참여 약국에 동시에 문의하고 사용자가 헛걸음 없이 직접 방문 약국을 선택하도록 돕는 연결 서비스입니다.

## MVP 원칙

- MVP는 처방약 재고·조제 상담 확인에 집중합니다.
- 약국의 수동 응답만 표시하며 자동 재고 판정은 하지 않습니다.
- 응답한 모든 참여 약국을 거리순으로 표시하고 사용자가 직접 선택합니다.
- 가격 비교, 결제, 배송, 자동 약국 추천, 처방전 원본 서버 저장은 제외합니다.
- 최종 조제·대체조제 판단은 현장 약사에게 있습니다.

## 저장소 구조

```text
Yakri/
├── apps/
│   ├── patient_app/       # Flutter 환자용 앱
│   └── pharmacy_portal/   # React + TypeScript 약국용 설치형 PWA
├── backend/supabase/      # 마이그레이션, Edge Functions, 개발용 시드
├── contracts/             # 앱·웹·백엔드가 공유하는 API 계약
├── design/tokens/         # Figma와 코드가 공유하는 디자인 토큰
├── docs/
│   ├── PROJECT_PLAN.md      # 범위, 사용자 흐름, 스프린트 계획
│   ├── ARCHITECTURE.md      # 기술 구조와 데이터 경계
│   ├── TECHNICAL_FEATURES.md # 주요 기술 특징과 데이터 확보 근거
│   ├── LEGAL_COMPLIANCE.md  # 법 준수와 의료 안전 제한 (단일 기준)
│   ├── TROUBLESHOOTING.md   # 문제 원인·해결·재발 방지 기록
│   ├── RELEASE_CHECKLIST.md # 출시 전 남은 작업과 검증
│   └── AI_HANDOFF.md        # 모든 AI의 단일 소통 창구
├── source/기술스택/         # 발표용 기술 로고 SVG와 출처
└── AGENTS.md                # 사람과 AI가 함께 지킬 개발 규칙
```

> 문서별 책임 범위(단일 진실 공급원)는 [`AGENTS.md`](AGENTS.md) 1절을 따릅니다. `docs/LEGAL_GUARDRAILS.md`는 [`docs/LEGAL_COMPLIANCE.md`](docs/LEGAL_COMPLIANCE.md)로 통합된 호환용 안내문입니다.

## 빠른 시작

### 환자용 앱

```bash
cd apps/patient_app
flutter pub get
dart run tool/sync_web_auth_config.dart
flutter run --dart-define-from-file=.env.auth.json
```

먼저 웹의 로컬 공개 연결 설정을 준비합니다. 기존 지도 Native 설정이 있으면 동기화 도구가 파일을 덮어쓰므로 보존 후 복원합니다. 상세는 [환자 앱 README](apps/patient_app/README.md)를 따릅니다.

### 소개 사이트·환자 웹·약국포털

```bash
cd apps/pharmacy_portal
npm install
npm run dev
```

macOS에서는 프로젝트 루트의 `웹 실행.command`를 더블클릭해도 됩니다.

- `http://127.0.0.1:4173/#/` — 아이디어 소개 사이트
- `http://127.0.0.1:4173/#/web` — 환자용 웹 프로토타입
- `http://127.0.0.1:4173/#/pharmacy` — 약국포털

루트 `.env.example`은 설정 이름 참고용입니다. 웹은 `apps/pharmacy_portal/.env.local`에 `VITE_SUPABASE_URL`·`VITE_SUPABASE_PUBLISHABLE_KEY`를, 앱은 Git 제외 `.env.auth.json`에 공개 연결 값을 넣습니다. 루트에 `.env`를 만드는 것만으로 웹·앱에 자동 전달되지 않습니다. 서버 secret/service-role 키는 클라이언트에 넣지 않습니다.

## 작업 시작 전

1. `AGENTS.md`를 읽습니다.
2. `docs/AI_HANDOFF.md`에서 다른 작업과 충돌하지 않는지 확인합니다.
3. 담당 작업을 `진행 중`으로 등록합니다.
4. 구현과 검증을 마친 뒤 같은 항목에 결과와 다음 인계 내용을 남깁니다.
