from playwright.sync_api import sync_playwright
import tempfile,pathlib,subprocess,os,time
with tempfile.TemporaryDirectory() as td, sync_playwright() as pw:
 d=pathlib.Path(td)
 proc=subprocess.Popen(['target/debug/VIStudio'],env={**os.environ,'LOCALAPPDATA':td},stdout=subprocess.PIPE,text=True)
 try:
  url=proc.stdout.readline().strip()
  br=pw.chromium.launch(executable_path=os.environ.get('CHROMIUM','/usr/bin/chromium'),args=['--no-sandbox','--use-fake-device-for-media-stream','--use-fake-ui-for-media-stream'])
  page=br.new_page(viewport={'width':1360,'height':865})
  page.set_default_timeout(6000)
  page.on('pageerror',lambda e:print('ERROR',e))
  page.on('console',lambda m:print('console',m.text[:140]) if m.type=='error' else None)
  page.goto(url);page.wait_for_timeout(600)
  def shot(name):
   page.wait_for_timeout(320);page.screenshot(path='/tmp/'+name+'.png',full_page=True)
  def click(x):page.locator(x).first.click();page.wait_for_timeout(180)
  import hashlib
  page.fill('#introName','Test');click('#introNext');click('#hasGame');click('nav [data-tab=transfer]')
  if os.environ.get('QPASS'):
   click('#externalClient summary');page.fill('#port',os.environ['QPORT']);page.fill('#qpass',os.environ['QPASS']);click('#qconnect')
  else:
   page.on('dialog',lambda dialog:dialog.accept());click('#portable')
   page.locator('#qState').get_by_text('qBittorrent connecté').wait_for(timeout=25000)
  page.wait_for_selector('#addTorrent:enabled')
  info=b'd6:lengthi7e4:name10:sample.txt12:piece lengthi16384e6:pieces20:'+hashlib.sha1(b'bonjour').digest()+b'7:privatei1ee'
  torrent=b'd4:info'+info+b'e'
  page.evaluate("""arr=>{const dt=new DataTransfer();dt.items.add(new File([new Uint8Array(arr)],'sample.torrent'));document.querySelector('#tdrop').dispatchEvent(new DragEvent('drop',{dataTransfer:dt,bubbles:true,cancelable:true}))}""",list(torrent))
  assert 'sample.torrent' in page.inner_text('#chosenFiles')
  page.fill('#qdest',td);click('#addTorrent')
  page.locator('#queue').get_by_text('sample.txt').wait_for()
  click('#queue button');page.get_by_role('button',name='Reprendre').wait_for(timeout=9500)
  click('#queue button');page.get_by_role('button',name='Pause',exact=True).wait_for(timeout=9500)
  print("Real WebUI drag-and-drop, stop and start OK")
 finally:
  if not os.environ.get('QPASS'):page.evaluate("api('qb-shutdown')")
  proc.terminate()
