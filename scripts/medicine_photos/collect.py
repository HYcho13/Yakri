"""Collect a complete MFDS snapshot without printing credentials or request URLs."""
import argparse,json,re,subprocess,urllib.request,urllib.parse
from pathlib import Path

ENDPOINTS={
 'easy':'https://apis.data.go.kr/1471000/DrbEasyDrugInfoService/getDrbEasyDrugList',
 'identification':'https://apis.data.go.kr/1471000/MdcinGrnIdntfcInfoService03/getMdcinGrnIdntfcInfoList03',
}
def collect(service,key):
 rows=[];expected=None
 for page in range(1,1001):
  url=ENDPOINTS[service]+'?'+urllib.parse.urlencode(dict(serviceKey=urllib.parse.unquote(key),type='json',numOfRows=100,pageNo=page))
  try:
   with urllib.request.urlopen(url,timeout=45) as response:data=json.load(response)
  except Exception as error:raise RuntimeError(type(error).__name__) from None
  if data.get('header',{}).get('resultCode')!='00':raise RuntimeError('upstream rejected request')
  total=int(data['body']['totalCount'])
  if expected is None:expected=total
  if total!=expected:raise RuntimeError('source total changed')
  batch=data['body'].get('items') or []
  if not isinstance(batch,list):raise RuntimeError('invalid rows')
  rows.extend(batch)
  if len(rows)==total:return rows
  if not batch or len(rows)>total:raise RuntimeError('incomplete result')
  if page%10==0:print('Collected',len(rows),'/',total,flush=True)
 raise RuntimeError('page limit exceeded')

if __name__=='__main__':
 parser=argparse.ArgumentParser();parser.add_argument('--service',choices=ENDPOINTS,required=True);parser.add_argument('--key-file',required=True);parser.add_argument('--output',required=True);args=parser.parse_args()
 try:
  path=Path(args.key_file)
  text=subprocess.run(['textutil','-convert','txt','-stdout',str(path)],capture_output=True,check=True).stdout.decode() if path.suffix=='.rtf' else path.read_text()
  keys=set(re.findall(r'[A-Za-z0-9+/%=]{40,}',text))
  if len(keys)!=1:raise RuntimeError('key file must contain one key')
  rows=collect(args.service,keys.pop())
  Path(args.output).write_text(json.dumps(rows,ensure_ascii=False))
  print('Complete',len(rows))
 except Exception as error:
  print('Collection failed:',type(error).__name__)
  raise SystemExit(1) from None
