# 심평원 약제급여목록 2026-11 원본 비교

확인일: 2026-11-18. 운영 DB는 변경하지 않았다.

- [심평원 2026-11-01 공개용 공지](https://www.hira.or.kr/bbsDummyKR.do?pgmid=HIRAA030014050000&brdScnBltNo=4&brdBltNo=1711): 2026-10-28 정정된 비인가자 공개용 원본을 내려받았다. [공식 첨부](https://www.hira.or.kr/bbs/bbsCDownLoad.do?apndNo=1&apndBrdBltNo=1711&apndBrdTyNo=1&apndBltNo=59). 민감·인가자용 파일은 사용하지 않았다.
- 비교한 10월 원본 SHA-256: `e23ea664c8d397d710c1ff22cdf9a557f3c401da6a621a307e622e2fdd170d64`. 11월 원본 SHA-256: `da8d6c248ef64028d477af8dca8d1c5358d4d0d892c41c37a287e1c064a2ea3a`.
- 공식 XLSX 비교 결과: 22,062행 → 21,498행, 신규 96코드, 목록에서 빠진 660코드, 가격 외 변경 7코드. 빠진 코드는 급여목록상 비교 결과이며 품목 허가 취소·판매 중단 또는 실제 재고 부재를 뜻하지 않는다.
- 11월 원본의 시트명에는 21,434가 적혀 있으나 실제 XML은 헤더 1행을 포함해 21,499행이며 숨김 행은 0개다. 시트명과 데이터 행의 64건 차이 원인은 미확인이다. 두 원본의 구조와 누락 사유에 대한 추가 검토 전 운영 반영을 보류한다.
- 정규화 CSV 21,498행 dry-run 통과, 가격 열 없음. 정규화 SHA-256: `9ba658a9fcd5a03cdeb535991f8bae784e3779f3f24bfd2d848d5f7d31fefe44`. 원본과 상세 산출물은 Git 제외 경로 `scripts/medicine_catalog/data/hira_202611.xlsx`, `scripts/medicine_catalog/output/hira_normalized_202611.csv`, `scripts/medicine_catalog/output/hira_review_202611.json`에 보관한다.
- 다음 조치: 고시의 목록 제외 내역과 시트명 불일치를 확인하고, 공식 원본 및 운영 DB 현 상태를 대조한 뒤 적재 여부를 판단한다. 운영 DB의 현재 버전은 이번에 조회하지 않았다. 다음 공지 확인 목표일: 2026-12-02.
- [2026-219호 국가법령정보센터 원문](https://www.law.go.kr/LSW/admRulLsInfoP.do?admRulSeq=2100000287430)의 부칙에는 일부 신설·변경 사항의 별도 시행일과 특정 삭제 약제의 보험급여 경과조치가 있다. 이것이 비교에서 빠진 660개와 일치하는지는 확인하지 못했다. 따라서 단일 목록 차이만으로 그 품목들의 현재 상태나 적용일을 확정하지 않는다.
