"""Local end-to-end transfer. Only the private test torrent below is ever submitted."""
import hashlib, http.server, os, pathlib, socket, socketserver, struct, subprocess, tempfile, threading, time
import sys, contextlib
native = len(sys.argv)==3 and sys.argv[1]=="--native"
if not native:
    from playwright.sync_api import sync_playwright

PAYLOAD = hashlib.shake_256(b"VI Studio / private local transfer").digest(512*1024+313)
PIECE = 16384
hashes = [hashlib.sha1(PAYLOAD[i:i+PIECE]).digest() for i in range(0,len(PAYLOAD),PIECE)]
def bstr(raw):
    return str(len(raw)).encode() + b':' + raw
info = (b'd6:lengthi'+str(len(PAYLOAD)).encode()+b'e4:name10:sample.txt12:piece lengthi16384e6:pieces'
        + bstr(b''.join(hashes)) + b'7:privatei1ee')
infohash = hashlib.sha1(info).digest()
served = set()
class Seed(socketserver.StreamRequestHandler):
    def handle(self):
        self.request.settimeout(12)
        handshake = self.rfile.read(68)
        if handshake[28:48]!=infohash:
            return
        self.wfile.write(b'\x13BitTorrent protocol'+bytes(8)+infohash+os.urandom(20))
        def send(body):
            self.wfile.write(struct.pack('!I',len(body))+body)
        bits=(len(hashes)+7)//8
        send(b'\x05'+(((1<<len(hashes))-1)<<(bits*8-len(hashes))).to_bytes(bits,'big'))
        send(b'\x01')
        while True:
            size=self.rfile.read(4)
            if not size: return
            n=struct.unpack('!I',size)[0]
            assert n<100000
            packet=self.rfile.read(n)
            if packet[:1]==b'\x06':
                i,offset,length=struct.unpack('!III',packet[1:])
                assert i<len(hashes) and offset+length<=PIECE
                start=i*PIECE+offset
                send(b'\x07'+packet[1:9]+PAYLOAD[start:start+length])
                served.add(i)

class Tracker(http.server.BaseHTTPRequestHandler):
    calls=0
    def log_message(self,*a): pass
    def do_GET(self):
        Tracker.calls+=1
        data=b'd8:intervali60e5:peers6:'+socket.inet_aton('127.0.0.1')+struct.pack('!H',seed.server_address[1])+b'e'
        self.send_response(200)
        self.send_header('Content-Length',str(len(data)))
        self.end_headers()
        self.wfile.write(data)

with tempfile.TemporaryDirectory() as home, socketserver.ThreadingTCPServer(('127.0.0.1',0),Seed) as seed, http.server.ThreadingHTTPServer(('127.0.0.1',0),Tracker) as tracker, (contextlib.nullcontext() if native else sync_playwright()) as pw:
    seed.daemon_threads=True
    for srv in [seed,tracker]:
        threading.Thread(target=srv.serve_forever,daemon=True).start()
    url = f'http://127.0.0.1:{tracker.server_address[1]}/announce'.encode()
    torrent=b'd8:announce'+bstr(url)+b'4:info'+info+b'e'
    if native:
        td=pathlib.Path(home)
        (td/'sample.torrent').write_bytes(torrent)
        (td/'payload').write_bytes(PAYLOAD)
        try:
            subprocess.run([sys.argv[2],'--ignored','local_transfer','--nocapture'],env={**os.environ,'VI_TEST_ROOT':home},check=True,timeout=125)
            assert (td/'Réception test'/'sample.txt').read_bytes()==PAYLOAD
            assert len(served)==len(hashes) and Tracker.calls>0
            print('Local transfer SHA-256',hashlib.sha256(PAYLOAD).hexdigest())
        finally:
            print('Tracker calls',Tracker.calls,'private pieces served',len(served))
            tracker.shutdown();seed.shutdown()
        sys.exit(0)
    out=pathlib.Path(home)/'Réception test'
    out.mkdir()
    proc=subprocess.Popen(['target/debug/VIStudio'],env={**os.environ,'LOCALAPPDATA':home},stdout=subprocess.PIPE,text=True)
    browser=pw.chromium.launch(executable_path=os.environ.get('CHROMIUM','/usr/bin/chromium'),args=['--no-sandbox'])
    page=browser.new_page(viewport={'width':1360,'height':865})
    page.on('pageerror',lambda e:print('ERROR',e))
    page.on('dialog',lambda dialog:dialog.accept())
    try:
        page.goto(proc.stdout.readline().strip())
        page.wait_for_function("!!S.version")
        if page.locator('#introName').is_visible():
            page.fill('#introName','Test');page.click('#introNext');page.click('#hasGame')
        page.locator('nav [data-tab=transfer]').click()
        page.evaluate("""arr=>{const dt=new DataTransfer();dt.items.add(new File([new Uint8Array(arr)],'sample.torrent'));document.querySelector('#tdrop').dispatchEvent(new DragEvent('drop',{dataTransfer:dt,bubbles:true,cancelable:true}))}""",list(torrent))
        page.fill('#qdest',str(out))
        page.evaluate("window.confirm = () => false")
        page.click('#addTorrent')
        assert not list(pathlib.Path(home).rglob("qbit-531"))
        page.evaluate("window.confirm = () => true")
        page.click('#addTorrent')
        page.locator('#queue').get_by_text('sample.txt').wait_for(timeout=35000)
        assert page.evaluate("onlineQ && usingPortable")
        for _ in range(50):
            q=page.evaluate("api('qb-info')")['torrents'][0]
            if q['progress']==1: break
            page.wait_for_timeout(450)
        print('tracker calls',Tracker.calls,'served',len(served),'queue',q)
        assert q['progress']==1 and q['hash']==infohash.hex()
        assert len(served)==len(hashes)
        got=(out/'sample.txt').read_bytes()
        assert got==PAYLOAD
        print('Verified',len(got),'bytes, SHA-256',hashlib.sha256(got).hexdigest())
        page.evaluate("refreshQ()")
        page.wait_for_timeout(400)
        page.screenshot(path='/tmp/DownloadOK.png',full_page=True)
        folder=page.evaluate("api('portable-folder')")['folder']
        assert pathlib.Path(folder).is_dir()
        page.click("#stopPortable")
        page.locator('#portable').wait_for(state="visible",timeout=12000)
        for _ in range(40):
            page.wait_for_timeout(200)
            if not page.evaluate("api('portable-check')")["ok"]: break
        else: raise AssertionError('client did not stop')
        proc.terminate();proc.wait()
        proc=subprocess.Popen(['target/debug/VIStudio'],env={**os.environ,'LOCALAPPDATA':home},stdout=subprocess.PIPE,text=True)
        page.goto(proc.stdout.readline().strip())
        page.wait_for_function("!!S.version")
        if page.locator('#introName').is_visible():
            page.fill('#introName','Test');page.click('#introNext');page.click('#hasGame')
        page.locator('nav [data-tab=transfer]').click()
        page.click('#portable')
        page.locator('#queue').get_by_text('sample.txt').wait_for(timeout=35000)
        resumed=page.evaluate("api('qb-info')")['torrents']
        assert len(resumed)==1 and resumed[0]['hash']==infohash.hex()
        assert (out/'sample.txt').read_bytes()==PAYLOAD
        print("Cold restart, queue and completed file retained")
    finally:
        try: page.evaluate("api('qb-shutdown')");page.wait_for_timeout(1200)
        finally:
            proc.terminate();proc.wait()
            browser.close()
            tracker.shutdown();seed.shutdown()
