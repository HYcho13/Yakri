#!/usr/bin/env python3
"""Generate editable YakRi business-model and architecture posters."""

from __future__ import annotations

import base64
from pathlib import Path
from xml.sax.saxutils import escape


ROOT = Path(__file__).resolve().parents[2]
INK = "#183443"
DARK = "#0C2934"
TEAL = "#078C8C"
MINT = "#82DAD3"
BODY = "#304B58"
MUTED = "#607784"
BORDER = "#DCE7EA"
BG = "#F7F9FB"
WHITE = "#FFFFFF"
SOFT = "#E8F5F2"
AMBER = "#FFF0D5"
FONT = "Apple SD Gothic Neo, Noto Sans KR, sans-serif"


class Canvas:
    def __init__(self, width: int, height: int, title: str):
        self.width = width
        self.height = height
        self.parts = [
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
            f'viewBox="0 0 {width} {height}" role="img" aria-label="{escape(title)}">',
            f'<title>{escape(title)}</title>',
            '<defs><marker id="arrow" markerWidth="11" markerHeight="11" refX="8" '
            'refY="5.5" orient="auto"><path d="M1 1 L9 5.5 L1 10" fill="none" '
            'stroke="#078C8C" stroke-width="2.2" stroke-linecap="round" '
            'stroke-linejoin="round"/></marker></defs>',
        ]
        self.rect(0, 0, width, height, BG)

    def rect(self, x, y, width, height, fill, radius=0, stroke="none", sw=1):
        self.parts.append(
            f'<rect x="{x}" y="{y}" width="{width}" height="{height}" rx="{radius}" '
            f'fill="{fill}" stroke="{stroke}" stroke-width="{sw}"/>'
        )

    def text(self, x, y, value, size=24, color=INK, weight=500, anchor="start", spacing=0):
        self.parts.append(
            f'<text x="{x}" y="{y}" fill="{color}" font-family="{FONT}" '
            f'font-size="{size}" font-weight="{weight}" text-anchor="{anchor}" '
            f'letter-spacing="{spacing}">{escape(value)}</text>'
        )

    def lines(self, x, y, values, size=24, gap=36, color=BODY, weight=500):
        for index, value in enumerate(values):
            self.text(x, y + index * gap, value, size=size, color=color, weight=weight)

    def rule(self, x1, y1, x2, y2, color=BORDER, width=2, arrow=False):
        marker = ' marker-end="url(#arrow)"' if arrow else ""
        self.parts.append(
            f'<path d="M{x1} {y1} L{x2} {y2}" fill="none" stroke="{color}" '
            f'stroke-width="{width}" stroke-linecap="round"{marker}/>'
        )

    def pill(self, x, y, width, label, fill=SOFT, color=TEAL, size=19):
        self.rect(x, y, width, 40, fill, 20)
        self.text(x + width / 2, y + 27, label, size=size, color=color, weight=800, anchor="middle")

    def card(self, x, y, width, height, eyebrow, title, body, fill=WHITE):
        self.rect(x, y, width, height, fill, 26, BORDER, 2)
        self.text(x + 32, y + 47, eyebrow, 19, TEAL, 800, spacing=1)
        self.text(x + 32, y + 94, title, 31, INK, 800)
        self.lines(x + 32, y + 139, body, size=21, gap=33, color=BODY)

    def image(self, x, y, width, height, path):
        mime = "image/png" if path.suffix.lower() == ".png" else "image/svg+xml"
        encoded = base64.b64encode(path.read_bytes()).decode("ascii")
        self.parts.append(
            f'<image x="{x}" y="{y}" width="{width}" height="{height}" '
            f'href="data:{mime};base64,{encoded}"/>'
        )

    def save(self, path: Path):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("".join(self.parts) + "</svg>\n", encoding="utf-8")


