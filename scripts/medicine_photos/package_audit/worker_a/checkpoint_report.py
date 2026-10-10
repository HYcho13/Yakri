"""Write acquisition status without treating candidate files as approved items."""
import json
from collections import Counter
from pathlib import Path

HERE = Path(__file__).parent


def main():
    status = json.loads((HERE / 'summary.json').read_text())
    service = json.loads((HERE / 'service_queue_summary.json').read_text())
    fetch = Counter(r['status'] for r in json.loads((HERE / 'fetch_log.json').read_text()))
    metrics = [
        ('사진 후보 참조', status['candidateReferences'], '원본 URL 참조, 중복 포함'),
        ('정상 이미지 참조', status['validImageReferences'], '이미지 디코딩 확인, 품목 승인과 별개'),
        ('모든 원본 고유 파일', status['uniqueOriginalFiles'], '낱알·범위 밖 사진도 포함'),
        ('포장 사진 수집 후보 고유 파일', status['uniquePackageCandidateFiles'], '현재 범위에서 알려진 낱알·시각 거절 제외. 미검수 사진 포함'),
        ('다운로드된 연결 후보 품목코드', status['downloadedCandidateItemCodes'], '제조사·제품명 대조 후보, 동일성 승인 아님'),
        ('시각 분류 검토 참조', status['visualReviewedReferences'], '다운로드 후 정상 확인된 이미지 참조 전부 시각 분류'),
        ('시각 검토 대기 참조', status['pendingScopedVisualReviewReferences'], '현재 범위에 해당하는 미검수 참조'),
        ('바깥 여백 크롭 제안', status['cropProposals'], '포장·용기 사진의 검토용 좌표. 박스 사진 또는 품목 승인 수가 아님'),
        ('박스가 보이는 검토용 고유 파일', status['visuallyConfirmedBoxPhotoFiles'], '시각 분류만 완료. 중복 제거 파일 수이며 품목 동일성·사용권 미승인'),
        ('포장·용기가 보이는 검토용 고유 파일', status['visuallyConfirmedPackageOrContainerFiles'], '병·튜브·파우치 포함. 승인 품목 수 아님'),
        ('서비스 연결 후보 고유 MFDS 품목', service['candidateMfdsItems'], '낱알·혼합 포장 포함, 확보율 아님'),
        ('크롭 제안 연결 서비스 MFDS 품목', service['proposedPackageMfdsItems'], '함량·수량·권리 확인 전 후보'),
        ('공개 등록', status['published'], '앱·웹·공통 manifest 미수정'),
        ('18,000 고유 품목 목표 중 승인·등록', status['approvedDistinctMedicineItems'], '품목 동일성·사진 사용 조건·공개 등록을 모두 통과한 수'),
    ]
    text = '# Worker A 연속 수집 배치 결과 — 2026-09-28\n\n'
    text += '## 현재 결과\n\n|지표|수량|해석|\n|---|---:|---|\n'
    text += '\n'.join(f'|{name}|{count:,}|{note}|' for name, count, note in metrics)
    text += '\n\n**5,000파일은 수집 후보 파일 목표다. 5,000개 약품의 박스 사진 승인·크롭·등록 완료를 뜻하지 않는다.** '
    text += '알려지지 않은 낱알·잘못된 사진이 추가 검수에서 제외되면 이 수치는 감소할 수 있다. '
    text += '전체 약품 사진 95% 목표도 미달성이다.\n\n'
    text += '현재 목표는 서로 다른 약품 약 18,000개에 실제 포장 사진을 연결하는 것이다. 파일·참조·낱알·미승인 후보를 완료 품목으로 세지 않는다. 목표 미달성이며 진행 중이다.\n\n'
    text += '## 수집 및 검토 방식\n\n'
    text += '- 홀수 제조사 담당. Worker B 파일·공통 manifest·앱·웹을 편집하지 않았다.\n'
    text += '- 공식 공개 목록을 제조사별로 일괄 수집하고 체크포인트를 완료한 뒤 병합한다. 원본은 변경하지 않고 SHA256으로 중복을 제거한다.\n'
    text += '- robots 및 403/429·연속 오류 제한을 따른다. 제한·연결 실패를 사진 없음으로 해석하지 않는다.\n'
    text += '- 제품명·함량·제형 정규화는 연결 후보 생성용이다. 보험코드/MFDS·함량·포장수량 확인을 대체하지 않는다.\n'
    text += '- LG화학의 일부 이미지는 함량별 단일 품목이 아닌 제품군 사진이다. 미연결 후보로 보관하며 여러 품목에 자동 배정하지 않는다.\n'
    text += '- 그린제약은 전문·일반의약품만 포함하고 의약외품·의료기기·기타 분류를 제외한다. 신텍스 식품과 test 게시물도 제외한다.\n\n'
    text += '## 이번 후속 조사\n\n'
    text += '- LG화학 36참조, 삼남제약 32참조, 건일제약 54참조, 그린제약 25참조 원본 수집. 참조 수는 고유 파일·품목 수와 다르다.\n'
    text += '- 텔콘RF제약 33참조 수집·시각 분류(낱알3 제외, 수량 검토대기19). CMG 이전48건에 후속234건, 유니메드207건, 현대158건 추가 시각 검수. 혼합 함량·수량·홍보 마크 사진 별도 유지. 남은 서비스 품목은 remaining_service_photo_targets.json에 제조사별 기록.\n'
    text += '- 추가로 태극157·셀트리온141·일양125·고려124·동국124·킵스122·화이트110·팜젠109·신풍103·바이넥스98·대화97·중외95·에이프로젠79·한올78·삼성74·넥스73·부광68·동화66·더유54·일양바이오54·PMG51·한독35·팜비오34·HK이노엔34·삼남27·건일25·정우24·다림21·경방14·한림10·휴텍스7·테라젠5·프라임4·일화2 코드 연결 후보 참조를 전부 시각 분류했다. 품목 동일성 승인이 아니라 포장/낱알/혼합 이미지 분류이다.\n'
    text += '- 새한제약 36참조 추가 수집·시각 분류, 14개 여러 수량 사진 별도 유지. KMS 제품 목록 robots 제한, 유한메디카 연결 실패.\n'
    text += '- 셀릭스·메딕스 표본 각 3개는 낱알 사진으로 분류해 포장 후보 집계에서 제외했다.\n'
    text += '- 옵투스제약 32참조 추가 수집·시각 분류. 동방에프티엘 11참조는 낱알 사진으로 확인해 포장 집계에서 제외. 코아팜바이오 이미지 경로는 robots 제한으로 보류.\n'
    text += '- 한국신텍스와 휴비스트는 이미지 경로 robots 제한. 시어스 첫 제품 목록은 noimage 자리표시자로 후속 수집 보류.\n'
    text += '- HLB 공식 카탈로그 PDF 31페이지 보존·렌더. 확인한 의약품 표는 낱알 사진. 포장 후보로 집계하지 않았다.\n'
    text += '- 파마킹 Python DNS 연결 실패, 휴온스생명과학 DNS 실패, 한국바이오켐 홈페이지 HTTP 500. 제한 우회나 다른 업체 사진 대체 없음.\n\n'
    text += f'- 현재 정상 이미지 {status["validImageReferences"]:,}참조 중 {status["visualReviewedReferences"]:,}참조를 시각 분류했다. 미검토 참조 {status["unreviewedImageReferences"]:,}건. 혼합 함량·수량·기기·의약품 외 제품·빈 이미지와 포장 사진을 분리했다.\n'
    text += '- 명문제약 321참조와 일화 185참조는 낱알 사진 비중이 높았다. 일화의 제3자 워터마크 및 제조사 표기가 맞지 않는 사진은 보류했다. 이연제약 추가 68참조 중 62참조는 낱알, 6참조는 포장·용기 사진이었다. 국제약품 이미지 서버는 연속 연결 오류로 수집을 중지했다.\n'
    text += '- 삼익제약 공식 제품 페이지는 검색 결과에서 확인했으나 직접 접근 시 HTTP 500으로 수집을 보류했다. 공인 사용 조건과 품목 동일성 확인 없이 사진을 공개하지 않는다.\n\n'
    text += '- 한림제약 164참조와 테라젠이텍스 181참조를 추가로 받아 전수 시각 분류했다. 한림은 박스와 점안액·주사제 용기가 있으나 복수 함량 사진은 보류했다. 테라젠은 낱알 전용 155참조가 대부분이며 박스 1참조와 병 11참조를 구분했다. 경남제약 64개 이미지 경로는 robots 제한으로 수집하지 않았다.\n\n'
    text += '- 한국프라임제약 추가 242참조는 낱알 사진 229참조, 박스·주사제 사진 7참조, 제품 예정·포장 도안·자리표시자·품목 불명 6참조로 분류했다. 코오롱제약과 한국코러스 이미지 경로도 robots 제한으로 중지했다.\n\n'
    text += '- 한국휴텍스제약 추가 314참조 중 낱알만 보이는 사진이 286참조였다. 박스와 내용물 17참조, 병 10참조는 분리했고 주사기 포장은 식별 보류했다.\n'
    text += '- 이연제약의 남은 128후보 중 127참조를 정상 다운로드해 전수 분류했다. 실제 박스와 내용물이 함께 보이는 사진은 2참조이고, 병·단위용기·파우치·튜브를 따로 기록했다. 화학구조 그림 11참조와 주사기·복수 수량 사진은 포장 확보 수에서 제외하거나 보류했다.\n'
    text += '- 수집 후보 파일 5,000개를 넘었지만 이는 병·파우치와 식별 보류 후보를 포함하며, 박스가 보이는 고유 파일 수와도 다르다. 18,000개 품목의 사용 승인·등록 목표는 아직 0건이다.\n'
    text += '- 약학정보원 콘텐츠 제휴 양식으로 졸업 프로젝트용 문의를 2026-09-28 접수했다. 사이트의 관리자 전달 완료 알림을 확인했으며 회신·사진 제공·사용 허락은 아직 받지 않았다. 학술 시연 허락 여부와 공개 서비스 사용권은 별도로 확인해야 한다.\n\n'
    text += '## 제외 및 남은 작업\n\n'
    text += '- 종근당 듀비엠폴/듀비엠파 불일치 및 자리표시자 사진을 제외하고, 같은 해시의 참조도 함께 제외한다.\n'
    text += '- 혼합 함량·여러 수량 사진은 단일 제품에 임의 연결하지 않는다. 공식 사이트 출처만으로 사진 사용 권한을 승인하지 않는다.\n'
    text += '- 신규 공식 자료의 포장 형태 확인 → 서비스 품목코드·함량·수량 대조 → 크롭 프레임 검토 → 사용 조건 확인 → 공통 원장 등록 순으로 진행한다.\n'
    crop_file = HERE / 'review_crop_manifest.json'
    crop_files = len({r['cropFile'] for r in json.loads(crop_file.read_text())}) if crop_file.exists() else 0
    text += f'- 품목 동일성·사용 조건 승인 0건. 검토용 실제 크롭 파일 {crop_files}개 제작, 원본 보존·미공개. 이번 조사에서 공개 등록 0건이다.\n\n'
    text += '## 검증\n\n단위 테스트 44개 통과. 검토 자료는 review_sheets/, crop_preview.html, review_crops/에 있다. '
    text += '다운로드 체크포인트와 summary.json·service_queue_summary.json이 수치 근거다.\n\n'
    text += f'공개 페이지 수집 상태: `{dict(fetch)}`. 목록 조사·다운로드·승인·게시를 각각 구분한다.\n'
    (HERE / 'BATCH_REPORT.md').write_text(text)


if __name__ == '__main__':
    main()
