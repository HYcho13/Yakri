"""Merge completed per-manufacturer checkpoints, preserving review indices."""
import argparse
import json
from pathlib import Path
HERE = Path(__file__).parent

def merge_rows(base, batches):
    rows = list(base)
    index = {(r['imageUrl'],r['productLabel']): i for i,r in enumerate(rows)}
    for batch in batches:
        for row in batch:
            key = (row['imageUrl'],row['productLabel'])
            if key not in index:
                index[key] = len(rows)
                rows.append(row)
            elif rows[index[key]]['status'] != 'valid_image' and row['status'] == 'valid_image':
                rows[index[key]] = row
    return rows

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('files', nargs='+')
    args = parser.parse_args()
    if any(Path(name).name != name or not name.endswith('.json') for name in args.files):
        parser.error('only local JSON checkpoint filenames are allowed')
    target = HERE / 'sample_checks.json'
    base = json.loads(target.read_text())
    batches = [json.loads((HERE/name).read_text()) for name in args.files]
    rows = merge_rows(base,batches)
    temp = target.with_suffix('.tmp')
    temp.write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n')
    temp.replace(target)
    print('Merged completed checkpoints',len(base),'->',len(rows))

if __name__ == '__main__':
    main()
