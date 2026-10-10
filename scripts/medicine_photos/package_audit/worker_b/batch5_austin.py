"""Public Austin list with POST detail references preserved, no guessed GET routes."""
import csv
import html
import json
import re
from urllib.parse import urljoin
from fetch import ROOT,fetch
from harvest import possible

URL='https://www.jeyak.co.kr/sub02/sub01.php'

def run():
    ledger=json.loads((ROOT/'requests.json').read_text());text=(ROOT/ledger[URL]['file']).read_text(errors='replace')
    inventory=list(csv.DictReader((ROOT.parent/'inventory.csv').open(encoding='utf-8-sig')));rows=[]
    for uid,body in re.findall(r'<div class="b_medi_bx" onclick=\x27reg_view\("(\d+)"\)\x27>([\s\S]*?)(?=<div class="b_medi_bx"|</form>)',text):
        image=re.search(r'background:url\("([^"\x27]+)"\)',body);name=re.search(r'<p class="b_tit">(.*?)</p>',body,re.S)
        if not image or not name:continue
        label=html.unescape(re.sub('<[^>]+>','',name.group(1)));linked,status=possible(label,'오스틴제약(주)',inventory)
        row=dict(manufacturer='오스틴제약(주)',productName=label,productPage=URL,publicDetailForm={'method':'POST','action':URL,'uid':uid,'type':'view'},imageUrl=urljoin(URL,image.group(1)),sourceListUrl=URL,possibleItemSeqs=[x['itemSeq'] for x in linked],identityStatus=status,matchingEvidence='same manufacturer plus name/family only; uid is site ID, not MFDS',photoType='unreviewed',rightsStatus='unconfirmed',publishStatus='not_approved')
        if len(rows)<3:
            row['imageAccess']=fetch(row['imageUrl'])
            if row['imageAccess'].get('status')==200:
                from PIL import Image
                with Image.open(ROOT/row['imageAccess']['file']) as image:row['imageDimensions']=list(image.size)
        rows.append(row);(ROOT/'austin_preflight_candidates.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2))
    print(len(rows),len({c for x in rows for c in x['possibleItemSeqs']}),flush=True)

if __name__=='__main__':run()
