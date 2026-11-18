"""Build the Korean inventory research/roadmap PDF with embedded TTF fonts.

Usage: python scripts/build_inventory_report_pdf.py
Requires reportlab; fonts default to the author's installed Gmarket Sans.
"""
from pathlib import Path
import os
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib import colors
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.enums import TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.platypus import (
    SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, PageBreak,
    Flowable, KeepTogether,
)

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'output/pdf/YakRi_약국재고_조사및연동계획_2026-11-17.pdf'
FONTDIR = Path(os.environ.get('YAKRI_REPORT_FONT_DIR', Path.home() / 'Library/Fonts'))
pdfmetrics.registerFont(TTFont('Yakri', str(FONTDIR / 'GmarketSansTTFMedium.ttf')))
pdfmetrics.registerFont(TTFont('YakriB', str(FONTDIR / 'GmarketSansTTFBold.ttf')))
pdfmetrics.registerFontFamily('Yakri', normal='Yakri', bold='YakriB', italic='Yakri', boldItalic='YakriB')
INK = colors.HexColor('#122C36')
TEAL = colors.HexColor('#087D83')
MUTED = colors.HexColor('#536A73')
PALE = colors.HexColor('#EAF5F3')
LINE = colors.HexColor('#D4E2E4')
W = A4[0] - 92

styles = {
    'body': ParagraphStyle('body', fontName='Yakri', fontSize=9.4, leading=15.2,
        textColor=INK, wordWrap='CJK', spaceAfter=7),
    'small': ParagraphStyle('small', fontName='Yakri', fontSize=8, leading=12.3,
        textColor=MUTED, wordWrap='CJK', spaceAfter=5),
    'title': ParagraphStyle('title', fontName='YakriB', fontSize=27, leading=36,
        textColor=INK, wordWrap='CJK', spaceAfter=12),
    'h1': ParagraphStyle('h1', fontName='YakriB', fontSize=19, leading=27,
        textColor=INK, spaceAfter=12, wordWrap='CJK'),
    'h2': ParagraphStyle('h2', fontName='YakriB', fontSize=12, leading=18,
        textColor=TEAL, spaceBefore=11, spaceAfter=7, wordWrap='CJK'),
    'cell': ParagraphStyle('cell', fontName='Yakri', fontSize=8.4, leading=13.6,
        textColor=INK, wordWrap='CJK'),
    'head': ParagraphStyle('head', fontName='YakriB', fontSize=8.5, leading=13,
        textColor=colors.white, wordWrap='CJK'),
}

def p(text, kind='body'):
    return Paragraph(text, styles[kind])

def table(headers, rows, widths):
    values = [[p(x, 'head') for x in headers]]
    values += [[p(x, 'cell') for x in row] for row in rows]
    result = Table(values, colWidths=widths, hAlign='LEFT')
    result.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), INK),
        ('VALIGN', (0, 0), (-1, -1), 'TOP'),
        ('LEFTPADDING', (0, 0), (-1, -1), 10),
        ('RIGHTPADDING', (0, 0), (-1, -1), 10),
        ('TOPPADDING', (0, 0), (-1, -1), 9),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 9),
        ('ROWBACKGROUNDS', (0, 1), (-1, -1), [PALE, colors.white]),
        ('LINEBELOW', (0, 0), (-1, -1), .45, LINE),
    ]))
    return result

def callout(title, text):
    result = Table([[p(title, 'h2')], [p(text)]], colWidths=[W])
    result.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, -1), PALE),
        ('LEFTPADDING', (0, 0), (-1, -1), 15),
        ('RIGHTPADDING', (0, 0), (-1, -1), 15),
        ('TOPPADDING', (0, 0), (-1, 0), 6),
        ('BOTTOMPADDING', (0, -1), (-1, -1), 8),
    ]))
    return KeepTogether([result, Spacer(1, 10)])

class Flow(Flowable):
    def __init__(self, labels):
        super().__init__()
        self.labels = labels
        self.width, self.height = W, 64
    def draw(self):
        c = self.canv
        gap = 16
        width = (W-gap*(len(self.labels)-1))/len(self.labels)
        for i, label in enumerate(self.labels):
            x = i*(width+gap)
            c.setFillColor(PALE); c.setStrokeColor(LINE)
            c.roundRect(x, 10, width, 47, 6, fill=1, stroke=1)
            q = p(label, 'cell'); _, h = q.wrap(width-16, 46)
            q.drawOn(c, x+8, 33-h/2)
            if i < len(self.labels)-1:
                c.setStrokeColor(TEAL); c.line(x+width+3, 33, x+width+12, 33)
                c.line(x+width+9, 36, x+width+12, 33)
                c.line(x+width+9, 30, x+width+12, 33)

