"""Remaining even-provider public list route checks, no completeness inference."""
import html
import json
import re
from urllib.parse import urlparse
from fetch import ROOT,fetch

def run():
    seeds=json.loads((ROOT/'remaining_preflight.json').read_text());results=[]
    for provider in seeds:
        if provider['sourceRow']<64 or provider.get('accessEvidence',{}).get('status')!=200:continue
        home=provider['sourceUrl'];routes=[]
        for raw in provider.get('productRouteCandidates',[]):
            url=html.unescape(raw).split('#')[0]
            if urlparse(url).netloc!=urlparse(home).netloc:continue
            if any(s in url.lower() for s in ['.css','.js','sitemap','change','news','inquiry','view','wr_id=']):continue
            if url not in routes:routes.append(url)
        row={'sourceRow':provider['sourceRow'],'manufacturer':provider['manufacturer'],'sourceUrl':home,'identityStatus':'seed_identity_requires_review','rightsStatus':'unconfirmed','sampleGate':'not_passed','complete':False,'checks':[]}
        for url in routes[:2]:
            access=fetch(url);entry={'url':url,'accessEvidence':access}
            if access.get('status')==200:
                text=(ROOT/access['file']).read_text(errors='replace')
                entry['imageReferenceCount']=len(re.findall(r'<img\b',text,re.I));entry['titleEvidence']=re.search(r'<title[^>]*>(.*?)</title>',text,re.S|re.I).group(1).strip() if re.search(r'<title[^>]*>(.*?)</title>',text,re.S|re.I) else ''
                entry['usageConditionEvidence']=[re.sub('<[^>]*>','',line).strip()[:400] for line in text.splitlines() if 'all rights reserved' in line.lower() or 'copyright' in line.lower()][:3]
            row['checks'].append(entry)
            if access.get('status') in [403,429] or access.get('error'):break
        row['status']='public_route_evidence_only' if row['checks'] else 'no_product_list_route_verified'
        results.append(row);(ROOT/'batch6_route_checks.json').write_text(json.dumps(results,ensure_ascii=False,indent=2));print(provider['sourceRow'],len(row['checks']),flush=True)

if __name__=='__main__':run()
