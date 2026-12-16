"""Exercise catalogue download, verification and installation without publishing a post."""
import hashlib, json, os, pathlib, subprocess, tempfile, zipfile
from playwright.sync_api import sync_playwright
with tempfile.TemporaryDirectory() as td, sync_playwright() as pw:
    d=pathlib.Path(td)
    profile=d/'VIStudioNext'
    profile.mkdir()
    (d/'vodka.exe').touch()
    (d/'vodka-portable.txt').touch()
    (profile/'profile.json').write_text(json.dumps({'welcome':True,'nick':'Testeur','engine':'vodka','vodka':str(d/'vodka.exe')}))
    repo='https://github.com/example/sample'
    with zipfile.ZipFile(d/'fixture.zip','w') as z:
        z.writestr('Sample.ini','HotKey=119')
        z.writestr('Sample.asi','Inert test file')
    content=(d/'fixture.zip').read_bytes()
    asset=dict(name='fixture.zip',size=len(content),browser_download_url=repo+'/releases/download/v1/fixture.zip',digest='sha256:'+hashlib.sha256(content).hexdigest())
    meta=dict(tag_name='v1',draft=False,prerelease=False,assets=[asset])
    (d/'fixture.json').write_text(json.dumps(meta))
    (d/'curl').write_text("""#!/bin/bash
case "${!#}" in
 https://api.github.com/repos/example/sample/releases/latest) src="$LOCALAPPDATA/fixture.json";;
 https://github.com/example/sample/releases/download/v1/fixture.zip) src="$LOCALAPPDATA/fixture.zip";;
 *) exit 1;;
esac
while [ "$1" != '-o' ];do shift;done
cp "$src" "$2"
""")
    (d/'curl').chmod(0o700)
    proc=subprocess.Popen(['target/debug/VIStudio'],env={**os.environ,'LOCALAPPDATA':td,'PATH':td+':'+os.environ['PATH']},stdout=subprocess.PIPE,text=True)
    try:
        url=proc.stdout.readline().strip()
        b=pw.chromium.launch(executable_path=os.environ.get('CHROMIUM','/usr/bin/chromium'),args=['--no-sandbox'])
        page=b.new_page(viewport={'width':1260,'height':800})
        errors=[]
        page.on('pageerror',lambda e: errors.append(str(e)))
        page.on('dialog',lambda msg: msg.accept())
        page.set_default_timeout(10000)
        def community(route):
            q=route.request.post_data_json
            rows=[]
            if q.get("kind") in ("mod","engine"):
                rows=[dict(id=4,name="Testeur",avatar="",body="Test de module",at="2026-01-01T10:00:00Z",extra=dict(url=repo,description="Exemple de fichier privé."))]
            route.fulfill(json={"rows":rows,"eligible":False,"admin":False},headers={'Access-Control-Allow-Origin':url.split('/#')[0]})
        page.route("**/functions/v1/vi-studio",community)
        page.goto(url)
        page.click("#extraEngines .releasePicker button")
        page.click("#extraEngines .releaseFiles .entry button")
        page.wait_for_selector("#extraEngines [data-show]")
        assert not (d/'mods').exists()
        page.click('nav [data-tab=mods]')
        page.click('#browseMods')
        page.click("#communityMods .releasePicker button")
        page.click("#communityMods .releaseFiles .entry button")
        page.wait_for_selector("#communityMods [data-show]")
        page.screenshot(path='/tmp/catalog603.png')
        page.get_by_text("Ajouter à Vodka sans activer",exact=True).click()
        page.wait_for_selector('#files select')
        assert page.input_value('#files select')=='119'
        assert (d/'mods/Sample.asi.off').read_text()=='Inert test file'
        assert not (d/'mods/Sample.asi').exists()
        assert len(list((profile/'Catalogue').glob('*/fixture.zip')))==2
        asset["digest"]='sha256:'+'1'*64
        (d/'fixture.json').write_text(json.dumps(meta))
        page.click('#browseMods')
        page.click("#communityMods .releasePicker button")
        page.click("#communityMods .releaseFiles .entry button")
        page.get_by_text("Empreinte de l’archive incorrecte.",exact=True).wait_for()
        assert len(list((profile/'Catalogue').glob('*/fixture.zip')))==2
        assert not list((profile/'Catalogue').glob('*/*.part'))
        assert not errors,errors
        print("Catalogue engine, mod import, disabled by default, INI key and invalid ZIP digest rejection OK")
        b.close()
    finally:
        proc.terminate();proc.wait()
