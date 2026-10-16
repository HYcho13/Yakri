# YakRi 비즈니스 모델·시스템 구조 정리

> 2026-10-16 기준 저장소 검토. 사업화 성과나 실제 약국 참여를 측정한 보고서가 아니다.

## 이미 있던 자료

- [기술 스택 적용 포스터 SVG](../../source/YakRi_기술스택_적용_포스터.svg)·[PNG](../../source/YakRi_기술스택_적용_포스터.png): 10-14 제작. 기술과 기능의 연결, 웹 시연 QR이 중심이다.
- [기존 시스템 아키텍처 PDF](../diagrams/YakRi_SYSTEM_ARCHITECTURE.pdf)·[PNG](../diagrams/YakRi_SYSTEM_ARCHITECTURE.png): 10-12 구조 요약. 기존 파일은 보존했다.
- [교수님 피드백 요약](PROFESSOR_REVIEW_BRIEF_2026-10-15.md), [약국 파일럿 질문지](PROFESSOR_PHARMACY_PILOT_PACK_2026-10-14.md), [출시 갭 검토](PROFESSOR_RELEASE_REVIEW_GAPS_2026-10-14.md): 수익과 검증 조건을 논의한 근거다.

## 이번 산출물

- [비즈니스 모델 포스터 SVG](../../source/YakRi_비즈니스모델_포스터_2026-10-16.svg)·[PNG](../../source/YakRi_비즈니스모델_포스터_2026-10-16.png): 1400×2050. 기존 기술 포스터의 색과 QR 방향을 이어 받았다.
- [새 시스템 아키텍처 SVG](../diagrams/YakRi_SYSTEM_ARCHITECTURE_2026-10-16.svg)·[PNG](../diagrams/YakRi_SYSTEM_ARCHITECTURE_2026-10-16.png): 2400×1600. [Mermaid 원본](../diagrams/YakRi_SYSTEM_ARCHITECTURE_2026-10-16.mmd)도 함께 둔다.
- [그림 생성 원본](../../scripts/visuals/generate_business_architecture.py): 텍스트·배치·색을 수정한 뒤 SVG를 재생성한다. PNG는 SVG를 렌더링한 검토용 출력이다.

## 비즈니스 모델의 현재 판정

| 요소 | 현재 확인된 범위 | 사업 가설·다음 검증 |
| --- | --- | --- |
| 문제 | 방문 전 약품 확인·반복 문의의 불편을 해결하려는 제품 목표 | 전화·방문 대비 시간·수정 횟수와 헛걸음 감소 여부 측정 필요 |
| 이용자 가치 | 앱에서 촬영/직접 입력→공식 제품 수동 선택→문의와 응답 시각 확인 | 실물 기기 촬영부터 실제 문의 왕복, 사용성 비교 필요 |
| 약국 가치 | 프로젝트 담당자 문의함·품목별 수동 응답 UI 구현 | 실제 약국 업무 시간 감소·참여 의사·운영 책임 검증 필요 |
| 현재 고객·수익 | 졸업 프로젝트 시연. 실제 참여 약국·지불 의사 실측 0건 | 환자 무료 이용, 약국 정액 업무 도구 또는 B2G는 가설 |
| 비용 | 앱·웹·서버·지도·공공데이터 갱신과 운영/검토가 필요 | 실제 운영비, 문의량, 지원·보안 비용 산정 필요 |
| 판매·노출 | 가격·결제·배송·유료 우선 노출·문의 건당 수수료를 현재 모델에 넣지 않음 | 수익 계약은 [법적 기준](../LEGAL_COMPLIANCE.md)과 실제 흐름을 검토 후 결정 |

**권장 검증 순서:** 실제 약국 3~5곳 인터뷰 목표(확보 실적 아님) → 가상 처방전/약봉투로 사용자 실기기 왕복 → 전화 방식과 동일 조건 비교 → 도입·지불 의사와 운영비 확인 → 계약·개인정보·자격 검토. 모든 단계의 결과를 별도로 기록한다. [약국 파일럿 원장](PROFESSOR_PHARMACY_PILOT_PACK_2026-10-14.md)에 실제 접촉 0건으로 기록되어 있다.

## 구조도에서 분리한 경계

1. **기기:** iOS Vision / Android ML Kit가 처방전·약봉투 글자를 읽고 개인정보로 보이는 줄을 제외한다. 원본 사진은 서버에 전송하지 않고 임시파일을 삭제한다. 인식 후보를 사용자가 공식 품목으로 직접 확인한다.
2. **서비스:** Flutter 앱과 React PWA는 Supabase 인증 세션으로 RPC·Edge Functions를 호출한다. 데이터는 PostgreSQL/PostGIS와 RLS, 선택 동의 증빙은 비공개 Storage/감사 경로로 나뉜다.
3. **외부:** 심평원·식약처 기준정보는 검증 후 갱신하며 Kakao 지도/장소 검색과 Cloudflare Pages 배포는 별도다. 지도·기준정보가 실제 약국 재고를 보증하지 않는다.
4. **시연:** 공개 약국 목록, 프로젝트 QA 담당자 수신함, 실제 자격이 검증된 참여 약국을 혼동하지 않는다. 현재 시연 응답은 실제 약사의 재고·조제 답변이 아니다.

제품 범위는 [PROJECT_PLAN.md](../PROJECT_PLAN.md), 계층·데이터 경계는 [ARCHITECTURE.md](../ARCHITECTURE.md), 법적 제한은 [LEGAL_COMPLIANCE.md](../LEGAL_COMPLIANCE.md)를 따른다. [약사법 제24조의2](https://law.go.kr/lsLinkCommonInfo.do?chrClsCd=010202&lsJoLnkSeq=1032074839)와 [제50조](https://www.law.go.kr/lsLinkCommonInfo.do?lsJoLnkSeq=1032073741)는 수익·판매 구조 검토 때 다시 대조한다. 이 자료는 사업 허가나 법률 자문 결과가 아니다.

## 시각·파일 검사

- 새 SVG 2개는 XML 파싱에 성공했고 PNG 크기는 각각 1400×2050, 2400×1600이다.
- PNG를 렌더링해 한글 글자, QR, 카드 경계, 흐름 화살표와 작은 설명의 겹침 여부를 확인했다.
- 실제 사용자에게 포스터를 보여 주어 이해도·글자 크기를 측정하거나 인쇄한 검사는 아직 없다.
