# Yakri (약리)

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
│   ├── PROJECT_PLAN.md    # 범위, 사용자 흐름, 스프린트 계획
│   ├── ARCHITECTURE.md    # 기술 구조와 데이터 경계
│   ├── TECHNICAL_FEATURES.md # 주요 기술 특징과 데이터 확보 근거
│   ├── LEGAL_GUARDRAILS.md # 법·의료 안전 가드레일
│   └── AI_HANDOFF.md      # 모든 AI의 단일 소통 창구
└── AGENTS.md              # 사람과 AI가 함께 지킬 개발 규칙
```

## 빠른 시작

### 환자용 앱

```bash
cd apps/patient_app
flutter pub get
flutter run
```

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

실제 키는 저장소에 올리지 않습니다. 루트의 `.env.example`을 복사한 뒤 로컬 환경에만 값을 채웁니다.

## 작업 시작 전

1. `AGENTS.md`를 읽습니다.
2. `docs/AI_HANDOFF.md`에서 다른 작업과 충돌하지 않는지 확인합니다.
3. 담당 작업을 `진행 중`으로 등록합니다.
4. 구현과 검증을 마친 뒤 같은 항목에 결과와 다음 인계 내용을 남깁니다.
