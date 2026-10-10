from pathlib import Path
from html.parser import HTMLParser
import re,json,hashlib
class Plain(HTMLParser):
 def __init__(self):super().__init__();self.out=[];self.skip=0
 def handle_starttag(self,t,a):
  if t in ('script','style'):self.skip+=1
  if t in ('p','div','label','h2','h3','li','br'):self.out.append('\n')
 def handle_endtag(self,t):
  if t in ('script','style'):self.skip-=1
  if t in ('p','div','label','h2','h3','li'):self.out.append('\n')
 def handle_data(self,d):
  if not self.skip:self.out.append(d)
for name in ['law','decree','safety','rules','medical','medical-decree','medical-rules']:
 path=Path('/private/tmp/yakri-'+name+'-body.html');html=path.read_text();p=Plain();p.feed(html)
 txt=re.sub(r'\n\s*\n','\n',''.join(p.out));Path('/private/tmp/yakri-'+name+'-body.txt').write_text(txt)
 labels=re.findall(r'<label for="Y\d+">\s*(.*?)\s*</label>',html)
 labels=[re.sub(r'<[^>]+>', '', label) for label in labels]
 cursor=0;positions=[]
 for label in labels:
  match=re.search(r'(?m)^ *'+re.escape(label)+r'(?=\s|$)',txt[cursor:])
  if not match:raise ValueError(label)
  pos=cursor+match.start();positions.append(pos);cursor=pos+len(label)
 articles=[]
 for i,label in enumerate(labels):
  end=positions[i+1] if i+1<len(labels) else positions[i]+re.search(r'부\s*칙',txt[positions[i]:]).start()
  articles.append({'article':re.match(r'제\d+조(?:의\d+)?',label)[0], 'title':label,'text':txt[positions[i]:end].strip()})
 Path('/private/tmp/yakri-'+name+'-articles.json').write_text(json.dumps(articles,ensure_ascii=False,indent=2))
 print(name,len(articles),hashlib.sha256(html.encode()).hexdigest())
 if name=='law':
  for a in articles:print(a['title']+' | '+re.sub(r'\s+',' ',a['text'][len(a['title']):])[:100])
