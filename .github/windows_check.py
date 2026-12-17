"""Verify the shipped portable release and exercise its own PowerShell updater.
Use a fresh, isolated directory on a disposable Windows runner. No game required.
"""
import ctypes
from ctypes import wintypes as w
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess as sp
import sys
import tempfile
import time
from zipfile import ZipFile

assert os.name == 'nt' and os.environ.get('GITHUB_ACTIONS') == 'true'
archive, tag = sys.argv[1:]
work = Path(tempfile.mkdtemp(prefix="VI Studio épreuve "))
app = work / "VIStudio"
stage = work / "stage"
profile = work / "profile"
data = profile / 'VIStudioNext'
data.mkdir(parents=True)
with ZipFile(archive) as z:
    z.extractall(work)
def sha(f):
    return hashlib.sha256(f.read_bytes()).hexdigest()
for line in (app / 'SHA256.txt').read_text().splitlines():
    digest, filename = line.split('  ',1)
    assert sha(app/filename) == digest
print(tag, 'verified all files')
runtime=Path('target/debug/deps/Runtime')
runtime.mkdir(exist_ok=True,parents=True)
shutil.copyfile(app/'Runtime/qbittorrent.exe',runtime/'qbittorrent.exe')
shutil.copyfile(app/'WebView2Loader.dll',runtime.parent/'WebView2Loader.dll')
env = dict(os.environ,LOCALAPPDATA=str(profile),
           WEBVIEW2_USER_DATA_FOLDER=str(work/'webview'))
u=ctypes.windll.user32
u.FindWindowW.restype=w.HWND
u.FindWindowW.argtypes=(w.LPCWSTR,w.LPCWSTR)
u.GetWindowThreadProcessId.argtypes=(w.HWND,ctypes.POINTER(w.DWORD))
u.PostMessageW.argtypes=(w.HWND,w.UINT,w.WPARAM,w.LPARAM)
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
    value=w.DWORD()
    u.GetWindowThreadProcessId(handle,ctypes.byref(value))
    return value.value
def close(handle):
    assert u.PostMessageW(handle,0x10,0,0)
def run():
    config=data/'profile.json'
    config.write_text(json.dumps(dict(nick='QA',welcome=True,theme='dark',metrics=False)))
    before=sha(config)
    proc=sp.Popen([str(app/'VIStudio.exe')],cwd=app,env=env)
    first=until(window,'No VI Studio window')
    assert pid(first)==proc.pid
    key=data/'community.key'
    started=time.monotonic()
    def initialized():
        if proc.poll() is not None:
            raise RuntimeError(f'Native application terminated at startup: {proc.returncode}')
        return key.is_file() and key.stat().st_size==32
    until(initialized,'WebView2 profile initialization failed',90)
    print('Profile created after',round(time.monotonic()-started,2),'seconds')
    print('Windows release boot and WebView2 JS -> Rust identity OK')
    identity=sha(key)
    hashes={}
    for f in ('VIStudio.exe','WebView2Loader.dll','Runtime/qbittorrent.exe','DEMARRER.txt','SHA256.txt'):
        target=stage/f
        target.parent.mkdir(exist_ok=True,parents=True)
        shutil.copyfile(app/f,target)
        hashes[f]=sha(target)
    (app/'DEMARRER.txt').write_text('before')
    script=Path('src/maintain.ps1').read_text()
    print('Testing repository updater against shipped binaries')
    update=sp.Popen(['powershell.exe','-NoProfile','-NonInteractive','-Command',script],
        cwd=profile,env=dict(env,VI_HOME=str(app),VI_OWNER=str(proc.pid),VI_STAGE=str(stage),
                            VI_DIGESTS=json.dumps(hashes),VI_METRIC=''))
    time.sleep(2)
    assert stage.is_dir() and not list(app.glob('.previous-*'))
    close(first)
    proc.wait(timeout=35)
    print("The initial process exited")
    def finished():
        dialog=u.FindWindowW('#32770','VI Studio')
        if dialog and pid(dialog)==update.pid:
            texts=[]
            @ctypes.WINFUNCTYPE(w.BOOL,w.HWND,w.LPARAM)
            def capture(h, unused):
                msg=ctypes.create_unicode_buffer(1024)
                u.GetWindowTextW(ctypes.c_void_p(h),msg,1024)
                if msg.value:texts.append(msg.value)
                return True
            u.EnumChildWindows(ctypes.c_void_p(dialog),capture,0)
            close(dialog)
            raise AssertionError('Maintenance dialog: '+str(texts))
        return update.poll() is not None
    until(finished,'PowerShell did not exit',35)
    assert update.returncode==0
    assert not stage.exists()
    assert next(app.glob('.previous-*/DEMARRER.txt')).read_text()=='before'
    for f,h in hashes.items():assert sha(app/f)==h
    new=until(window,'No window after upgrade')
    assert pid(new)!=proc.pid
    time.sleep(3)
    assert window()==new and sha(config)==before and sha(key)==identity
    print('PowerShell update, backup, relaunch and profile preservation OK')
    close(new)
    until(lambda:not window(),'App did not close')
run()
