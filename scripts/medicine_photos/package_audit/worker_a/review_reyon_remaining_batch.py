"""Record manual visual review of remaining Reyon sheets 7082–7208."""
import json
from collections import Counter
from pathlib import Path

HERE = Path(__file__).parent
START, END = 7082, 7208


def main():
    valid = [row for row in json.loads((HERE / 'sample_checks.json').read_text())
             if row['status'] == 'valid_image']
    assert len(valid) == END
    assert all(row['manufacturer'] == '이연제약(주)' for row in valid[START - 1:END])
    path = HERE / 'review_decisions.json'
    decisions = json.loads(path.read_text())
    assert decisions['reviewedReferenceCount'] == START - 1
    kinds = {index: 'pill_only' for index in range(START, END + 1)}

    def mark(kind, *indices):
        for index in indices:
            assert START <= index <= END
            assert kinds[index] == 'pill_only', (index, kinds[index], kind)
            kinds[index] = kind

    mark('box_and_contents', 7098, 7178)
    mark('bottle', 7095, 7096, 7106, 7116, 7119, 7126, 7127, 7140,
         7150, 7151, 7152, 7153, 7156, 7157, 7159)
    mark('pouch', 7113, 7143, 7155)
    mark('tube', 7190)
    mark('unit_dose_container', 7094, 7099, 7104, 7108, 7114, 7122,
         7124, 7128, 7131, 7132, 7134, 7135, 7136, 7138, 7147,
         7148, 7158, 7160, 7162, 7163, 7164, 7165, 7166, 7167,
         7168, 7169, 7170, 7171, 7181, 7182, 7185, 7186, 7187,
         7188, 7189, 7192, 7206, 7207, 7208)
    mark('delivery_device_review_pending', 7097, 7100, 7109, 7117,
         7133, 7144, 7149, 7172, 7173)
    mark('package_quantity_review_pending', 7145, 7146)
    mark('non_product_placeholder', 7194, 7195, 7196, 7197, 7198,
         7199, 7200, 7201, 7202, 7203, 7204)

    existing = {index for values in decisions.values() if isinstance(values, list)
                for index in values}
    assert not (existing & set(kinds))
    for index, kind in kinds.items():
        decisions.setdefault(kind, []).append(index)
    for values in decisions.values():
        if isinstance(values, list):
            values.sort()
    decisions['reviewedReferenceCount'] = END
    decisions['evidence'] += (' 2026-09-28: remaining Reyon references 7082-7208 '
                              'inspected on six contact sheets. Chemical '
                              'structure diagrams are not product photos; '
                              'pills, cartons, bottles, injection units, '
                              'pouches and device photos separated. Mixed '
                              'vial quantities and bare syringes remain held. '
                              'Image rights and item-code identity unapproved.')
    assert Counter(index for values in decisions.values() if isinstance(values, list)
                   for index in values) == Counter(range(1, END + 1))
    path.write_text(json.dumps(decisions, ensure_ascii=False, indent=2) + '\n')
    print(Counter(kinds.values()))


if __name__ == '__main__':
    main()
