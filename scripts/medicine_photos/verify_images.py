"""Verify public image URLs; preserve results for resuming a large audit."""
import argparse,concurrent.futures,json,urllib.request,urllib.error
from pathlib import Path
from build_index import official_url

def check(url):
 for attempt in range(2):
  try:
   with urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'YakRi/1.0'}),timeout=20) as response:
    data=response.read(32);kind=response.headers.get('Content-Type','');status=response.status
   valid=data.startswith((b'\xff\xd8\xff',b'\x89PNG\r\n\x1a\n',b'GIF87a',b'GIF89a')) or (data[:4]==b'RIFF' and data[8:12]==b'WEBP')
   return dict(url=url,status=status,contentType=kind,validImage=valid)
  except Exception as error:
   if attempt or isinstance(error,urllib.error.HTTPError) and error.code==429:return dict(url=url,validImage=False,error=type(error).__name__,status=error.code if isinstance(error,urllib.error.HTTPError) else None)

if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--input',action='append',required=True);p.add_argument('--output',required=True);p.add_argument('--workers',type=int,default=6);p.add_argument('--resume',action='store_true');p.add_argument('--retry-failed',action='store_true');args=p.parse_args()
 urls=set()
 for file in args.input:
  for row in json.loads(Path(file).read_text()):
   url=official_url(row.get('itemImage') or row.get('ITEM_IMAGE'))
   if url:urls.add(url)
 output=Path(args.output)
 results={r['url']:r for r in json.loads(output.read_text())} if args.resume and output.exists() else {}
 if args.retry_failed:results={url:r for url,r in results.items() if r['validImage']}
 pending=sorted(urls-set(results))
 workers=max(1,min(args.workers,6))
 for start in range(0,len(pending),workers):
  with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as pool:
   batch=list(pool.map(check,pending[start:start+workers]))
  for row in batch:results[row['url']]=row
  if any(row.get('status')==429 for row in batch):
   output.write_text(json.dumps(list(results.values()),ensure_ascii=False))
   print('Paused: source rate limit; untested URLs remain pending. Resume after the limit clears.')
   raise SystemExit(2)
  if start%1000<workers:
   output.write_text(json.dumps(list(results.values()),ensure_ascii=False));print('Verified',len(results),'/',len(urls),flush=True)
 output.write_text(json.dumps([results[u] for u in sorted(urls)],ensure_ascii=False))
 print('Complete',len(urls),'valid',sum(results[u]['validImage'] for u in urls))
