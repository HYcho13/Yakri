"""Read cached official product pages and linked terms. Never infer permission."""
import html,json,re
from urllib.parse import urljoin,urlparse
from fetch import ROOT,fetch

def plain(text):
    text=re.sub(r'<!--[\s\S]*?-->','',text)
    return html.unescape(re.sub('<[^>]*>',' ',text))

def run():
    items=json.loads((ROOT/'app_review_bundle.json').read_text())['items'];providers={}
    for row in items:providers.setdefault(row['manufacturer'],row['sourceUrl'])
    results=[]
    for manufacturer,url in providers.items():
        access=fetch(url);result=dict(manufacturer=manufacturer,sourceUrl=url,sourceAccess=access,rightsStatus='unconfirmed',appDisplayAllowed=False,cropAllowed=False,cacheAllowed=False,checks=[],complete=False)
        if access.get('status')==200:
            text=(ROOT/access['file']).read_text(errors='replace')
            result['copyrightEvidence']=[plain(line).strip()[:500] for line in text.splitlines() if re.search(r'copyright|rights reserved|저작권|무단.{0,5}복제',line,re.I)][:8]
            links=[]
            for href,body in re.findall(r'<a[^>]*href=["\x27]([^"\x27]+)["\x27][^>]*>([\s\S]*?)</a>',text,re.I):
                target=urljoin(url,html.unescape(href));label=plain(body).strip()
                if urlparse(target).netloc!=urlparse(url).netloc:continue
                if re.search(r'이용약관|이용조건|저작권|terms|copyright|legal.notice',label+' '+target,re.I) and target not in links:links.append(target)
            # The observed Yuyu footer's general info link is the usage terms page.
            if manufacturer=='(주)유유제약':links.append('https://yuyu.co.kr/ko/etc/info/')
            for target in dict.fromkeys(links):
                check=fetch(target);entry=dict(url=target,access=check)
                if check.get('status')==200:
                    body=(ROOT/check['file']).read_text(errors='replace');body=plain(body)
                    entry['relevantPassages']=[body[max(0,m.start()-100):m.end()+220] for m in re.finditer(r'저작권|복제|영리|재사용|지적재산|이용허락|배포|copyright|license',body,re.I)][:30]
                result['checks'].append(entry)
                if check.get('status') in [403,429] or check.get('error'):break
            result['finding']='No approval inferred from product availability/copyright/privacy policy; explicit license scope requires human review'
        else:result['finding']='Access failed; terms unavailable, no permission inferred'
        results.append(result);(ROOT/'provider_usage_audit.json').write_text(json.dumps(results,ensure_ascii=False,indent=2));print(manufacturer,access.get('status'),'terms routes',len(result['checks']),flush=True)

if __name__=='__main__':run()