def business_poster():
    c = Canvas(1400, 2050, "YakRi 비즈니스 모델 - 현재 시연과 검증할 사업 가설")
    c.rect(0, 0, 1400, 325, INK)
    c.text(72, 72, "YAKRI  /  BUSINESS MODEL", 21, MINT, 800, spacing=2)
    c.text(72, 158, "약품 확인에서 약국 문의까지", 56, WHITE, 800)
    c.text(72, 220, "사용자 헛걸음을 줄이는 연결 구조", 43, WHITE, 700)
    c.text(74, 274, "현재는 졸업 프로젝트 시연 · 수익모델은 검증 전 가설", 23, "#C5D6DE", 500)
    c.rect(1082, 42, 245, 246, WHITE, 22)
    c.image(1107, 56, 195, 195, ROOT / "source/YakRi_웹시연_QR.png")
    c.text(1204, 273, "웹 시연 QR", 20, TEAL, 800, anchor="middle")

    c.rect(70, 365, 1260, 181, WHITE, 26, BORDER, 2)
    c.pill(102, 390, 135, "문제", AMBER, INK)
    c.text(103, 468, "방문 전 약품 정보를 확인하려면 여러 약국에 반복 문의해야 합니다.", 30, INK, 800)
    c.text(104, 513, "YakRi는 제품 확인과 문의 상태를 한 흐름으로 묶어 이 불편을 검증합니다.", 23, MUTED)

    c.text(73, 610, "01  서비스 흐름", 27, TEAL, 800)
    flow = [
        (73, "약품명 확인", "촬영·직접 입력"),
        (395, "공식 제품 선택", "사용자 확인"),
        (717, "약국 선택·문의", "시연은 QA 수신함"),
        (1039, "수동 응답 확인", "시각·만료 표시"),
    ]
    for index, (x, title, sub) in enumerate(flow):
        c.rect(x, 636, 288, 158, WHITE, 22, BORDER, 2)
        c.pill(x + 20, 654, 48, f"{index + 1:02d}")
        c.text(x + 20, 735, title, 27, INK, 800)
        c.text(x + 20, 768, sub, 19, MUTED)
        if index < 3:
            c.rule(x + 294, 712, x + 319, 712, TEAL, 3, True)

    c.text(73, 857, "02  누구에게 어떤 가치를 주나", 27, TEAL, 800)
    c.card(72, 885, 402, 321, "이용자  /  시연 가능", "확인 경로를 묶음", [
        "처방전·약봉투에서 약 이름 후보", "공식 품목을 직접 고르고 문의", "유효 응답을 확인한 뒤 전화 재확인"
    ])
    c.card(499, 885, 402, 321, "약국  /  파일럿 전", "약국 업무 가설", [
        "프로젝트 QA 담당자 화면 구현", "실제 약국 업무 적용은 검증 전", "업무시간 절감은 아직 미측정"
    ])
    c.card(926, 885, 402, 321, "운영자  /  프로젝트", "권한과 기록 관리", [
        "계정·가입 검토와 문의 운영", "동의·증빙 접근 사유와 감사", "실제 약사 자격 검증은 별도"
    ])

    c.text(73, 1268, "03  비용과 수익의 현재 위치", 27, TEAL, 800)
    c.rect(72, 1295, 1256, 315, WHITE, 26, BORDER, 2)
    c.pill(102, 1320, 170, "현재  /  무수익")
    c.text(102, 1392, "시연 서비스", 29, INK, 800)
    c.lines(102, 1434, ["앱·웹·서버 시연 운영", "데이터·지도·심사 비용 산정 전"], 20, 34)
    c.rule(485, 1325, 485, 1574, BORDER, 2)
    c.pill(517, 1320, 172, "가설  /  B2B", AMBER, INK)
    c.text(517, 1392, "약국 정액 업무 도구", 29, INK, 800)
    c.lines(517, 1434, ["문의함·응답 이력·운영 관리", "지불 의사·계약 구조 미검증"], 20, 34)
    c.rule(904, 1325, 904, 1574, BORDER, 2)
    c.pill(936, 1320, 172, "가설  /  B2G", AMBER, INK)
    c.text(936, 1392, "공공 협력 가능성", 29, INK, 800)
    c.lines(936, 1434, ["지자체·보건소 대상 검토", "수요·조달·법률 검토 전"], 20, 34)
    c.text(103, 1576, "문의 건당 수수료 · 유료 우선 노출 · 의약품 결제·배송은 현재 모델에 포함하지 않음", 19, TEAL, 700)

    c.text(73, 1670, "04  다음에 확인할 증거", 27, TEAL, 800)
    c.rect(72, 1698, 1256, 197, SOFT, 26)
    c.lines(103, 1748, [
        "① 실제 약국 3~5곳 인터뷰 목표  ·  현재 참여·지불의사 실측 0건",
        "② 전화 방식과의 시간·수정 횟수 비교  ·  사용자 실기기 왕복 확인",
        "③ 운영·약사 권한·개인정보·계약 구조 검토 후 사업화 판단",
    ], 22, 45, INK, 600)

    c.rect(0, 1934, 1400, 116, INK)
    c.text(72, 1982, "YAKRI  /  BUSINESS HYPOTHESIS", 19, MINT, 800, spacing=1)
    c.text(72, 2019, "구현 사실과 수익 가설을 구분한 2026.10.16 정리 · QR은 웹 시연용", 19, "#CAD9DF")
    c.save(ROOT / "source/YakRi_비즈니스모델_포스터_2026-10-16.svg")


