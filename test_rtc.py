from playwright.sync_api import sync_playwright
import tempfile,pathlib,subprocess,os,time
with tempfile.TemporaryDirectory() as td, sync_playwright() as pw:
 d=pathlib.Path(td)
 proc=subprocess.Popen(['target/debug/VIStudio'],env={**os.environ,'LOCALAPPDATA':td},stdout=subprocess.PIPE,text=True)
 try:
  url=proc.stdout.readline().strip()
  br=pw.chromium.launch(executable_path=os.environ.get('CHROMIUM','/usr/bin/chromium'),args=['--no-sandbox','--allow-loopback-in-peer-connection','--disable-features=WebRtcHideLocalIpsWithMdns','--use-fake-device-for-media-stream','--use-fake-ui-for-media-stream'])
  import json,urllib.parse
  routes={}
  def serve(ws):
   uid=urllib.parse.parse_qs(urllib.parse.urlparse(ws.url).query)['id'][0]
   print('socket',uid)
   if uid in routes:
    ws.send(json.dumps(dict(type="ID-TAKEN")));return
   routes[uid]=ws
   def msg(raw):
    obj=json.loads(raw);print('msg',obj.get('type'),obj.get('dst')); target=routes.get(obj.get('dst'))
    if target:obj['src']=uid;target.send(json.dumps(obj))
   ws.on_message(msg)
   ws.send(json.dumps(dict(type="OPEN")))
  c=br.new_context(permissions=['microphone'])
  c.route('https://0.peerjs.com/**',lambda r:r.fulfill(status=200,headers={'Access-Control-Allow-Origin':'*'},body='secondPC'+str(len(routes))))
  c.route_web_socket('wss://0.peerjs.com/**',serve)
  c.add_init_script('window.RTCPeerConnection=class extends RTCPeerConnection{constructor(){super({iceServers:[]});this.addEventListener("icecandidate",e=>console.log(JSON.stringify(e.candidate)))}}')
  a,b=c.new_page(),c.new_page()
  c.route('**/functions/v1/vi-studio',lambda route:route.fulfill(json={'rows':[],'blocked':False,'admin':False,'eligible':False}))
  for i,t in enumerate([a,b]):
   t.set_default_timeout(10000);t.on('pageerror',lambda e: print(e));t.on('console',lambda msg:print(msg.text[:110]) )
   t.goto(url,wait_until='domcontentloaded',timeout=30000);t.wait_for_function("!!S.version")
   if t.locator('#introName').is_visible():t.fill('#introName','Alpha');t.click('#introNext');t.click('#hasGame')
   if i==1:
    t.click("header [data-pane=settings]");t.fill('[data-field=nick]','Beta');t.click("#commit")
   t.click('nav [data-tab=community]');t.click('#voiceTab');t.select_option('#room','custom');t.fill('#roomKey','rtc-local-test-abcdefg');t.click('#connect');t.wait_for_timeout(1200);print(t.inner_text('#feed'));t.wait_for_selector('#message:enabled')
   print('Connected',i)
  b.fill('#message','Test WebRTC');b.click('#send');a.get_by_text('Test WebRTC').wait_for()
  a.fill('#message','Retour');a.click('#send');b.get_by_text('Retour').wait_for()
  a.evaluate("distribute({type:'preset',item:{engine:'larp',title:'Profile-RTC',author:'Alpha',settings:{frame_rate:'40'}}})")
  b.get_by_text("Profil LarpCity reçu",exact=False).wait_for()
  assert b.evaluate("async ()=> (await api('storage-load',{key:'preset-larp'})).items[0].title")== "Profile-RTC"
  b.locator('#members').get_by_text('Alpha').first.wait_for()
  a.locator('#members').get_by_text('Beta').first.wait_for()
  print('Community profiles + roster OK')
  a.click('#mic');b.click('#mic')
  for t in (a,b):
   for j in range(90):
    if t.evaluate('!!document.querySelector("audio")?.srcObject?.getAudioTracks()?.length'):break
    t.wait_for_timeout(100)
   assert t.evaluate('!!document.querySelector("audio")?.srcObject?.getAudioTracks()?.length')
  a.click('#deafen');assert a.evaluate("document.querySelector('audio').muted");a.click('#deafen')
  a.wait_for_selector("#mix input")
  a.locator("#mix input").first.fill("50")
  assert a.evaluate("document.querySelector('audio').volume<0.51")
  print("Voice tracks and bidirectional text OK")
  a.click('#mute');assert not a.evaluate('mic.getAudioTracks()[0].enabled');a.click('#mute');assert a.evaluate('mic.getAudioTracks()[0].enabled')
  a.click('#mic');a.wait_for_timeout(400);assert not a.evaluate("!!document.querySelector('audio')")
  print('Mic stop OK')
  b.check('#ptt');assert not b.evaluate('mic.getAudioTracks()[0].enabled')
  b.keyboard.down('v');assert b.evaluate('mic.getAudioTracks()[0].enabled')
  b.keyboard.up('v');assert not b.evaluate('mic.getAudioTracks()[0].enabled');b.uncheck('#ptt')
  print("PTT OK")
  for t in (a,b):
   t.click('nav [data-tab=transfer]');t.click('#dTab')
  x=os.urandom(258123)
  a.set_input_files('#sfile',dict(name='test.bin',mimeType='application/octet-stream',buffer=x));a.click('#offer')
  a.wait_for_selector('#outCode:visible');code=a.input_value('#outCode')
  b.evaluate("window.showSaveFilePicker=undefined")
  b.fill('#inCode',code);b.click('#receive')
  a.click('#agree')
  with b.expect_download(timeout=16000) as dl:b.click('#agree')
  assert dl.value.path().read_bytes()==x
  print("Binary transfer verified")
  a.wait_for_timeout(900)
  a.on("dialog",lambda d:d.accept())
  a.click("#persist");a.wait_for_selector("#copies .code")
  a.locator('#copies').get_by_text('Disponible').wait_for()
  code=a.evaluate("async ()=>{const x=(await api('storage-index')).files[0];return 'VI4-'+x.key+'-'+x.token}")
  b.fill('#inCode',code);b.click('#receive')
  with b.expect_download(timeout=16000) as dl:b.click('#agree')
  assert dl.value.path().read_bytes()==x
  a.click("#copies .revoke");a.wait_for_timeout(650)
  assert not a.evaluate("async ()=> (await api('storage-index')).files.length")
  print("Durable transfer and revocation OK")
  for t in (a,b):
   t.evaluate('leave()')
   t.select_option('#network','lan')
  a.click('#offer');a.wait_for_selector('#outCode:visible')
  b.fill('#inCode',a.input_value('#outCode'));b.click('#receive')
  b.wait_for_selector('#outCode:visible');a.fill('#reply',b.input_value('#outCode'));a.click('#replyBtn')
  a.click('#agree')
  with b.expect_download(timeout=16000) as dl:b.click('#agree')
  assert dl.value.path().read_bytes()==x
  print("Offline LAN binary transfer verified")
  old=proc;old.terminate();old.wait();proc=subprocess.Popen(['target/debug/VIStudio'],env={**os.environ,'LOCALAPPDATA':td},stdout=subprocess.PIPE,text=True);url=proc.stdout.readline().strip();a.goto(url,wait_until='domcontentloaded',timeout=30000);a.click('nav [data-tab=community]');a.click('#voiceTab');a.select_option('#room','custom');a.fill('#roomKey','rtc-local-test-abcdefg');a.click('#connect');a.locator('#feed').get_by_text('Retour').first.wait_for()
  print("History reload OK")
 finally:proc.terminate()
