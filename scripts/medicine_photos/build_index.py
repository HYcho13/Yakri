"""Build a public, key-free photo index from official MFDS response snapshots."""
import argparse,json,re
from pathlib import Path
from urllib.parse import urlsplit,urlunsplit

def official_url(value):
    if not isinstance(value,str): return ''
    u=urlsplit(value.strip())
    if u.scheme not in ('http','https') or u.hostname!='nedrug.mfds.go.kr' or u.username or u.password:return ''
    return urlunsplit(('https',u.netloc,u.path,u.query,''))

def build(easy,identification,verified):
    items={}
    for rows,kind in [(easy,'easy'),(identification,'identification')]:
        for row in rows:
            ident=str(row.get('itemSeq' if kind=='easy' else 'ITEM_SEQ',''))
            if not re.fullmatch(r'\d{9}',ident):raise ValueError('invalid itemSeq')
            name=row.get('itemName' if kind=='easy' else 'ITEM_NAME')
            maker=row.get('entpName' if kind=='easy' else 'ENTP_NAME') or ''
            if not name:raise ValueError('missing name')
            existing=items.get(ident)
            if existing and (re.sub(r'\s+','',existing['name'])!=re.sub(r'\s+','',name) or re.sub(r'\s+','',existing['manufacturer'])!=re.sub(r'\s+','',maker)):raise ValueError('conflicting identity')
            item=items.setdefault(ident,dict(itemSeq=ident,name=name,manufacturer=maker,insuranceCodes=[],imageUrl='',photoStatus='unavailable'))
            image=official_url(row.get('itemImage' if kind=='easy' else 'ITEM_IMAGE'))
            result=verified.get(image)
            valid=result is True or (isinstance(result,dict) and result.get('validImage'))
            transient=result is None or (isinstance(result,dict) and (result.get('status')==429 or result.get('error') in ['URLError','TimeoutError']))
            status='verified' if valid else 'pending' if transient else 'unavailable'
            ranks={'unavailable':0,'pending':1,'verified':2}
            if image and status!='unavailable' and ranks[status]>=ranks[item['photoStatus']]:
                item['imageUrl']=min(filter(None,[item['imageUrl'],image])) if status==item['photoStatus'] else image
                item['photoStatus']=status
            if kind=='identification':
                codes=re.split(r'[,;|\s]+',str(row.get('EDI_CODE') or '').strip())
                if any(code and not re.fullmatch(r'\d{9}',code) for code in codes):raise ValueError('invalid insurance code')
                item['insuranceCodes']=sorted(set(item['insuranceCodes'])|{code for code in codes if code})
    # Ambiguous insurance codes are never used for an automatic image association.
    owners={}
    for item in items.values():
        for code in item['insuranceCodes']:owners.setdefault(code,set()).add(item['itemSeq'])
    conflicts={code for code,ids in owners.items() if len(ids)>1}
    for item in items.values():item['insuranceCodes']=[code for code in item['insuranceCodes'] if code not in conflicts]
    return sorted(items.values(),key=lambda x:(x['name'],x['itemSeq'])),sorted(conflicts)

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--easy-json',required=True);p.add_argument('--identification-json');p.add_argument('--verification-json',required=True);p.add_argument('--output',required=True);p.add_argument('--verified-at',required=True)
    a=p.parse_args();read=lambda f:json.loads(Path(f).read_text())
    verified={r['url']:r for r in read(a.verification_json)}
    items,conflicts=build(read(a.easy_json),read(a.identification_json) if a.identification_json else [],verified)
    Path(a.output).write_text(json.dumps(dict(source='식품의약품안전처 공식 의약품 자료',sourceUrl='https://www.data.go.kr/data/15075057/openapi.do',verifiedAt=a.verified_at,items=items),ensure_ascii=False,separators=(',',':')))
    print('품목',len(items),'사진',sum(bool(x['imageUrl']) for x in items),'보험코드 충돌',len(conflicts))
