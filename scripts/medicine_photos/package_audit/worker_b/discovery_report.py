"""Summarize even-owner search evidence without approving domains or photos."""
import json
from datetime import datetime, timezone
from fetch import ROOT

def run():
    checkpoint = json.loads((ROOT/'domain_discovery_checkpoint.json').read_text())
    queue = checkpoint['queue']
    owned = {r['sourceRow']: r['manufacturer'] for r in queue}
    covered = set()
    files = []
    for path in sorted((ROOT/'domain_discovery_batches').glob('*.json')):
        batch = json.loads(path.read_text())
        for row in batch['manufacturers']:
            assert row['sourceRow'] % 2 == 0
            assert owned[row['sourceRow']] == row['manufacturer']
            covered.add(row['sourceRow'])
        files.append(str(path.relative_to(ROOT)))
    checkpoint.update(updatedAt=datetime.now(timezone.utc).isoformat(), searchEvidenceManufacturers=len(covered),
                      nextIndex=next((i for i,r in enumerate(queue) if r['sourceRow'] not in covered), len(queue)),
                      status='search_pass_recorded_identity_and_product_verification_pending', evidenceFiles=files,
                      caution='Search results include irrelevant and third-party results. No automatic official-domain, item, photo, or rights approval.')
    (ROOT/'domain_discovery_checkpoint.json').write_text(json.dumps(checkpoint,ensure_ascii=False,indent=2))
    (ROOT/'DOMAIN_DISCOVERY_REPORT.md').write_text(
        '# Worker B 공식 도메인 조사 체크포인트\n\n'
        f'주소 미확정 제조사 {len(queue)}곳 중 {len(covered)}곳 검색 근거 저장. 고정 짝수 순서 유지.\n\n'
        '검색 결과에는 무관한 업체·유통사·동명 회사가 섞여 있다. 공식 도메인 확정이나 제품 조사 완료로 집계하지 않는다. '
        '이전 검색을 재사용한 첫 4곳도 포함하며, 공식 회사 소개·공시·제품 문서로 신원을 확인한 후 robots와 공개 제품 목록을 조사한다.\n\n'
        '다음 작업: 원래 순서에서 미완료 제조사의 공식 도메인 검증 → 3~5제품 표본 → 공개 목록 배치 수집. '
        '403·429·robots 제한·반복 실패 시 중단. 검색과 접근 기록만으로 사진 확보 수를 늘리지 않는다.\n\n'
        '체크포인트 재계산: `python3 scripts/medicine_photos/package_audit/worker_b/discovery_report.py`\n'
        '품목 집계 재계산: `python3 scripts/medicine_photos/package_audit/worker_b/progress_report.py`\n')
    print(json.dumps({'searchEvidenceManufacturers':len(covered),'queue':len(queue)},ensure_ascii=False))

if __name__ == '__main__':
    run()
