"""약리 앱 아이콘 생성기.

`design/logo/yakri-symbol.svg`와 같은 도형(위치 핀 안에 비워낸 캡슐)을 Pillow로 그려
환자 앱의 아이콘 PNG를 모두 다시 만든다. 로고 도형을 바꾸면 이 파일과 SVG,
`lib/ui/core/widgets/yakri_mark.dart`를 함께 고친다.

실행 (저장소 루트):
    python scripts/generate_app_icons.py
"""

from __future__ import annotations

import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "apps" / "patient_app"

BLUE = (49, 130, 246, 255)  # #3182F6
BLUE_DARK_MODE = (76, 147, 255, 255)  # #4C93FF
WHITE = (255, 255, 255, 255)
DARK_BG = (23, 23, 28, 255)  # #17171C
SUPERSAMPLE = 4


def _cubic(p0, p1, p2, p3, steps=48):
    for i in range(1, steps + 1):
        t = i / steps
        mt = 1 - t
        yield (
            mt**3 * p0[0] + 3 * mt * mt * t * p1[0] + 3 * mt * t * t * p2[0] + t**3 * p3[0],
            mt**3 * p0[1] + 3 * mt * mt * t * p1[1] + 3 * mt * t * t * p2[1] + t**3 * p3[1],
        )


def pin_polygon():
    """64×64 좌표계의 핀 외곽선. SVG: M32 60 C25.5 52.6 12 39.6 12 26 A20 20 0 0 1 52 26 C52 39.6 38.5 52.6 32 60Z"""
    pts = [(32.0, 60.0)]
    pts += list(_cubic((32, 60), (25.5, 52.6), (12, 39.6), (12, 26)))
    # (12,26)에서 위쪽으로 돌아 (52,26)까지의 반원. 화면 좌표에서 각도 180°→360°.
    for i in range(1, 97):
        a = math.pi + math.pi * i / 96
        pts.append((32 + 20 * math.cos(a), 26 + 20 * math.sin(a)))
    pts += list(_cubic((52, 26), (52, 39.6), (38.5, 52.6), (32, 60)))
    return pts


def capsule_polygon(cx=32.0, cy=25.0, length=24.0, r=5.2, angle_deg=-45.0):
    a = math.radians(angle_deg)
    ux, uy = math.cos(a), math.sin(a)
    h = length / 2 - r
    ends = [(cx + ux * h, cy + uy * h), (cx - ux * h, cy - uy * h)]
    pts = []
    for (ex, ey), base in zip(ends, (a - math.pi / 2, a + math.pi / 2)):
        for i in range(49):
            t = base + math.pi * i / 48
            pts.append((ex + r * math.cos(t), ey + r * math.sin(t)))
    return pts


def seam_polygon(width=2.0):
    (x1, y1), (x2, y2) = (36.03, 29.03), (27.97, 20.97)
    dx, dy = x2 - x1, y2 - y1
    n = math.hypot(dx, dy)
    nx, ny = -dy / n * width / 2, dx / n * width / 2
    return [(x1 + nx, y1 + ny), (x2 + nx, y2 + ny), (x2 - nx, y2 - ny), (x1 - nx, y1 - ny)]


def draw_mark(size: int, *, fg, bg, rounded: bool, mark_scale=0.625, corner=0.225) -> Image.Image:
    """정사각 아이콘. rounded=False면 iOS처럼 모서리를 OS가 깎도록 꽉 채운다."""
    s = size * SUPERSAMPLE
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if rounded:
        d.rounded_rectangle([0, 0, s - 1, s - 1], radius=int(s * corner), fill=bg)
    else:
        d.rectangle([0, 0, s, s], fill=bg)
    unit = s * mark_scale / 64
    ox = (s - 64 * unit) / 2
    oy = (s - 64 * unit) / 2 - 0.016 * s  # 핀 꼬리 때문에 시각 중심을 살짝 올린다.
    tf = lambda pts: [(ox + x * unit, oy + y * unit) for x, y in pts]  # noqa: E731
    d.polygon(tf(pin_polygon()), fill=fg)
    d.polygon(tf(capsule_polygon()), fill=bg)
    d.polygon(tf(seam_polygon()), fill=fg)
    return img.resize((size, size), Image.LANCZOS)


def draw_symbol(size: int, color) -> Image.Image:
    """배경 없는 심볼 (스플래시·문서용)."""
    s = size * SUPERSAMPLE
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    mask = Image.new("L", (s, s), 0)
    d = ImageDraw.Draw(mask)
    unit = s / 64
    tf = lambda pts: [(x * unit, y * unit) for x, y in pts]  # noqa: E731
    d.polygon(tf(pin_polygon()), fill=255)
    d.polygon(tf(capsule_polygon()), fill=0)
    d.polygon(tf(seam_polygon()), fill=255)
    img.paste(Image.new("RGBA", (s, s), color), (0, 0), mask)
    return img.resize((size, size), Image.LANCZOS)


def main() -> None:
    images = APP / "assets" / "images"
    draw_mark(1024, fg=WHITE, bg=BLUE, rounded=True).save(images / "app_icon_light.png")
    draw_mark(1024, fg=WHITE, bg=BLUE, rounded=True).save(images / "app_icon_dark.png")
    draw_mark(1254, fg=WHITE, bg=BLUE, rounded=False).convert("RGB").save(images / "app_icon_source.png")
    draw_symbol(1254, BLUE).save(images / "yakri-brandmark.png")

    # iOS: 모서리는 OS가 깎으므로 꽉 채운 불투명 이미지. 다크 아이콘은 어두운 바탕에 파란 심볼.
    ios = APP / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    contents = json.loads((ios / "Contents.json").read_text(encoding="utf-8"))
    for item in contents["images"]:
        name = item.get("filename")
        if not name:
            continue
        points = float(item["size"].split("x")[0])
        px = round(points * float(item["scale"].rstrip("x")))
        dark = "-Dark-" in name
        icon = draw_mark(px, fg=BLUE_DARK_MODE if dark else WHITE, bg=DARK_BG if dark else BLUE, rounded=False)
        icon.convert("RGB").save(ios / name)

    # Android 레거시 런처 아이콘: 둥근 사각형 + 투명 모서리.
    res = APP / "android" / "app" / "src" / "main" / "res"
    for density, px in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        for folder in (f"mipmap-{density}", f"mipmap-night-{density}"):
            target = res / folder / "ic_launcher.png"
            if target.parent.exists():
                draw_mark(px, fg=WHITE, bg=BLUE, rounded=True, mark_scale=0.6).save(target)

    print("Yakri app icons regenerated.")


if __name__ == "__main__":
    main()
