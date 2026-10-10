import csv
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent
source = ROOT.parent / 'manufacturer_priority.csv'
rows = list(csv.DictReader(source.open(encoding='utf-8-sig')))
assigned = [dict(row, sourceRow=index) for index, row in enumerate(rows, 1) if index % 2 == 0]
target = ROOT / 'assigned_manufacturers.json'
if not target.exists():
    target.write_text(json.dumps({'source': str(source), 'sha256': hashlib.sha256(source.read_bytes()).hexdigest(), 'selection': 'original data rows 2,4,6...; never sorted', 'manufacturers': assigned}, ensure_ascii=False, indent=2))
    with (ROOT / 'assigned_manufacturers.csv').open('w', encoding='utf-8-sig', newline='') as file:
        writer = csv.DictWriter(file, fieldnames=list(assigned[0]))
        writer.writeheader()
        writer.writerows(assigned)
print(json.dumps(json.loads(target.read_text())['manufacturers'][:5], ensure_ascii=False, indent=2))