def page(c, doc):
    c.saveState()
    c.setFillColor(TEAL); c.rect(46, A4[1]-39, 25, 3, fill=1, stroke=0)
    c.setFont('YakriB', 8); c.setFillColor(INK)
    c.drawString(80, A4[1]-39, 'YakRi  /  INVENTORY INTEGRATION')
    c.setStrokeColor(LINE); c.line(46, 42, A4[0]-46, 42)
    c.setFont('Yakri', 7); c.setFillColor(MUTED)
    c.drawString(46, 28, '조사·계획 기준일 2026.11.17  |  졸업프로젝트 약리')
    c.drawRightString(A4[0]-46, 28, f'{doc.page} / 4')
    c.restoreState()

story = []
story += [p('RESEARCH &amp; ACTION PLAN', 'small'),
    p('약국 재고 관리 프로그램 조사<br/>및 YakRi 연동 해결 계획', 'title'),
    p('교수님 피드백 PF12-03: 재고 접근의 현실성과 약사 반복 업무 부담을 어떻게 해결할 것인가', 'small'),
    Spacer(1, 8),
    callout('채택한 방향', '단기에는 <b>제공이 허용된 재고 CSV 가져오기</b>를 검증하고, 장기에는 <b>약국·프로그램 업체와 협의한 읽기 전용 API 연동</b>을 추진한다. 현재 이용 권한을 확보한 프로그램은 없으며, 특정 제품 도입·계약 완료를 의미하지 않는다.'),
    p('01. 해결해야 할 문제', 'h2'),
    p('주변 약국을 찾는 기능만으로는 약의 보유 여부를 알기 어렵다. 문의가 늘 때마다 약사에게 제품 확인과 답변을 반복하도록 하면 오히려 업무가 증가할 수 있다. 재고 정보를 한 번에 가져오되, 최신성과 단위·제품 동일성을 함께 관리하는 경로가 필요하다.'),
    p('02. 국내 프로그램 조사 결과', 'h2'),
    table(['제품·계열', '공식 자료에서 확인', 'YakRi 연결의 미확인 조건'], [
        ['PM+20 / PIT3000 계열', 'PM+20 공식 매뉴얼에 구매재고·현재고 조회·재고 보정 기능이 설명되어 있다. [1]', '버전별 전체 재고 내보내기, 외부 API, 비용·반출 허용 조건'],
        ['유팜 / VAN Plus', '유팜 계열 제품이며, VAN Plus 공식 소개에 재고 관리·판매 통계 기능이 명시된다. [2]', '제품별 재고 범위, CSV 형식, 외부 제공·API 지원'],
        ['유팜 3초 ERP', '공식 안내에 바코드 검수와 입고·재고 반영 연계가 설명된다. [3]', '외부 서비스 연계 가능 여부·인증 방식·계약 조건'],
    ], [105, 202, W-307]),
    Spacer(1, 11),
    p('조사 해석', 'h2'),
    p('국내 약국용 재고 관리 제품은 존재한다. 다만 제품 기능 소개는 YakRi의 이용 권한이나 공개 API를 입증하지 않는다. 프로그램별 실제 이용률·시장점유율·고모님 약국의 사용 제품은 이번 조사로 확인하지 않았다.'),
    p('대한약사회는 2022년 KPIS 공급내역을 PIT3000/PM+20에 연계하는 시범사업을 안내했다. 연계 선례는 있지만, 공급·입고 정보만으로 판매·조제·반품·폐기 이후 현재 잔량을 보증할 수는 없다. [4]', 'small'),
    PageBreak(),
]

