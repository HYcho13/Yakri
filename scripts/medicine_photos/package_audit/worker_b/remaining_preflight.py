"""Preserve every remaining even row; inspect only recorded official-source seeds."""
import json
import re
from urllib.parse import urlparse,urljoin
from fetch import ROOT,fetch


def run():
    assignment=json.loads((ROOT/'assigned_manufacturers.json').read_text())['manufacturers']
    rows=[]
    for item in assignment[20:]:
        assert item['sourceRow']%2==0
        row={'sourceRow':item['sourceRow'],'manufacturer':item['manufacturer'],'complete':False,'rightsStatus':'unconfirmed'}
        url=item.get('sourceUrl','')
        if not url:
            row['status']='official_domain_discovery_pending'
        elif any(domain in urlparse(url).netloc for domain in ['purpleo.co.kr','khidi.or.kr','health.kr','kpanet.or.kr','chemknock.co.kr']):
            row.update(status='non_manufacturer_seed_not_collected',sourceUrl=url)
        else:
            row.update(sourceUrl=url,sourceIdentity=item.get('sourceIdentity','unreviewed'))
            response=fetch(url)
            row['accessEvidence']=response
            row['status']='seed_access_unconfirmed'
            if response.get('status')==200 and response.get('file'):
                text=(ROOT/response['file']).read_text(errors='replace')
                if 'web firewall security policies' in text.lower():
                    row['status']='restriction_body_no_further_collection'
                else:
                    row['status']='seed_page_access_only_identity_sample_pending'
                    title=re.search(r'<title[^>]*>(.*?)</title>',text,re.I|re.S)
                    row['titleEvidence']=re.sub('<[^>]*>','',title.group(1)).strip() if title else ''
                    links=[urljoin(response.get('finalUrl',url),link) for link in re.findall(r'(?:href|src)=["\x27]([^"\x27]+)',text,re.I)]
                    row['productRouteCandidates']=list(dict.fromkeys(x for x in links if any(k in x.lower() for k in ['product','goods','medicine','sitemap'])))[:30]
            print(item['sourceRow'],item['manufacturer'],row['status'],flush=True)
        rows.append(row)
        (ROOT/'remaining_preflight.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2))
    print('remaining rows recorded',len(rows),'no completeness inferred',flush=True)


if __name__=='__main__':run()
