"""Record the manually inspected Ilhwa contact-sheet decisions (5928–6112)."""
import json
from collections import Counter
from pathlib import Path

HERE = Path(__file__).parent
START, END = 5928, 6112


def main():
    checks = json.loads((HERE / 'sample_checks.json').read_text())
    valid = [row for row in checks if row['status'] == 'valid_image']
    assert len(valid) == END
    assert all(row['manufacturer'] == '(주)일화' for row in valid[START - 1:END])
    path = HERE / 'review_decisions.json'
    decisions = json.loads(path.read_text())
    assert decisions['reviewedReferenceCount'] == START - 1

    # The first 122 product pictures are tablets on a plain background.
    kinds = {index: 'pill_only' for index in range(START, END + 1)}
    def mark(kind, *indices):
        for index in indices:
            assert START <= index <= END
            kinds[index] = kind

    mark('non_product_placeholder', 5928, 5929, 6061, 6072)
    mark('box_and_contents', 6052)
    mark('bottle', 6053)
    mark('unit_dose_container', *range(6056, 6061), 6062, 6063, 6064,
         6065, 6067, 6068, 6069, 6070, 6081)
    mark('third_party_watermark_review_pending', 6071, *range(6073, 6081),
         6109, 6110)
    mark('manufacturer_mismatch_review_pending', 6066, 6111)
    mark('box', 6089, 6105)
    mark('tube', 6098)
    mark('marketing_overlay_review_pending', 6112)

    existing = {index for key, values in decisions.items() if isinstance(values, list)
                for index in values}
    assert not (existing & set(kinds))
    for index, kind in kinds.items():
        decisions.setdefault(kind, []).append(index)
    for key, values in decisions.items():
        if isinstance(values, list):
            values.sort()
    decisions['reviewedReferenceCount'] = END
    decisions['evidence'] += (' 2026-09-28: Ilhwa references 5928-6112 inspected on '
                              'eight contact sheets; pill-only and third-party '
                              'watermarked images held out of package crops; '
                              'two Samsung-marked products require manufacturer '
                              'identity review. No usage rights approved.')
    assert Counter(index for key, values in decisions.items() if isinstance(values, list)
                   for index in values) == Counter(range(1, END + 1))
    path.write_text(json.dumps(decisions, ensure_ascii=False, indent=2) + '\n')
    print(Counter(kinds.values()))


if __name__ == '__main__':
    main()
