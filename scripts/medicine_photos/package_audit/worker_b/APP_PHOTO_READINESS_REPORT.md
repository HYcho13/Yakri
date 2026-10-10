# 포장 사진 정리·사용 조건·앱 적용 결과

제 담당 짝수 제조사 12곳, 237품목·241사진 변형을 정리했다. Worker A 수집/검수 원장은 수정하지 않았으며 이번 묶음은 Worker B만 포함한다.

| 제조사 | 품목 | 사진 변형 | 사용 조건 판단 |
|---|---:|---:|---|
| 한미약품(주) | 3 | 3 | 명시적 공개 앱 재사용 허용 근거 미확인 |
| (주)휴온스 | 26 | 26 | 별도 허락 필요 조항 확인 |
| 경동제약(주) | 3 | 3 | 별도 허락 필요 조항 확인 |
| 신일제약(주) | 2 | 2 | 명시적 공개 앱 재사용 허용 근거 미확인 |
| 제일약품(주) | 1 | 1 | 별도 허락 필요 조항 확인 |
| (주)동구바이오제약 | 2 | 2 | 명시적 공개 앱 재사용 허용 근거 미확인 |
| (주)한국파마 | 2 | 2 | 별도 허락 필요 조항 확인 |
| 오스틴제약(주) | 2 | 2 | 별도 허락 필요 조항 확인 |
| 조아제약(주) | 67 | 67 | 명시적 공개 앱 재사용 허용 근거 미확인 |
| (주)유유제약 | 57 | 58 | 별도 허락 필요 조항 확인 |
| 동성제약(주) | 26 | 29 | 명시적 공개 앱 재사용 허용 근거 미확인 |
| 한화제약(주) | 46 | 46 | 명시적 공개 앱 재사용 허용 근거 미확인 |

공식 제품 페이지 12개 및 실제 연결된 약관 7개를 HTTP200으로 확인하고 HTML·해시·관련 조항을 provider_usage_audit.json에 기록했다. 숨겨진 HTML comment의 약관 문구는 판단에서 제외했다. 약관 조사가 끝났다는 의미와 사용 허가를 받았다는 의미는 다르다. 12곳 모두 공개 앱 표시·캐시·크롭 허용이 확인되지 않아 사진권리 승인0이다. 권리 없음 확정이나 법률 자문 결론은 아니다.

휴온스 3품목(라베스토정20mg 200702549/28정, 휴트라돌세미정200712587/30정·500정, 프레가캡슐150mg201109228/30캡슐)은 제품 페이지 보험코드↔MFDS EDI_CODE2026-09-26 스냅샷, 제조사/제품명/함량/제형/포장수량과 원본 사진을 대조했다. identity_approvals.json에 페이지 해시·원천코드·대조 방법을 기록했다. 현재 허가·유통 상태를 보증하지 않는다. 나머지234품목의 최종 대조는 미완료다.

앱 적용 실행: apply_approved_packages.py --apply 결과 appEligibleItems0, appManifestWrittenfalse. 앱 포장 원장0을 보존했다. 기존 앱은 포장 manifest 로딩과 품목코드 결합/UI를 이미 지원한다. 허용 근거 없이 rightsEvidence를 만들어 채우지 않았고, 표시되지 않을 자료를 넣기 위한 앱 재빌드·설치를 진행하지 않았다.

등록 도구는 정확한 itemSeq+imageUrl+원본해시의 품목 검수와 사용 허락을 함께 요구한다. 사진 변경·다른 품목·기간 만료·허용 범위 누락이면 제외하고, 기존 다른 작업자 등록 자료는 유지한다. 크롭 허용이 없으면 원본 전체 표시만 생성한다. 이 도구의 검사는 사람이 권한 문서를 검토하는 일을 대체하지 않는다.

산출물: app_review_bundle.json/CSV, provider_usage_audit.json, provider_usage_status.csv, identity_approvals.json, rights_approvals.json(현재 빈 승인 목록), approved_app_manifest.json(0), app_registration_pending.json(241), app_registration_summary.json, permission_requests/12개 문의 초안과 품목 목록. 사용자 지시대로 업체에 연락하지 않았다.

재개 명령:
```sh
python3 scripts/medicine_photos/package_audit/worker_b/prepare_app_review.py
python3 scripts/medicine_photos/package_audit/worker_b/apply_approved_packages.py --apply
python3 -m unittest discover -s scripts/medicine_photos/package_audit/worker_b -p "test_*.py"
```

서면 허가 또는 공개 이용허락 문서 확보 후 rights_approvals.json에 대상사진·권리주체·증빙파일·허용 범위·확인일·유효기간을 검수 기록해야 앱 적용을 완료할 수 있다. 그 이후 등록된 실자료로 Flutter 테스트·앱 빌드·기기 실행 확인이 필요하다.

검증: Python48테스트·compileall, 기존 Flutter 사진/포장 모델5테스트 통과. 범위 지정diff검사. 앱 실제 새 사진 등록·설치 완료로 보고하지 않는다.
