"""Record manual visual review of Teragen contact sheets 6345–6525."""
import json
from collections import Counter
from pathlib import Path

HERE = Path(__file__).parent
START, END = 6345, 6525


def main():
    valid = [row for row in json.loads((HERE / 'sample_checks.json').read_text())
             if row['status'] == 'valid_image']
    assert len(valid) == END
    assert all(row['manufacturer'] == '(주)테라젠이텍스' for row in valid[START - 1:END])
    path = HERE / 'review_decisions.json'
    decisions = json.loads(path.read_text())
    assert decisions['reviewedReferenceCount'] == START - 1
    kinds = {index: 'pill_only' for index in range(START, END + 1)}

    def mark(kind, *indices):
        for index in indices:
            assert START <= index <= END
            assert kinds[index] == 'pill_only', (index, kinds[index], kind)
            kinds[index] = kind

    mark('box', 6433)
    mark('bottle', 6403, 6434, 6439, 6449, 6452, 6515,
         6519, 6520, 6521, 6522, 6525)
    mark('unit_dose_container', 6498, *range(6502, 6510), 6511, 6524)
    mark('delivery_device_review_pending', 6510)
    mark('bottle_and_contents_review_pending', 6518)
    mark('package_quantity_review_pending', 6523)

    existing = {index for values in decisions.values() if isinstance(values, list)
                for index in values}
    assert not (existing & set(kinds))
    for index, kind in kinds.items():
        decisions.setdefault(kind, []).append(index)
    for values in decisions.values():
        if isinstance(values, list):
            values.sort()
    decisions['reviewedReferenceCount'] = END
    decisions['evidence'] += (' 2026-09-28: Teragen references 6345-6525 '
                              'inspected on eight contact sheets. Most are pill '
                              'photos; a few bottles, one carton and unit-dose '
                              'containers were separated. Mixed quantities '
                              'remain held. No identity or rights approved.')
    assert Counter(index for values in decisions.values() if isinstance(values, list)
                   for index in values) == Counter(range(1, END + 1))
    path.write_text(json.dumps(decisions, ensure_ascii=False, indent=2) + '\n')
    print(Counter(kinds.values()))


if __name__ == '__main__':
    main()
