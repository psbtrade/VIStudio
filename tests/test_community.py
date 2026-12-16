"""Desktop actions against an isolated, in-memory community. No real posts or credentials."""
from playwright.sync_api import sync_playwright
import tempfile,subprocess,os

with tempfile.TemporaryDirectory() as td, sync_playwright() as pw:
    proc=subprocess.Popen(['target/debug/VIStudio'],env={**os.environ,'LOCALAPPDATA':td},stdout=subprocess.PIPE,text=True)
    try:
        url=proc.stdout.readline().strip()
        browser=pw.chromium.launch(executable_path=os.environ.get('CHROMIUM','/usr/bin/chromium'), args=['--no-sandbox'])
        page=browser.new_page(viewport={'width':1280,'height':768})
        page.set_default_timeout(8500)
        page.on('dialog',lambda msg: msg.accept())
        errors=[]
        page.on('pageerror',lambda e: errors.append(str(e)))
        privileged=False
        stored=[]
        def serve(route):
            q=route.request.post_data_json
            assert len(q["key"])==64
            admin=privileged and q["token"]=="test-session"
            r={"ok":True}
            if q["op"]=="access": r={"eligible":privileged,"admin":admin}
            elif q["op"]=="login" and privileged: r={"token":"test-session"}
            elif q["op"]=="summary" and admin:
                r=dict(total=1,active=1,plays=2,removed=0,logs=[],bans=[],vodka=1,larp=1)
            elif q["op"]=="list":
                r=dict(rows=[x for x in stored if x["kind"]==q["kind"] and x["channel"]==q["channel"]],admin=admin,blocked=False)
            elif q["op"]=="post":
                assert q["name"]=="Testeur"
                stored.append(dict(id=len(stored)+1,pinned=False,mine=True,at="2026-01-01T10:00:00Z",**{k:q[k] for k in ("body","kind","channel","name","avatar")},extra=q.get("extra",{})))
            elif q['op']=="pin" and admin: stored[0]['pinned']=True
            elif q['op']=="delete" and admin: stored.pop(0)
            else: errors.append(q['op'])
            route.fulfill(json=r,headers={'Access-Control-Allow-Origin':url.split('/#')[0]})
        page.route("**/functions/v1/vi-studio",serve)
        page.goto(url)
        page.fill('#introName','Testeur')
        page.click('#introNext')
        page.click('#hasGame')
        page.wait_for_selector('#drawer',state='hidden')
        page.wait_for_timeout(5800); assert page.evaluate('heroIndex>0')
        assert page.is_hidden('#accessAdmin')
        page.click('nav [data-tab=community]')
        page.fill('#talkText','<b>Bonjour</b>')
        page.click('#talkSend')
        page.get_by_text('<b>Bonjour</b>',exact=True).wait_for()
        assert 'Testeur' in page.inner_text('#timeline')
        privileged=True
        page.reload()
        page.click('#accessAdmin')
        page.fill('#adminPw','example-test')
        page.click('#login button')
        page.wait_for_selector('#adminBody .numbers')
        page.screenshot(path='/tmp/admin-test.png')
        page.click('[data-a=bans]')
        page.click('#manageChat')
        page.click('[data-act=pin]')
        page.wait_for_selector('#pinned article')
        page.click('#pinned [data-act=delete]')
        page.wait_for_selector('.emptyTalk')
        page.click('nav [data-tab=mods]')
        page.click('#browseMods')
        page.click('#modV')
        page.click('#modForm summary')
        for k,v in dict(title='Mod test',url='https://github.com/example/example',description='Test de publication').items():
            page.fill(f'#modForm [name={k}]',v)
        page.click('#modForm form button')
        page.wait_for_selector('#communityMods .entry')
        page.click('#modL')
        page.wait_for_selector('#communityMods .note')
        assert 'Mod test' not in page.inner_text('#communityMods')
        assert not errors,errors
        print("Onboarding, carousel, chat, identity, admin visibility, login, pin, delete and mod filters OK")
        browser.close()
    finally:
        proc.terminate()
        proc.wait()
