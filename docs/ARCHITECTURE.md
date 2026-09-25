# Yakri 기술 구조

## 1. 선택한 기술

| 영역 | 기술 | 이유 |
|---|---|---|
| 환자 앱 | Flutter / Dart | iOS·Android 동시 개발과 기존 팀 경험 활용 |
| 약국 화면 | React / TypeScript / Vite PWA | 설치 없이 시작하고 PC·태블릿·모바일에 대응 |
| 백엔드 | Supabase | Auth, PostgreSQL, PostGIS, Realtime, Edge Functions 통합 |
| OCR | 온디바이스 OCR 우선 | 처방전 원본의 외부 전송 최소화 |
| 지도 | 공급자 추상화 후 Naver/Kakao 중 확정 | 국내 주소·길찾기 품질과 교체 가능성 확보 |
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

## 4. 핵심 데이터 초안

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

실제 테이블 생성 전 `contracts/openapi.yaml`과 ERD를 함께 검토합니다.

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
