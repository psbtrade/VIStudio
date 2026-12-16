"""Exercise the new pages with inert fixtures, not a game or external service."""
import hashlib, json, os, pathlib, subprocess, tempfile, zipfile
from playwright.sync_api import sync_playwright
with tempfile.TemporaryDirectory() as td, sync_playwright() as pw:
    d=pathlib.Path(td)
    profile=d/'VIStudioNext';profile.mkdir()
    (d/'vodka.exe').touch();(d/'scripts/.data').mkdir(parents=True);(d/'plugins').mkdir()
    (d/'scripts/vi_emotes.luau').touch();(d/'plugins/vi-emotes-pose.asi').touch()
    (d/'scripts/.data/vi_emotes.json').write_text('{"settings":{"version":8,"music":false}}')
    (profile/'profile.json').write_text(json.dumps({'welcome':True,'nick':'Testeur','engine':'vodka','vodka':str(d/'vodka.exe')}))
    repo='https://github.com/example/sample'
    with zipfile.ZipFile(d/'fixture.zip','w') as z:z.writestr('folder/launcher.exe','inert test file')
    b=(d/'fixture.zip').read_bytes()
    (d/'fixture.json').write_text(json.dumps(dict(tag_name='v1',draft=False,prerelease=False,assets=[dict(name='fixture.zip',size=len(b),browser_download_url=repo+'/releases/download/v1/fixture.zip',digest='sha256:'+hashlib.sha256(b).hexdigest())])))
    (d/'servers.json').write_text(json.dumps({'servers':[{'name':'Public RP fixture','ip':'127.0.0.1','port':7788,'players':3,'max_players':32,'version':'0.3.3','verified':True}]}))
    (d/'curl').write_text("""#!/bin/bash
case "${!#}" in
 https://api.github.com/repos/example/sample/releases/latest) src="$LOCALAPPDATA/fixture.json";;
 https://github.com/example/sample/releases/download/v1/fixture.zip) src="$LOCALAPPDATA/fixture.zip";;
 https://masterlist.vimp.app/servers) src="$LOCALAPPDATA/servers.json";;
 *) exit 1;;
esac
while [ "$1" != '-o' ];do shift;done
cp "$src" "$2"
""");(d/'curl').chmod(0o700)
    proc=subprocess.Popen(['target/debug/VIStudio'],env={**os.environ,'LOCALAPPDATA':td,'PATH':td+':'+os.environ['PATH']},stdout=subprocess.PIPE,text=True)
    try:
        url=proc.stdout.readline().strip()
        browser=pw.chromium.launch(executable_path=os.environ.get('CHROMIUM','/usr/bin/chromium'),args=['--no-sandbox'])
        page=browser.new_page(viewport={'width':1360,'height':858});errors=[]
        page.on('pageerror',lambda e: errors.append(str(e)))
        page.on('dialog',lambda msg: msg.accept())
        page.route('**/functions/v1/vi-studio',lambda r:r.fulfill(json={'rows':[],'eligible':False,'admin':False}))
        page.goto(url);page.wait_for_function('!!S.version')
        page.click('nav [data-tab=mods]');page.get_by_text('Installé',exact=True).wait_for()
        page.select_option('#emoteWheel','F8');page.select_option('#emoteSync','K');page.select_option('#emotePad','RB');page.click('#emoteSave')
        page.wait_for_timeout(250)
        v=json.loads((d/'scripts/.data/vi_emotes.json').read_text())
        assert v['settings']=={'version':8,'music':False,'wheel_key':'F8','sync_key':'K','pad_button':'RB'}
        page.click('nav [data-tab=home]');page.click('#addEngine')
        page.fill('#customName','Test moteur');page.fill('#customUrl',repo);page.click('#customSearch')
        page.click('#customResult .entry button');page.wait_for_selector('#customExe')
        page.click('#customRegister');page.get_by_text('Test moteur',exact=True).wait_for()
        custom=json.loads((profile/'custom-engines.json').read_text());assert pathlib.Path(custom[0]['path']).read_text()=='inert test file'
        page.click('nav [data-tab=rp]');page.get_by_text('Public RP fixture',exact=True).wait_for()
        page.screenshot(path='/tmp/604-rp-preview.png')
        page.fill('#rpSearch','nothing');page.get_by_text('Aucun serveur correspondant dans la liste reçue.').wait_for()
        page.click('nav [data-tab=community]');page.click('#voiceTab');page.get_by_text('◖))  Général').wait_for()
        page.screenshot(path='/tmp/604-voice-preview.png')
        assert not errors,errors
        print('VI-Emotes VISE nested settings, custom GitHub engine, RP list/filter, voice UI: OK')
        browser.close()
    finally:proc.terminate();proc.wait()