story += [p('SOLUTION 01', 'small'), p('단기 목표: 재고 CSV 가져오기', 'h1'),
    p('약국 한 곳의 허가된 20~50품목 샘플로 시작한다. 프로그램에 재고 내보내기 기능이 있는지 먼저 확인하고, 제공 가능한 경우에만 공통 양식으로 변환한다.'),
    Flow(['약국 PC<br/>현재고 내보내기', '공통 CSV 변환<br/>개인정보 제외', '제품·수량 대조<br/>미리보기', '약사 명시적 확정<br/>소속 재고 조회']),
    p('03. 최소 데이터와 검증 규칙', 'h2'),
    table(['필수 항목', '처리 원칙'], [
        ['제품코드·공식 제품명', '활성 기준정보와 정확히 대조. 함량·제형이 다르거나 이름이 맞지 않으면 자동 추론하지 않고 수정 요청.'],
        ['수량·단위', '0 이상 정수와 원자료 단위를 보존. 상자→정·캡슐 자동 환산 및 소수 잔량은 현재 미지원.'],
        ['재고 기준시각', '시간대를 포함해 저장. 업로드 시각과 구분하며 이전 자료의 덮어쓰기를 차단.'],
    ], [126, W-126]),
    Spacer(1, 9),
    p('보험코드·포장 바코드·업체 내부 코드는 서로 다를 수 있다. 실제 샘플을 받은 뒤 공식 코드표와 포장 단위에 맞춘 어댑터를 만든다. 코드 일부를 임의로 잘라 연결하지 않는다.'),
    p('04. 오류와 오래된 자료를 다루는 방법', 'h2'),
    p('잘못된 행이 있으면 반영을 잠그고 행별 오류를 보여준다. 미리보기 후 약사가 확정하기 전에는 재고를 바꾸지 않는다. 중복 확정과 동시 수정 충돌을 검사하며, 파일에서 빠진 품목은 기존 값을 유지한다.'),
    p('현재 입력 한도는 UTF-8 CSV 1MB·500품목/회다. 엑셀 파일은 CSV로 변환해야 하며 .xlsx 직접 입력은 미지원이다. 인쇄 재고표 OCR은 실제 샘플·정답 평가와 약사 수정/확정 절차를 갖춘 후 별도 확장한다.'),
    callout('재고 기록의 의미', 'CSV는 특정 시점의 기록이다. 24시간 경과 안내는 재확인을 돕는 지표이며, 현재 보유·판매·조제 가능을 보증하지 않는다. 출처와 기준시각을 항상 함께 관리한다.'),
    p('05. 첫 파일럿의 통과 기준', 'h2'),
    p('① 승인된 샘플의 출처·단위·시각을 추적할 수 있다. ② 미확인 제품은 반영되지 않는다. ③ 미리보기와 확정 후 수량이 원자료와 일치한다. ④ 다른 약국 계정의 조회·수정은 차단된다. ⑤ 내보내기·오류 수정·갱신에 걸리는 약사 시간을 기록한다.'),
    PageBreak(),
]

story += [p('SOLUTION 02', 'small'), p('장기 목표: 협의된 읽기 전용 API', 'h1'),
    p('CSV 갱신이 반복 업무가 되면 약국·프로그램 업체와 API 또는 읽기 전용 뷰 제공을 협의한다. 앱이 약국 DB에 직접 접속하지 않고, 서버가 승인된 최소 재고 필드만 받도록 한다.'),
    Flow(['약국 프로그램<br/>허용된 재고 뷰', '업체 API·커넥터<br/>읽기 전용', 'YakRi 서버<br/>권한·형식 검증', '승인된 약사 화면<br/>출처·시각 확인']),
    p('06. 협의해야 하는 조건', 'h2'),
    table(['영역', '합의 항목'], [
        ['데이터 제공', '약국 동의, 업체 반출 허용, 제공 필드·이용 목적·보관 범위, 비용·지원 조건'],
        ['연동 명세', 'DBMS·코드 종류·단위, 현재고 계산 기준, 갱신 주기·지연·호출 제한·정정 방법'],
        ['인증과 철회', '약국별 조회 범위, 서버 간 인증키 발급·갱신·폐기, 권한 철회와 접근 기록'],
        ['장애 처리', '타임아웃·재시도·중복 방지, 마지막 성공 시각, 오래된 자료 표시와 수동 확인 경로'],
    ], [95, W-95]),
    p('07. 보안과 데이터 경계', 'h2'),
    p('HTTPS로 서버 간 통신하고, 인증키와 DB 비밀번호는 서버에만 둔다. 승인된 소속 약국·유효 로그인 세션으로 접근을 제한한다. 환자명·주민번호·처방·판매 장부는 수집 범위에서 제외한다. CSV 원본 대신 허용된 재고 열만 전송한다.'),
    p('허용 열 안에 잘못 들어간 개인정보까지 자동 검출한다고 보장하지 않는다. 약국에서 재고 전용 파일을 제공하도록 하고 미리보기에서도 내용을 확인한다.'),
    callout('자동 응답은 별도 단계', '약사가 선택한 품목의 응답과 ON/OFF 기능은 데이터 최신성·유효기간·중단/수정 기준을 먼저 합의한 뒤 검토한다. 기존 랜덤 모의 답변이나 CSV 수량을 실제 약사의 현재 재고 응답으로 취급하지 않는다.'),
    p('설계 유지 원칙', 'h2'),
    p('기존 앱 DB인 Supabase/PostgreSQL은 유지한다. 별도 MySQL은 커넥터 동작을 확인하는 합성 환경이며, PM+20·유팜의 실제 DBMS가 MySQL이라는 뜻이 아니다. 실제 업체 시스템에 쓰기·조제·판매 처리를 요청하는 기능은 이 계획의 범위가 아니다.'),
    PageBreak(),
]

