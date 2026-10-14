"""Build the standalone YakRi technology poster from checked-in brand assets."""

from __future__ import annotations

import base64
import copy
import pathlib
import unicodedata
import xml.etree.ElementTree as ET


ROOT = pathlib.Path(__file__).resolve().parents[1]
SOURCE = ROOT / "source"
LOGOS = next(
    path
    for path in SOURCE.iterdir()
    if path.is_dir() and unicodedata.normalize("NFC", path.name) == "기술스택"
)
OUTPUT = SOURCE / "YakRi_기술스택_적용_포스터.svg"
SVG = "http://www.w3.org/2000/svg"
ET.register_namespace("", SVG)

INK = "#10212B"
NAVY = "#183443"
TEAL = "#176F76"
MINT = "#82DAD3"
MUTED = "#566572"
LINE = "#D5E0E5"
BG = "#F7F9FB"
FONT = "Pretendard, Apple SD Gothic Neo, Noto Sans KR, sans-serif"


def tag(name: str) -> str:
    return f"{{{SVG}}}{name}"


def element(parent: ET.Element, name: str, **attributes: object) -> ET.Element:
    return ET.SubElement(
        parent,
        tag(name),
        {key.replace("_", "-"): str(value) for key, value in attributes.items()},
    )


def box(parent: ET.Element, x: int, y: int, width: int, height: int, *,
        fill: str = "#FFFFFF", stroke: str = "none", radius: int = 0) -> None:
    element(parent, "rect", x=x, y=y, width=width, height=height,
            rx=radius, fill=fill, stroke=stroke)


def label(parent: ET.Element, value: str, x: int, y: int, *, size: int = 22,
          color: str = INK, weight: int = 400, spacing: int = 0) -> None:
    node = element(parent, "text", x=x, y=y, fill=color, font_family=FONT,
                   font_size=size, font_weight=weight, letter_spacing=spacing)
    node.text = value


def inline_svg(parent: ET.Element, path: pathlib.Path, x: int, y: int,
               size: int) -> None:
    original = ET.parse(path).getroot()
    view_box = original.attrib.get("viewBox")
    if not view_box:
        width = original.attrib["width"].removesuffix("px")
        height = original.attrib["height"].removesuffix("px")
        view_box = f"0 0 {width} {height}"
    nested = element(parent, "svg", x=x, y=y, width=size, height=size,
                     viewBox=view_box, fill=INK)
    for key in ("style", "preserveAspectRatio"):
        if key in original.attrib:
            nested.set(key, original.attrib[key])
    for child in original:
        nested.append(copy.deepcopy(child))


def logo_chip(parent: ET.Element, name: str, title: str, x: int, y: int,
              width: int = 372) -> None:
    box(parent, x, y, width, 64, fill=BG, stroke=LINE, radius=16)
    path = LOGOS / f"{name}.svg"
    if name == "orbstack":
        payload = base64.b64encode((LOGOS / "orbstack.png").read_bytes()).decode()
        element(parent, "image", x=x + 15, y=y + 12, width=40, height=40,
                href=f"data:image/png;base64,{payload}")
    else:
        inline_svg(parent, path, x + 15, y + 12, 40)
    label(parent, title, x + 67, y + 41, size=20, weight=700)


def section(parent: ET.Element, y: int, height: int, number: str,
            title: str, description: str, entries: list[tuple[str, str]],
            *, columns: int = 3) -> None:
    box(parent, 76, y, 1248, height, fill="#FFFFFF", stroke=LINE, radius=26)
    box(parent, 106, y + 33, 50, 50, fill="#E8F1F3", radius=15)
    label(parent, number, 117, y + 66, size=24, color=TEAL, weight=800)
    label(parent, title, 178, y + 67, size=30, weight=800)
    label(parent, description, 108, y + 113, size=19, color=MUTED)
    width = 372 if columns == 3 else 280
    step = 388 if columns == 3 else 296
    for index, (icon, text) in enumerate(entries):
        row, column = divmod(index, columns)
        logo_chip(parent, icon, text, 108 + column * step,
                  y + 140 + row * 78, width)


