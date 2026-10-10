# 공식 낱알사진 색인

식약처 e약은요·낱알식별 API 전체 공개 응답으로 앱용 색인을 생성합니다. 인증키·환자 정보는 색인에 포함하지 않습니다. 제품코드와 품목기준코드는 서로 다른 코드이며, 이름을 이용한 자동 교차 매핑은 금지합니다. 낱알식별 `EDI_CODE`의 9자리 보험코드만 공식 연결에 사용합니다. 코드 소유품목이 여러 개면 자동 연결에서 제외합니다.

원천:
- https://www.data.go.kr/data/15075057/openapi.do
- https://www.data.go.kr/data/15057639/openapi.do

사진 HTTP 요청은 앱과 검증 도구 모두 `User-Agent: YakRi/1.0`을 사용합니다. 원천 서버가 기본 Python 요청을 거절해 실제 사진을 없는 것으로 오판하는 일을 방지합니다. `--retry-failed`로 실패 결과만 재검증할 수 있습니다.

사진 URL은 `nedrug.mfds.go.kr`의 HTTPS만 허용합니다. 이미지 signature 확인 성공은 verified, HTTP 429/일시적 통신 문제/아직 검사하지 않은 공식 URL은 pending, 주소 미제공은 unavailable로 보존합니다. pending을 사진 없음으로 바꾸지 않습니다. 429에서 검증 요청을 중단하고 제한이 풀린 뒤 재개합니다. 원본 각인·치수·워터마크를 보존합니다. 현재 사진은 HTTP 다운로드 검증이며 육안으로 2만여 장을 모두 대조한 검수는 아닙니다.

실행:

```sh
python3 scripts/medicine_photos/collect.py --service easy --key-file /local/key.rtf --output /local/easy.json
python3 scripts/medicine_photos/collect.py --service identification --key-file /local/key.rtf --output /local/identification.json
python3 scripts/medicine_photos/verify_images.py --input /local/easy.json --input /local/identification.json --output /local/verification.json --resume
```

키 파일은 Git 밖에 보관합니다. RTF 변환은 macOS textutil을 사용하며 일반 텍스트도 지원합니다. 수집기는 전체 행 수가 일치하지 않으면 결과를 쓰지 않습니다. 이미지 검증은 중간 결과를 저장하며 `--resume`으로 재개합니다. 오류도 확인한 시각의 결과이므로 재검사하려면 별도 출력 파일을 사용합니다.


```sh
python3 scripts/medicine_photos/build_index.py --easy-json /path/easy.json --identification-json /path/identification.json --verification-json /path/verification.json --output apps/patient_app/assets/data/medicine_photos.json --verified-at YYYY-MM-DD
python3 -m unittest discover -s scripts/medicine_photos -p 'test_*.py'
```

입력은 원천 전체 행 배열과 `[{url, validImage}]` 검증 목록입니다. 두 API의 검증 목록을 합쳐 입력합니다. validImage뿐 아니라 status·error도 보존해야 요청 제한과 사진 미제공을 구분할 수 있습니다. 색인은 앱에 포함하므로 갱신 시 앱 release 재빌드가 필요합니다. API 키를 앱에 넣지 않습니다. OCR 이름으로 사진을 찾는 기능은 로컬 검색 후보만 표시하며 처방약을 자동 확정하지 않습니다.
