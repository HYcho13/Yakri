"""Record manual visual review of Korea Prime contact sheets 6526–6767."""
import json
from collections import Counter
from pathlib import Path

HERE = Path(__file__).parent
START, END = 6526, 6767


def main():
    valid = [row for row in json.loads((HERE / 'sample_checks.json').read_text())
             if row['status'] == 'valid_image']
    assert len(valid) == END
    assert all(row['manufacturer'] == '한국프라임제약(주)' for row in valid[START - 1:END])
    path = HERE / 'review_decisions.json'
    decisions = json.loads(path.read_text())
    assert decisions['reviewedReferenceCount'] == START - 1
    kinds = {index: 'pill_only' for index in range(START, END + 1)}

    def mark(kind, *indices):
        for index in indices:
            assert START <= index <= END
            assert kinds[index] == 'pill_only', (index, kinds[index], kind)
            kinds[index] = kind

    mark('box_and_contents', 6689, 6759, 6762, 6763, 6764, 6765, 6766)
    mark('non_product_placeholder', 6745)
    mark('package_artwork_review_pending', 6709)
    mark('product_status_review_pending', 6753, 6757, 6758)
    mark('package_identity_review_pending', 6767)

    existing = {index for values in decisions.values() if isinstance(values, list)
                for index in values}
    assert not (existing & set(kinds))
    for index, kind in kinds.items():
        decisions.setdefault(kind, []).append(index)
    for values in decisions.values():
        if isinstance(values, list):
            values.sort()
    decisions['reviewedReferenceCount'] = END
    decisions['evidence'] += (' 2026-09-28: Korea Prime references 6526-6767 '
                              'inspected on eleven contact sheets. Mostly pill '
                              'photos; a few real cartons with injection units. '
                              'Flat carton artwork, placeholder, generic carton '
                              'and products labelled 예정 remain held. No item '
                              'identity or image rights approved.')
    assert Counter(index for values in decisions.values() if isinstance(values, list)
                   for index in values) == Counter(range(1, END + 1))
    path.write_text(json.dumps(decisions, ensure_ascii=False, indent=2) + '\n')
    print(Counter(kinds.values()))


if __name__ == '__main__':
    main()