story += [p('EVIDENCE &amp; NEXT STEPS', 'small'), p('현재 상태와 실행 순서', 'h1'),
    table(['구분', '현재 상태·다음 작업'], [
        ['소스·로컬 검증 완료', 'CSV 미리보기/확정·소속별 조회, MySQL 합성 재고 2건의 인증 API 수신, 로컬 RPC 반영/조회 검사. 운영 서비스 연결 완료와는 구분한다.'],
        ['검증 기록', '11월 17일 기록: Flutter 전체 337개, 웹 185개, Edge handler 7개 및 Node API 테스트 통과. 추가 문서 선택기 복귀 검사는 관련 4개 재실행으로 통과. 이번 PDF 작업에서 기능 검사를 재실행하지 않았다.'],
        ['외부 조건 대기', '실제 약국 프로그램/버전·가림 재고 샘플, 반출 허용, API·비용·지원 협의. 실제 업체 DB 연결은 아직 없다.'],
        ['배포·현장 검증 대기', '운영 DB/함수 배포·HTTPS 커넥터 구성, 앱/웹 전체 QA·기기 설치, 실제 약사 업무 시간과 실물 재고 대조.'],
    ], [113, W-113]),
    p('08. 단계별 실행 계획', 'h2'),
    p('<b>단기 A | 자료 확보:</b> 협조 약국 한 곳에서 프로그램명·버전, 재고 CSV 가능 여부, 개인정보 없는 20~50행 샘플을 확인한다. 불가능하면 업체에 지원 여부를 문의할 초안을 준비한다.'),
    p('<b>단기 B | 파일럿:</b> 열/코드/단위 매핑 → 미리보기·확정 → 원자료·실물 대조 → 반복 갱신을 검증한다. 오류·누락률, 작업 시간, 자료 지연을 기록하고 사용 지속 여부를 판단한다.'),
    p('<b>장기 C | 업체 연동:</b> 허용·비용·인증·갱신 책임이 합의되면 읽기 전용 API를 연결한다. 갱신 지연·장애·권한 철회 검사를 통과한 뒤 참여 약국을 확대한다. 계약 전 도입 시점은 확정하지 않는다.'),
    p('09. 공식 출처와 조사 한계', 'h2'),
]

sources = [
    ('[1] PM+20 공식 통합 매뉴얼 - 구매재고·재고 보정', 'www.pmplus20.kr', 'https://www.pmplus20.kr/PMPlus20_Manual/%ED%86%B5%ED%95%A9_PMPLUS20_.pdf'),
    ('PM+20 공식 서비스 게시판 - 제품 운영 확인', 'charge.health.kr', 'https://charge.health.kr/PMPlus20/board'),
    ('[2] GC메디아이 유팜 VAN Plus - 재고 관리 소개', 'www.upharm.co.kr', 'https://www.upharm.co.kr/Home/Sub02'),
    ('[3] 유팜 3초 ERP - 입고 검수·재고 반영 안내', 'auth.upharm.co.kr', 'https://auth.upharm.co.kr/inspection'),
    ('[4] 대한약사회 - 2022년 재고 관리 자동화 시범사업', 'www2.kpanet.or.kr', 'https://www2.kpanet.or.kr/news/jibu_news_view.jsp?dep1_data_val=&amp;dep2_data_val=&amp;intPageNo=21&amp;keyField=&amp;oid=6677&amp;region_code=&amp;s_class=kpa_news&amp;searchField='),
]
for title, domain, url in sources:
    story.append(p(f'<link href="{url}" color="#087D83"><u>{title}</u></link>  |  {domain}', 'small'))
story += [Spacer(1, 5), p('공식 제품 기능·매뉴얼 조사와 저장소의 11월 17일 검증 기록을 종합했다. 공급사 API 명세·이용 허가·실제 현재고 샘플은 미확보 상태이며, 현장 도입 효과는 아직 측정하지 않았다. 상세 원문: docs/reports/PHARMACY_INVENTORY_INTEGRATION_RESEARCH_2026-11-17.md', 'small')]

OUT.parent.mkdir(parents=True, exist_ok=True)
doc = SimpleDocTemplate(str(OUT), pagesize=A4, rightMargin=46, leftMargin=46,
    topMargin=64, bottomMargin=56, title='YakRi 약국 재고 관리 프로그램 조사 및 연동 해결 계획',
    author='YakRi 졸업프로젝트팀', subject='CSV 단기 도입과 읽기 전용 API 장기 연동 계획')
doc.build(story, onFirstPage=page, onLaterPages=page)
print(OUT)
