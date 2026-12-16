"""Run only on a fresh Windows CI runner. Exercises the shipped Windows binaries.
The launcher fixture creates a normal WinForms window. No game files are used.
"""
import ctypes
import hashlib
import json
import os
from pathlib import Path
import shutil
import socket
import subprocess as sp
import sys
import tempfile
import time
import urllib.request
from zipfile import ZipFile
from playwright.sync_api import sync_playwright

assert os.name == 'nt' and os.environ.get('GITHUB_ACTIONS') == 'true'
archive, tag = sys.argv[1:]
work = Path(tempfile.mkdtemp(prefix="VI Studio épreuve "))
app = work / "VIStudio"
stage = work / "stage"
profile = work / "profile"
engine = work / "Moteur test"
profile.mkdir()
engine.mkdir()
with ZipFile(archive) as z:
    z.extractall(work)
for line in (app / 'SHA256.txt').read_text().splitlines():
    digest, filename = line.split('  ',1)
    assert hashlib.sha256((app/filename).read_bytes()).hexdigest() == digest
print(tag, 'verified all files')
with socket.socket() as sock:
    sock.bind(('127.0.0.1',0))
    endpoint = 'http://127.0.0.1:' + str(sock.getsockname()[1])
env = dict(os.environ,LOCALAPPDATA=str(profile),
           WEBVIEW2_USER_DATA_FOLDER=str(work/'webview'),
           WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS='--remote-debugging-port='+endpoint.split(':')[-1])
cs = engine/'Fixture.cs'
cs.write_text('''
using System;
using System.IO;
using System.Windows.Forms;
class Fixture {
 [STAThread] static void Main(string[] args) {
    if(args.Length>0){File.WriteAllText("args.txt",String.Join(" ",args));return;}
    Application.Run(new Form(){Text="VI Test Fixture",Width=720,Height=480});
 }
}
''')
sp.run([str(Path(os.environ["SystemRoot"])/"Microsoft.NET/Framework64/v4.0.30319/csc.exe"),
        '/nologo','/target:winexe','/reference:System.Windows.Forms.dll',
        '/out:vodka-launcher.exe',str(cs)],cwd=engine,check=True)
(engine/'vodka.exe').touch()
(engine/'vodka-portable.txt').touch()
(engine/'launcher-config.json').write_text(json.dumps({'paths':{'gameDir':str(engine)},'launch':{'vsync':True}}))
u=ctypes.windll.user32
u.FindWindowW.restype=ctypes.c_void_p
u.FindWindowExW.restype=ctypes.c_void_p
u.GetWindowThreadProcessId.argtypes=(ctypes.c_void_p,ctypes.POINTER(ctypes.c_ulong))
def until(check, label, timeout=30):
    end=time.monotonic()+timeout
    while time.monotonic()<end:
        result=check()
        if result:return result
        time.sleep(.25)
    raise RuntimeError(label)
def window():
    return u.FindWindowW(None,'VI Studio   /   Windows')
def pid(handle):
    value=ctypes.c_ulong()
    u.GetWindowThreadProcessId(handle,ctypes.byref(value))
    return value.value
def child():
    return u.FindWindowExW(ctypes.c_void_p(window()),None,None,'VI Test Fixture')
def webview(pw):
    def ready():
        if not window():raise RuntimeError('VI Studio exited before WebView2 could start')
        try:
            with socket.create_connection(('127.0.0.1',int(endpoint.split(':')[-1])),timeout=1):
                return True
        except OSError:return False
    until(ready,'WebView2 test transport unavailable',15)
    print("WebView2 test transport ready")
    browser=pw.chromium.connect_over_cdp(endpoint,timeout=14000)
    print("WebView2 pages",[(p.title()[:40],p.url.split('#')[0][:75]) for c in browser.contexts for p in c.pages])
    p=browser.contexts[0].pages[0]
    p.set_default_timeout(16000)
    p.on('dialog',lambda msg:msg.accept())
    p.on('pageerror',lambda e: print("Page error", str(e)[:140]))
    p.locator('#releaseLink').filter(has_text=tag[6:]).wait_for(state="attached")
    return p
def run():
    proc=sp.Popen([str(app/'VIStudio.exe')],cwd=app,env=env)
    until(window,'No VI Studio window')
    assert pid(window())==proc.pid
    try:
        exercise(proc)
    finally:
        if window() and proc.poll() is None:
            u.PostMessageW(window(),0x10,0,0)
            proc.wait(timeout=30)