def architecture_poster():
    c = Canvas(2400, 1600, "YakRi 시스템 아키텍처 2026-10-16")
    c.rect(0, 0, 2400, 215, DARK)
    c.text(72, 64, "YakRi  /  약리", 26, MINT, 800)
    c.text(72, 132, "SYSTEM ARCHITECTURE", 61, WHITE, 800)
    c.text(74, 183, "약품명 확인 → 공식 제품 선택 → 프로젝트 문의·수동 응답", 27, "#C5D6DE")

    headers = [(72, "01  CLIENT & DEVICE"), (820, "02  SUPABASE"), (1654, "03  EXTERNAL & DEPLOY")]
    for x, value in headers:
        c.text(x, 265, value, 27, TEAL, 800)

    c.card(72, 300, 650, 255, "환자 앱  /  Flutter", "iOS · Android", [
        "로그인 · 약품 검색 · 지도 · 문의", "공식 제품·함량을 사용자 직접 선택", "시연 약국 한 곳을 직접 선택"
    ])
    c.card(72, 580, 650, 220, "기기 내 처리  /  원본 비전송", "처방전·약봉투 OCR", [
        "Apple Vision / Google ML Kit 한국어", "민감정보 제외 · 12×16 가림 미리보기", "촬영 임시 원본 삭제"
    ], SOFT)
    c.card(72, 825, 650, 220, "웹 포털  /  React + Vite PWA", "사용자 · 담당자 화면", [
        "사용자 검색·내 문의", "프로젝트 담당자 수동 수신·응답", "Cloudflare Pages에 정적 배포"
    ])
    c.card(72, 1070, 650, 207, "관리자  /  권한 분리", "가입·증빙·운영 검토", [
        "심사 사유와 접근 감사", "QA 계정과 실제 면허 검증은 분리"
    ])

    c.card(820, 300, 750, 195, "인증·권한", "Supabase Auth + 서버 역할 확인", [
        "사용자 세션 · 약국 소속/승인 · 관리자 분리", "공개 클라이언트에 비밀키를 배포하지 않음"
    ])
    c.card(820, 520, 750, 256, "업무 API", "PostgreSQL RPC + Edge Functions", [
        "기준정보 검색 · 문의 생성/조회/취소", "담당자 품목별 수동 응답 · 만료 처리", "place-search · 사업자 확인 · 동의 증빙 API"
    ])
    c.card(820, 800, 750, 263, "데이터 계층", "PostgreSQL + PostGIS + RLS", [
        "medicines · pharmacies · user agreements", "inquiries / items / targets / responses", "demo_inquiries는 운영 문의와 별도"
    ])
    c.card(820, 1088, 750, 189, "비공개 증빙", "Storage + 감사 기록", [
        "선택 동의 서명·약국 증빙 비공개", "소유자/지정 관리자 인증 경로"
    ])

    c.card(1654, 300, 674, 207, "공식 기준정보", "심평원 · 식약처", [
        "약품명·코드·분류 / 약국 기본 정보", "공개 원본 검증·수동 갱신"
    ])
    c.card(1654, 532, 674, 207, "장소와 지도", "Kakao Maps · Kakao Local", [
        "앱 지도 SDK · 서버 경유 장소 검색", "키 미설정 시 OSM 대체 지도"
    ])
    c.card(1654, 764, 674, 188, "정적 웹 배포", "Cloudflare Pages", [
        "환자 웹 · 담당자 PWA · 관리자 웹", "HTTPS 공개 시연 주소"
    ])
    c.card(1654, 977, 674, 300, "시연 경계  /  실제 약국 아님", "프로젝트 QA 수신함", [
        "공개 목록 약국 = 가입·재고 보증 아님", "시연 담당자 응답 = 약사 답변 아님", "실제 약사 자격·계약·실기기 E2E 대기"
    ], AMBER)

    # The arrows denote authenticated data/API flow, not image transfer.
    c.rule(727, 401, 808, 401, TEAL, 4, True)
    c.parts.append(
        '<path d="M727 930 L766 930 L766 649 L808 649" fill="none" '
        'stroke="#078C8C" stroke-width="4" stroke-linecap="round" '
        'stroke-linejoin="round" marker-end="url(#arrow)"/>'
    )
    c.rule(1575, 649, 1641, 649, TEAL, 4, True)
    c.rule(1195, 500, 1195, 511, TEAL, 4, True)
    c.rule(1195, 780, 1195, 791, TEAL, 4, True)

    c.rect(72, 1320, 2256, 186, INK, 25)
    c.text(105, 1370, "CORE SERVICE FLOW", 21, MINT, 800, spacing=1)
    c.text(105, 1421, "기기 내 OCR / 직접 입력   →   공식 품목 선택   →   사용자 직접 약국 선택   →   문의   →   담당자 수동 응답", 29, WHITE, 800)
    c.text(105, 1470, "원본 사진 비전송 · RLS/소유권 분리 · 응답 시각과 만료 표시 · 재고/조제 가능 자동 보증 없음", 22, "#C5D6DE")
    c.text(74, 1560, "기준: docs/ARCHITECTURE.md · PROJECT_PLAN.md · LEGAL_COMPLIANCE.md  |  2026.10.16 구조 요약", 19, MUTED)
    c.save(ROOT / "docs/diagrams/YakRi_SYSTEM_ARCHITECTURE_2026-10-16.svg")


if __name__ == "__main__":
    business_poster()
    architecture_poster()
