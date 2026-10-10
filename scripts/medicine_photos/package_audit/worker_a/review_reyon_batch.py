"""Record visual decisions for Reyon contact sheets 6113–6180."""
import json
from collections import Counter
from pathlib import Path

HERE = Path(__file__).parent
START, END = 6113, 6180


def main():
    valid = [row for row in json.loads((HERE / 'sample_checks.json').read_text())
             if row['status'] == 'valid_image']
    assert len(valid) == END
    assert all(row['manufacturer'] == '이연제약(주)' for row in valid[START - 1:END])
    path = HERE / 'review_decisions.json'
    decisions = json.loads(path.read_text())
    assert decisions['reviewedReferenceCount'] == START - 1
    kinds = {index: 'pill_only' for index in range(START, END + 1)}
    for index in (6122, 6123):
        kinds[index] = 'box'
    for index in (6139, 6163, 6164):
        kinds[index] = 'bottle'
    kinds[6168] = 'tube'
    existing = {index for values in decisions.values() if isinstance(values, list)
                for index in values}
    assert not (existing & set(kinds))
    for index, kind in kinds.items():
        decisions.setdefault(kind, []).append(index)
    for values in decisions.values():
        if isinstance(values, list):
            values.sort()
    decisions['reviewedReferenceCount'] = END
    decisions['evidence'] += (' 2026-09-28: Reyon references 6113-6180 inspected '
                              'on three contact sheets. Six package/container '
                              'images held as crop proposals; sixty-two pill '
                              'images excluded. No rights approved.')
    assert Counter(index for values in decisions.values() if isinstance(values, list)
                   for index in values) == Counter(range(1, END + 1))
    path.write_text(json.dumps(decisions, ensure_ascii=False, indent=2) + '\n')
    print(Counter(kinds.values()))


if __name__ == '__main__':
    main()
