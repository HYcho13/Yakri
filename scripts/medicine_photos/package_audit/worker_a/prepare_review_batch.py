"""Build immutable contact sheets for unreviewed manufacturer candidates."""
import argparse
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageOps

HERE = Path(__file__).parent


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('manufacturer')
    parser.add_argument('--pages', type=int, default=1)
    parser.add_argument('--include-unlinked', action='store_true',
                        help='Also inspect downloaded photos with no item-code candidate.')
    options = parser.parse_args()
    rows = [r for r in json.loads((HERE / 'sample_checks.json').read_text()) if r['status'] == 'valid_image']
    decisions = json.loads((HERE / 'review_decisions.json').read_text())
    done = {n for values in decisions.values() if isinstance(values, list) for n in values}
    candidates = {(r['imageUrl'], r['productLabel']): r for r in json.loads((HERE / 'candidates.json').read_text())}
    pending = [(n, r) for n, r in enumerate(rows, 1) if n not in done
               and r['manufacturer'] == options.manufacturer
               and (options.include_unlinked or
                    candidates.get((r['imageUrl'], r['productLabel']), {}).get('possibleItemSeqs'))]
    folder = HERE / 'contact_batches'
    folder.mkdir(exist_ok=True)
    for start in range(0, min(len(pending), options.pages * 24), 24):
        batch = pending[start:start + 24]
        stem = f'batch-{batch[0][0]}-{batch[-1][0]}'
        path = folder / (stem + '.jpg')
        canvas = Image.new('RGB', (1200, ((len(batch) + 3) // 4) * 260), '#e9eeee')
        draw = ImageDraw.Draw(canvas)
        for position, (number, row) in enumerate(batch):
            with Image.open(HERE / row['localFile']) as source:
                rgba = source.convert('RGBA')
                background = Image.new('RGBA', rgba.size, 'white')
                image = Image.alpha_composite(background, rgba).convert('RGB')
                canvas.paste(ImageOps.contain(image, (280, 220)), ((position % 4) * 300 + 10, (position // 4) * 260))
            draw.text(((position % 4) * 300 + 10, (position // 4) * 260 + 225), str(number), fill='black')
        canvas.save(path)
        path.with_suffix('.json').write_text(json.dumps([{'reviewIndex': n, **r} for n, r in batch], ensure_ascii=False, indent=2) + '\n')
        print(path.relative_to(HERE), len(batch))


if __name__ == '__main__':
    main()
