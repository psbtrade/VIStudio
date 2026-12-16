import os,tempfile,subprocess,json,urllib.request,base64,hashlib,time,pathlib
with tempfile.TemporaryDirectory() as home:
 proc=subprocess.Popen(['target/debug/VIStudio'],env={**os.environ,'LOCALAPPDATA':home},stdout=subprocess.PIPE,text=True)
 try:
  origin,key=proc.stdout.readline().strip().split('/#')
  c=urllib.request.build_opener(urllib.request.ProxyHandler({}))
  def api(action,**kw):
   v=json.load(c.open(urllib.request.Request(origin+"/api",data=json.dumps(dict(action=action,**kw)).encode(),headers={"Origin":origin,"X-Club":key})))
   assert not v.get('error'), v.get('error'); print(action, 'OK')
   return v
  api('qb-login',user='admin',password=os.environ['QPASS'],port=os.environ['QPORT'])
  assert not api('qb-info')['torrents']
  info=b'd6:lengthi7e4:name10:sample.txt12:piece lengthi16384e6:pieces20:'+hashlib.sha1(b'bonjour').digest()+b'7:privatei1ee'
  torrent=b'd4:info'+info+b'e'
  api('qb-add',data=base64.b64encode(torrent).decode(),dest=home)
  time.sleep(1.2)
  items=api('qb-info')['torrents']
  assert len(items)==1 and items[0]['name']=='sample.txt',items
  h=items[0]['hash']
  api('qb-stop',hash=h)
  time.sleep(2);print(api('qb-info')['torrents'][0]['state'])
  assert api('qb-info')['torrents'][0]['state'].startswith(('stopped','paused'))
  api('qb-start',hash=h);time.sleep(2);print(api('qb-info')['torrents'][0]['state'])
  assert not api('qb-info')['torrents'][0]['state'].startswith(('stopped','paused'))
  api('qb-out')
 finally:proc.terminate()
