"""Two distinct processes, one user profile. Synthetic metadata goes to a local capture server only."""
import os,tempfile,subprocess,json,urllib.request,base64,hashlib,time,pathlib,threading,http.server
FIXTURE=b'd4:infod4:name11:example.txtee'
class Capture(http.server.BaseHTTPRequestHandler):
 def do_POST(self):
  data=self.rfile.read(int(self.headers['content-length']))
  if self.path=='/api/v2/auth/login':
   self.send_response(204)
   self.send_header('Set-Cookie','QBT_SID_'+str(port)+'=test; HttpOnly')
   self.end_headers()
  else:
   assert self.path=='/api/v2/torrents/add'
   assert self.headers['Cookie']=='QBT_SID_'+str(port)+'=test'
   assert FIXTURE in data
   self.send_response(200)
   self.end_headers()
   self.wfile.write(b'{"success_count":1}')
with tempfile.TemporaryDirectory() as home:
 def start():
  global proc,key,origin
  proc=subprocess.Popen(['target/debug/VIStudio'],env={**os.environ,'LOCALAPPDATA':home},stdout=subprocess.PIPE,text=True)
  origin,key=proc.stdout.readline().strip().split('/#')
 c=urllib.request.build_opener(urllib.request.ProxyHandler({}))
 def api(action,**kw):
  v=json.load(c.open(urllib.request.Request(origin+"/api",data=json.dumps(dict(action=action,**kw)).encode(),headers={"Origin":origin,"X-Club":key})))
  assert not v.get('error'), v.get('error')
  return v
 start()
 try:
  buf=os.urandom(786551)
  i=api('storage-new')['key']
  api('storage-write',key=i,data=base64.b64encode(buf).decode(),offset=0)
  meta=api('storage-finish',key=i,name='test.bin',size=len(buf))
  api('storage-log',key='chat-general',item={'name':'Test','body':'Hello'})
  proc.terminate();proc.wait()
  start()
  assert api('storage-index')['files']==[meta]
  assert api('storage-load',key='chat-general')['items'][0]['body']=='Hello'
  assert not api('storage-load',key='chat-racing')['items']
  assert b''.join(base64.b64decode(api('storage-part',key=i,offset=offset)['data'])for offset in (0,524288))==buf
  api('storage-revoke',key=i)
  assert api('storage-index')['files']==[]
  print("Stable share token, binary, local history, room isolation after process restart OK")
  with http.server.HTTPServer(('127.0.0.1',0),Capture) as cap:
   port=cap.server_address[1]
   threading.Thread(target=cap.serve_forever,daemon=True).start()
   api('qb-login',port=str(port),user='test',password='test')
   api('qb-add',data=base64.b64encode(FIXTURE).decode())
   cap.shutdown()
   print("Local capture of synthetic metadata OK. No BitTorrent client involved.")
 finally:proc.terminate()
