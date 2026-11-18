"""Render a downloaded public pharmacy template and a separate synthetic QA sheet.

Public values are extracted unchanged; neither fixture represents Korean stock.
Requires reportlab. Run with the public HTML path as argument.
"""
import csv
import hashlib
import json
import sys
from html.parser import HTMLParser
from pathlib import Path
from reportlab.lib import colors
from reportlab.lib.pagesizes import landscape, A4
from reportlab.lib.styles import getSampleStyleSheet
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'data/samples/printed_inventory_20261117'
class TableParser(HTMLParser):
    def __init__(self):
        super().__init__(); self.depth=0; self.cell=False; self.text=''; self.row=[]; self.rows=[]
    def handle_starttag(self, tag, attrs):
        if tag=='table': self.depth+=1
        if self.depth and tag=='tr': self.row=[]
        if self.depth and tag in ('td','th'): self.cell=True; self.text=''
    def handle_data(self, data):
        if self.cell: self.text+=data
    def handle_endtag(self, tag):
        if self.depth and tag in ('td','th'): self.row.append(self.text.strip()); self.cell=False
        if self.depth and tag=='tr': self.rows.append(self.row)
        if tag=='table': self.depth-=1

def render(name, heading, note, rows):
    doc=SimpleDocTemplate(str(OUT/name),pagesize=landscape(A4),leftMargin=30,rightMargin=30,topMargin=32,bottomMargin=30)
    style=getSampleStyleSheet()
    table=Table(rows,repeatRows=1,colWidths=[(landscape(A4)[0]-60)/len(rows[0])]*len(rows[0]),rowHeights=40)
    table.setStyle(TableStyle([('FONTNAME',(0,0),(-1,-1),'Helvetica'),('FONTSIZE',(0,0),(-1,-1),11),('BACKGROUND',(0,0),(-1,0),colors.HexColor('#E1F2EE')),('GRID',(0,0),(-1,-1),.6,colors.HexColor('#56736D')),('VALIGN',(0,0),(-1,-1),'MIDDLE'),('LEFTPADDING',(0,0),(-1,-1),8)]))
    doc.build([Paragraph(heading,style['Title']),Spacer(1,12),Paragraph(note,style['BodyText']),Spacer(1,24),table])

if __name__=='__main__':
    html=Path(sys.argv[1]).read_bytes(); parser=TableParser();parser.feed(html.decode())
    rows=parser.rows[:4]
    assert rows[0]==['item_id','ndc_or_sku','name','category','location','quantity']
    assert len(rows)==4 and all(len(r)==6 for r in rows)
    OUT.mkdir(parents=True,exist_ok=True)
    (OUT/'public_table.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n')
    manifest={'url':'https://www.inventorily.net/pharmacy-inventory-template','retrieved_on':'2026-11-17','html_sha256':hashlib.sha256(html).hexdigest(),'kind':'Public sample table re-rendered locally for print OCR, not original vendor export','missing_fields':['unit','as_of','Korean catalog product_code'],'not_actual_stock':True}
    (OUT/'source_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    render('public_template_print.pdf','Public pharmacy inventory example','Inventorily public example - values unchanged, rendered locally. Units and stock timestamp are absent. Do not import as Korean stock.',rows)
    qa=[['product_code','display_name','quantity','unit'],['QA-PRINT-001','Synthetic stock item A','12','tablets'],['QA-PRINT-002','Synthetic stock item B','0','capsules']]
    render('synthetic_stock_print.pdf','YakRi synthetic OCR control','Synthetic QA only - invented products and quantities, not actual medicine or pharmacy stock. Source timestamp must be entered by reviewer.',qa)
    print(OUT)
