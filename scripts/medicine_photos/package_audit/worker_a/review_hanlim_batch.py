"""Record manual visual review of Hanlim contact sheets 6181–6344."""
import json
from collections import Counter
from pathlib import Path

HERE = Path(__file__).parent
START, END = 6181, 6344


def main():
    valid = [row for row in json.loads((HERE / 'sample_checks.json').read_text())
             if row['status'] == 'valid_image']
    assert len(valid) == END
    assert all(row['manufacturer'] == '한림제약(주)' for row in valid[START - 1:END])
    path = HERE / 'review_decisions.json'
    decisions = json.loads(path.read_text())
    assert decisions['reviewedReferenceCount'] == START - 1
    kinds = {index: 'pill_only' for index in range(START, END + 1)}

    def mark(kind, *indices):
        for index in indices:
            assert START <= index <= END
            assert kinds[index] == 'pill_only', (index, kinds[index], kind)
            kinds[index] = kind

    mark('box_and_contents', 6217, 6242, 6252, 6255, 6256, 6258,
         6275, 6329, 6336, 6341)
    mark('box_and_bottle', 6235, 6236, 6237, 6238, 6257, 6276, 6324,
         6331, 6333, 6337, 6340, 6342)
    mark('box', 6343)
    mark('bottle', 6264, 6278, 6283, 6320, 6321, 6322, 6323, 6325,
         6327, 6328, 6330, 6332, 6335, 6338, 6339)
    mark('tube', 6326)
    mark('unit_dose_container', 6224, 6234, 6253, 6254, 6269, 6273,
         6284, 6286, 6287, 6289, 6293, 6294, 6298, 6299, 6305,
         6314, 6315, 6318)
    mark('bottle_and_contents_review_pending', 6240, 6241, 6263,
         6266, 6285, 6334)
    mark('mixed_strength_family', 6221, 6229, 6233, 6259, 6261,
         6279, 6288, 6295, 6296, 6297, 6317)
    mark('delivery_device_review_pending', 6228, 6230)
    mark('package_quantity_review_pending', 6344)

    existing = {index for values in decisions.values() if isinstance(values, list)
                for index in values}
    assert not (existing & set(kinds))
    for index, kind in kinds.items():
        decisions.setdefault(kind, []).append(index)
    for values in decisions.values():
        if isinstance(values, list):
            values.sort()
    decisions['reviewedReferenceCount'] = END
    decisions['evidence'] += (' 2026-09-28: Hanlim references 6181-6344 '
                              'inspected on seven contact sheets. Boxes and '
                              'single containers separated from pill photos, '
                              'mixed-strength families, and delivery devices. '
                              'No item identity or rights approved.')
    assert Counter(index for values in decisions.values() if isinstance(values, list)
                   for index in values) == Counter(range(1, END + 1))
    path.write_text(json.dumps(decisions, ensure_ascii=False, indent=2) + '\n')
    print(Counter(kinds.values()))


if __name__ == '__main__':
    main()
