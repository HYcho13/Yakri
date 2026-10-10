"""Record manual visual review of Hutecs contact sheets 6768–7081."""
import json
from collections import Counter
from pathlib import Path

HERE = Path(__file__).parent
START, END = 6768, 7081


def main():
    valid = [row for row in json.loads((HERE / 'sample_checks.json').read_text())
             if row['status'] == 'valid_image']
    assert len(valid) == END
    assert all(row['manufacturer'] == '한국휴텍스제약(주)' for row in valid[START - 1:END])
    path = HERE / 'review_decisions.json'
    decisions = json.loads(path.read_text())
    assert decisions['reviewedReferenceCount'] == START - 1
    kinds = {index: 'pill_only' for index in range(START, END + 1)}

    def mark(kind, *indices):
        for index in indices:
            assert START <= index <= END
            assert kinds[index] == 'pill_only', (index, kinds[index], kind)
            kinds[index] = kind

    mark('box_and_bottle', 6841, 7038, 7041, 7043, 7047, 7048, 7050,
         7051, 7052, 7053, 7054, 7055, 7056)
    mark('box_and_contents', 6865, 7044, 7046, 7049)
    mark('bottle', 6980, 7039, 7042, 7057, 7058, 7059, 7060, 7061,
         7062, 7063)
    mark('delivery_device_review_pending', 7068)

    existing = {index for values in decisions.values() if isinstance(values, list)
                for index in values}
    assert not (existing & set(kinds))
    for index, kind in kinds.items():
        decisions.setdefault(kind, []).append(index)
    for values in decisions.values():
        if isinstance(values, list):
            values.sort()
    decisions['reviewedReferenceCount'] = END
    decisions['evidence'] += (' 2026-09-28: Hutecs references 6768-7081 '
                              'inspected on fourteen contact sheets. Most are '
                              'pill photos; cartons, eye-drop bottles and '
                              'other containers were classified separately. '
                              'A packaged syringe remains held for product '
                              'identity review. Image rights and item-code '
                              'matches are not approved.')
    assert Counter(index for values in decisions.values() if isinstance(values, list)
                   for index in values) == Counter(range(1, END + 1))
    path.write_text(json.dumps(decisions, ensure_ascii=False, indent=2) + '\n')
    print(Counter(kinds.values()))


if __name__ == '__main__':
    main()