def exercise(proc):
    with sync_playwright() as pw:
        try: page=webview(pw)
        except Exception:
            print("Startup status",proc.poll())
            raise
        page.fill('#introName','Windows QA')
        page.click('#introNext')
        page.click('#needGuide')
        page.click('#forward')
        page.wait_for_timeout(1750)
        assert page.evaluate("document.querySelector('#checkVideo').currentTime > 0.1")
        page.click('#close')
        print('WebView2, profile and video OK')
        page.click('#engines [data-pane=vodka]')
        page.click('#reuse')
        page.fill('#localPath',str(engine))
        page.click('#use')
        page.click('#openEngine')
        page.wait_for_selector('#dockSettings')
        first=pid(until(child,'No docked launcher'))
        page.click('#dockSettings')
        page.wait_for_selector('#presetCards button')
        until(lambda: child() and not u.IsWindowVisible(child()),'Launcher not hidden')
        page.click('#reopen')
        until(lambda: child() and u.IsWindowVisible(child()),'Launcher not restored')
        assert pid(child())==first
        print('Windows child window attached, hidden and restored with same PID')
        page.click('#dockSettings')
        page.click('[data-apply="0"]')
        page.wait_for_selector('#drawer',state='hidden')
        until(lambda: child() and pid(child())!=first,'Launcher restart')
        assert 'frame_rate = 40' in (engine/'data/7952987A/settings.ini').read_text()
        page.click('#undock')
        page.wait_for_selector('#dock',state='hidden')
        page.click('[data-start=vodka]')
        until(lambda: (engine/'args.txt').is_file(), 'Direct play')
        assert (engine/'args.txt').read_text()=='--play'
        print('Preset, restart, direct play OK')
        page.click('nav [data-tab=transfer]')
        page.click('#portable')
        try: page.wait_for_selector('#stopPortable',timeout=41000)
        except Exception:
            print(page.inner_text('#portableState'), page.inner_text('#toast'))
            raise
        assert page.evaluate("async()=> (await api('qb-info')).torrents.length === 0")
        page.click('#stopPortable')
        page.wait_for_selector('#portable')
        print('Bundled qBittorrent, login and empty queue, clean shutdown OK')
        page.click('#releaseLink')
        page.locator('#updateStatus').filter(has_text='dernière version').wait_for(timeout=30000)
        page.click('#close')
        print('Latest release check OK')
    key=(profile/'VIStudioNext/community.key').read_bytes()
    hashes={}
    for f in ('VIStudio.exe','WebView2Loader.dll','Runtime/qbittorrent.exe','DEMARRER.txt','SHA256.txt'):
        target=stage/f
        target.parent.mkdir(exist_ok=True,parents=True)
        shutil.copyfile(app/f,target)
        hashes[f]=hashlib.sha256(target.read_bytes()).hexdigest()
    (app/'DEMARRER.txt').write_text('before')
    script=(app/'Sources/src/maintain.ps1').read_text()
    update=sp.Popen(['powershell.exe','-NoProfile','-NonInteractive','-Command',script],
        cwd=profile,env=dict(env,VI_HOME=str(app),VI_OWNER=str(proc.pid),VI_STAGE=str(stage),
                            VI_DIGESTS=json.dumps(hashes),VI_METRIC=''))
    u.PostMessageW(window(),0x10,0,0)
    proc.wait(timeout=35)
    assert update.wait(timeout=65)==0
    assert not stage.exists()
    assert next(app.glob('.previous-*/DEMARRER.txt')).read_text()=='before'
    for f,h in hashes.items():assert hashlib.sha256((app/f).read_bytes()).hexdigest()==h
    new=until(window,'No window after upgrade')
    assert pid(new)!=proc.pid
    with sync_playwright() as pw:
        page=webview(pw)
        assert page.input_value('#nick')=='Windows QA'
        assert (profile/'VIStudioNext/community.key').read_bytes()==key
        assert not page.locator('#introName').is_visible()
        page.wait_for_selector('[data-start=vodka]')
    print('PowerShell update, backup, relaunch and profile preservation OK')
    u.PostMessageW(new,0x10,0,0)
    until(lambda:not window(),'App did not close')
run()
