"""Collect publicly linked Aju category metadata after prior 3 sample reviews."""
import csv
import json
from batch5_aju import parse,MANUFACTURER
from fetch import ROOT,fetch
from harvest import possible

def run():
    reviews=json.loads((ROOT/'batch5_aju_reviews.json').read_text())
    assert len(reviews)>=3 and all(x['reviewed'] for x in reviews)
    inventory=list(csv.DictReader((ROOT.parent/'inventory.csv').open(encoding='utf-8-sig')))
    output=[];checks=[]
    for category in range(79,88):
        url=f'https://ajupharm.co.kr/{category}'
        access=fetch(url);check={'category':category,'url':url,'accessEvidence':access,'complete':False}
        if access.get('status')!=200:
            checks.append(check);break
        text=(ROOT/access['file']).read_text(errors='replace')
        products=parse(text,url)
        for row in products:
            linked,status=possible(row['productName'],MANUFACTURER,inventory)
            row.update(possibleItemSeqs=[x['itemSeq'] for x in linked],identityStatus=status,matchingEvidence='same manufacturer and normalized name/family; form/strength/package identity pending',photoType='unreviewed',rightsStatus='unconfirmed',publishStatus='not_approved')
            output.append(row)
        check['firstPageProducts']=len(products);checks.append(check)
        output=list({(x['productPage'],x['imageUrl']):x for x in output}.values())
        (ROOT/'aju_category_candidates.json').write_text(json.dumps(output,ensure_ascii=False,indent=2))
        (ROOT/'aju_category_checkpoint.json').write_text(json.dumps(checks,ensure_ascii=False,indent=2))
        print(category,len(products),len(output),flush=True)

if __name__=='__main__':run()