def main() -> None:
    root = ET.Element(tag("svg"), {
        "width": "1400", "height": "2050", "viewBox": "0 0 1400 2050",
        "role": "img", "aria-label": "YakRi 기술 스택과 적용 기능 포스터",
    })
    element(root, "title").text = "YakRi 기술 스택과 적용 기능"
    element(root, "desc").text = (
        "환자 앱, 기기 내 OCR, 공식 제품·지도 검색, 웹 포털, 서버와 개발 도구의 적용 관계. "
        "오른쪽 위 QR은 앱 설치가 아닌 웹 시연 주소로 이동한다."
    )
    box(root, 0, 0, 1400, 2050, fill=BG)
    box(root, 0, 0, 1400, 350, fill=NAVY)
    label(root, "YAKRI  /  TECHNOLOGY IN USE", 78, 82,
          size=19, color=MINT, weight=800, spacing=2)
    label(root, "약리는 이렇게", 78, 168, size=64, color="#FFFFFF", weight=800)
    label(root, "연결됩니다", 78, 238, size=64, color="#FFFFFF", weight=800)
    label(root, "기술 스택 × 실제 적용 기능", 80, 300,
          size=25, color="#C2D0DD", weight=600)
    box(root, 1052, 49, 268, 278, fill="#FFFFFF", radius=24)
    inline_svg(root, SOURCE / "YakRi_웹시연_QR.svg", 1070, 65, 232)
    label(root, "웹 시연 QR", 1123, 313, size=20, color=TEAL, weight=800)

    box(root, 76, 383, 1248, 130, fill="#FFFFFF", stroke=LINE, radius=24)
    stages = ["처방전 촬영", "공식 제품 선택", "약국 문의", "담당자 응답"]
    for index, stage in enumerate(stages):
        x = 111 + index * 301
        box(root, x, 414, 46, 46, fill="#E8F1F3", radius=23)
        label(root, str(index + 1).zfill(2), x + 11, 445,
              size=19, color=TEAL, weight=800)
        label(root, stage, x, 483, size=21, weight=700)
        if index < 3:
            label(root, "→", x + 249, 450, size=27, color=TEAL, weight=700)

    section(root, 543, 344, "01", "처방전에서 약품명 찾기",
            "기기에서 글자를 읽고, 사용자가 공식 제품을 직접 확인합니다.", [
                ("flutter", "Flutter"), ("dart", "Dart"),
                ("apple", "Apple Vision"), ("swift", "Swift"),
                ("google", "Google ML Kit"), ("kotlin", "Kotlin"),
            ])
    section(root, 916, 344, "02", "제품과 가까운 약국 확인",
            "공식 제품코드·공공 약국 위치를 연결하고 거리를 계산합니다.", [
                ("supabase", "Supabase"), ("postgresql", "PostgreSQL"),
                ("postgis", "PostGIS"), ("kakao", "Kakao Maps"),
                ("openstreetmap", "OpenStreetMap"),
            ])
    section(root, 1289, 344, "03", "사용자 웹과 담당자 포털",
            "웹 검색, 품목별 수동 응답과 상태 갱신을 제공합니다.", [
                ("react", "React"), ("typescript", "TypeScript"),
                ("vite", "Vite"), ("threejs", "Three.js"),
                ("cloudflarepages", "Cloudflare Pages"),
            ])
    section(root, 1662, 240, "04", "계약과 팀 개발·검증",
            "API 필드를 맞추고 소스·로컬 DB 검사를 관리합니다.", [
                ("openapiinitiative", "OpenAPI"), ("git", "Git"),
                ("github", "GitHub"), ("orbstack", "OrbStack"),
            ], columns=4)
    box(root, 0, 1932, 1400, 118, fill=NAVY)
    label(root, "yakri-demo.pages.dev", 78, 1982,
          size=28, color="#FFFFFF", weight=800)
    label(root, "QR은 웹 시연 링크입니다 · iPhone 앱 설치 링크가 아닙니다", 78,
          2013, size=18, color="#C2D0DD")
    label(root, "Apple·Google 표시는 제공사 일반 로고입니다", 78,
          2038, size=15, color="#C2D0DD")
    label(root, "2026.10  /  YAKRI", 1095, 1999,
          size=17, color=MINT, weight=700)
    ET.ElementTree(root).write(OUTPUT, encoding="utf-8", xml_declaration=True)
    print(OUTPUT)


if __name__ == "__main__":
    main()
