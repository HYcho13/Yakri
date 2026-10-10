"""Next ten EVEN manufacturers only. Public homepage/robots; no product bulk yet."""
import json
import re
from urllib.parse import urljoin, urlparse
from fetch import ROOT, fetch

SEEDS = {
22: ('https://www.samjinpharm.co.kr/', 'KRX 20260316006153 company disclosure'),
24: ('https://www.daewoong.co.kr/ko/about/introduction', 'frozen priority official source'),
26: ('https://pharm.boryung.com/index.do', 'official product/company search result pharm.boryung.com'),
28: ('https://www.alvogenkorea.com/kr', 'KHIDI ALVOGEN company listing + official contact-us'),
30: ('https://kdpharma.co.kr/m/', 'frozen priority source'),
32: ('https://www.sinilpharm.com/', 'FSS company information 00137058'),
34: ('https://www.jeilpharm.co.kr/jeilpharm/?direct=Y', 'frozen priority source'),
36: ('https://www.medicakorea.com/', 'manufacturer leaflet IN_2019012500189_00.pdf homepage'),
38: ('https://dhnp.co.kr/', 'official company contact m16.php'),
}


def run():
    assignment = json.loads((ROOT/'assigned_manufacturers.json').read_text())['manufacturers']
    rows=[]
    for entry in assignment[10:20]:
        assert entry['sourceRow'] % 2 == 0
        seed=SEEDS.get(entry['sourceRow'])
        row={'sourceRow':entry['sourceRow'], 'manufacturer':entry['manufacturer'], 'sampleGate':'not_started', 'rightsStatus':'unconfirmed'}
        if not seed:
            row.update(status='official_domain_discovery_pending'); rows.append(row); continue
        url,evidence=seed
        row.update(homeUrl=url,identityEvidence=evidence)
        response=fetch(url)
        row['accessEvidence']=response
        row['status']='homepage_access_only_no_photo_success'
        if response.get('status')==200 and response.get('file'):
            text=(ROOT/response['file']).read_text(errors='replace')
            if any(s in text.lower() for s in ['web firewall security policies','request / response that are contrary']):
                row['status']='access_restriction_body_stop'
                stops=json.loads((ROOT/'stopped_hosts.json').read_text())
                stops[urlparse(url).netloc]={'reason':'homepage WAF block body; no bypass', 'evidenceUrl':url}
                (ROOT/'stopped_hosts.json').write_text(json.dumps(stops,ensure_ascii=False,indent=2))
            else:
                links=[urljoin(response.get('finalUrl',url),link) for link in re.findall(r'(?:href|src)=["\x27]([^"\x27]+)["\x27]',text,re.I)]
                row['productRouteCandidates']=list(dict.fromkeys(link for link in links if any(word in link.lower() for word in ['product','medicine','drug','goods','sitemap'])))[:40]
                row['titleEvidence']=re.sub('<[^>]+>','',re.search(r'<title[^>]*>(.*?)</title>',text,re.S|re.I).group(1)).strip() if re.search(r'<title[^>]*>(.*?)</title>',text,re.S|re.I) else ''
        else:
            row['status']='access_unconfirmed_or_stopped'
        rows.append(row)
        (ROOT/'batch3_preflight.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2))
        print(entry['sourceRow'],entry['manufacturer'],row['status'],len(row.get('productRouteCandidates',[])),flush=True)
    (ROOT/'batch3_preflight.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2))


if __name__=='__main__': run()
