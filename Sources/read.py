import subprocess,json,re,os,datetime,sys
cli='/Applications/CodexBar.app/Contents/Helpers/CodexBarCLI'
os.environ['PATH']='/Applications/ChatGPT.app/Contents/Resources/codex-cli/CodexCLI.app/Contents/MacOS:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin'
def run(*args):
 return subprocess.check_output([cli,*args,'--provider','codex'],timeout=24,text=True)
def quota():
 u=json.loads(run('usage','--source','cli','--format','json'))[0]['usage']
 def bar(k):
  x=u[k]
  t=datetime.datetime.fromisoformat(x['resetsAt'].replace('Z','+00:00')).astimezone()
  return dict(used=x['usedPercent'],reset=t.strftime('%m/%d %H:%M'),end=t.timestamp())
 return [bar('primary'),bar('secondary')]
def costs(d):
 names={}
 try:
  for l in open(os.path.expanduser('~/.codex/session_index.jsonl')):
   try:
    j=json.loads(l);names[j['id'][-8:]]=j['thread_name']
   except Exception:pass
 except OSError:pass
 text=run('cost','--days',d,'--group-by','session','--no-color')
 rows=[]
 for line in text.splitlines():
  if line.startswith('Session '):
   key,val=line[8:].split(': ',1)
   a,b=val.split(' · ',1)
   rows.append(dict(name=names.get(key[-8:],key),cost=a,tokens=b.split(' tokens')[0]))
 j=json.loads(run('cost','--days',d,'--format','json','--provider-native-only'))[0]
 t=j.get('totals') or {}
 def price(r):
  try:return float(r['cost'].strip('~$<> ,').replace(',',''))
  except:return -1
 total=t.get('totalCost')
 return dict(rows=sorted(rows,key=price,reverse=True),total='—' if total is None else '${:,.2f}'.format(total),tokens='{:,}'.format(t.get('totalTokens',0)),partial=bool(t.get('coverage',{}).get('unpriced')) or (sum(max(0,price(r)) for r in rows)+.01*len(rows)+.01 < (total or 0)))
print(json.dumps(quota() if sys.argv[1]=='quota' else costs(sys.argv[1])))
