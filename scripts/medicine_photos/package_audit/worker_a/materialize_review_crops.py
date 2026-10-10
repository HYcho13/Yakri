"""Create private lossless crop previews; never alter originals or publish assets."""
import hashlib
import json
from pathlib import Path
from PIL import Image

HERE = Path(__file__).parent


def main():
    output = HERE / 'review_crops'
    output.mkdir(exist_ok=True)
    records = []
    for row in json.loads((HERE / 'crop_proposals.json').read_text()):
        source = HERE / row['localFile']
        assert hashlib.sha256(source.read_bytes()).hexdigest() == row['sha256']
        frame = tuple(row['cropPixels'])
        with Image.open(source) as original:
            crop = original.convert('RGBA').crop(frame)
            path = output / (row['sha256'][:20] + '.png')
            reuse = False
            if path.exists():
                with Image.open(path) as existing:
                    existing = existing.convert('RGBA')
                    reuse = existing.size == crop.size and existing.tobytes() == crop.tobytes()
            if not reuse:
                crop.save(path, optimize=True)
            records.append({**row, 'cropFile': str(path.relative_to(HERE)),
                            'cropWidth': crop.width, 'cropHeight': crop.height,
                            'cropStatus': 'private_raster_preview_not_approved',
                            'publicationStatus': 'not_published'})
    (HERE / 'review_crop_manifest.json').write_text(json.dumps(records, ensure_ascii=False, indent=2) + '\n')
    print('Private crop references', len(records), 'unique files', len({r['cropFile'] for r in records}))


if __name__ == '__main__':
    main()
