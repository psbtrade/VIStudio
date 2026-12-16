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
  import json
  page.on("dialog",lambda x:x.accept())
  page.wait_for_selector("#introName")
  shot("Intro")
  page.fill("#introName","Essai")
  page.click("#introNext");page.click("#needGuide")
  page.wait_for_selector("#forward");page.click("#forward")
  page.wait_for_timeout(800);assert page.evaluate("document.querySelector('#checkVideo')?.currentTime>0.15")
  shot("GuideVideo");click("#close")
  assert page.evaluate("cfg.welcome&&cfg.nick==='Essai'")
  page.reload();page.wait_for_timeout(500);assert page.evaluate("cfg.welcome===true")
  assert not page.locator('#drawer').is_visible()
  assert page.input_value("#nick")=="Essai"
  shot('Accueil')
  click('header [data-pane=settings]');click('#pane [data-theme=white]');shot('White');click('#pane [data-theme=dark]');click('#close');shot('Dark')
  click('header [data-pane=settings]');click('#pane [data-theme=vi]');click('#commit')
  requests=[]
  def capture_install(route):
   body=route.request.post_data_json
   if body['action']=='install':
    requests.append(body)
    route.fulfill(json={'installing':False})
   else:route.continue_()
  page.route("**/api",capture_install)
  for engine in ('larp','vodka'):
   click('nav [data-pane=setup]');shot('Setup');click('#pane [data-pane='+engine+']')
   assert not page.locator('#skipPrologue').is_checked()
   click('#install')
   assert requests[-1]['engine']==engine and requests[-1]['skipPrologue']==False
   page.get_by_text("Passer le prologue",exact=True).click()
   assert page.locator('#skipPrologue').is_checked()
   click('#install')
   assert requests[-1]['engine']==engine and requests[-1]['skipPrologue']==True
   shot('Story-'+engine);click('#close')
  page.unroute("**/api",capture_install)
  print("Opt-in on new Vodka and LarpCity • install payload OK")
  (d/'mods').mkdir();(d/'mods/MenyooDX12.dll').touch();(d/'mods/test.asi').touch();(d/'mods/test.ini').write_text('ToggleKey=117\n')
  (d/'VI-Menyoo').mkdir()
  (d/'vodka-portable.txt').touch()
  (d/'launcher-config.json').write_text(json.dumps({'paths':{'gameDir':str(d)},'launch':{'vsync':True,'console':'series-s'}}))
  for k,n in [('vodka','vodka.exe'),('launcher','vodka-launcher.exe'),('server','VI-Menyoo/menyoo-server.exe')]:
   f=d/n;f.write_text('#!/bin/sh\n'+('read line\necho "$line" > stopped' if k=='server' else 'echo "$@" > args'));f.chmod(0o700)
  md=d/'mods/menyooStuff';md.mkdir();ini=md/'menyooConfig.ini';ini.write_text('[settings]\nopen_key = 118\n')
  click('#engines [data-pane=vodka]');shot('Fresh');click('#reuse');page.fill('#localPath',str(d));click('#use');page.wait_for_selector('#openEngine');click('#close')
  assert not page.locator('[data-start=vodka]').count()
  click('[data-check=vodka]')
  page.wait_for_selector('#recheck')
  assert 'ne contient pas game_scarlett_master.exe' in page.inner_text('#pane')
  (d/'game_scarlett_master.exe').touch()
  click('#recheck')
  page.get_by_text('Jeu détecté',exact=True).wait_for()
  shot('CheckGame')
  click('#close')
  page.evaluate("api('state')")
  shot("Play")
  click('[data-start=vodka]');page.wait_for_timeout(300)
  assert (d/'args').read_text().strip()=='--play'
  click('nav [data-tab=mods]');shot('Mods')
  click('#browseMods');shot("Catalog");click("#close")
  page.select_option('#files .entry:last-child select','119');page.wait_for_timeout(220);assert '119' in (d/'mods/test.ini').read_text()
  click('#files .entry:last-child button');assert (d/'mods/test.asi.off').exists()
  click('button[data-pane=menyoo]:visible');click('#pad');assert '107' in ini.read_text() and len(list(md.glob('*.bak')))==1;click('#fseven');assert '118' in ini.read_text();click('#close')
  click('[data-pane=saves]:visible');assert page.inner_text('#starter')=='Passer le prologue';click('#starter');page.locator('#report').get_by_text('Plomberie').wait_for();assert len(list(d.glob('data/7952987A/saves/*/*/SARC*')))==2;click('#close')
  click('[data-pane=presets]:visible');assert 'PRIVATE' not in page.inner_text('#pane');shot('Presets');click('[data-apply="0"]');assert 'frame_rate = 40' in (d/'data/7952987A/settings.ini').read_text();click('#close')
  click('nav [data-tab=servers]');shot('Servers')
  click('#hostTop');page.fill('#srvname','Studio Test');click('#host');page.wait_for_selector('#address');assert 'master_relays = []' in (d/'VI-Menyoo/vi-session.toml').read_text()
  assert json.loads((md/'auto_join.json').read_text())['address']=='127.0.0.1:27025';assert (d/'args').read_text().strip()=='--play'
  click('#stop');assert (d/'VI-Menyoo/stopped').read_text().strip()=='stop'
  click('#close');click('#cancelJoin')
  l=d/'larp'
  (l/'bin').mkdir(parents=True)
  for n in ('bin/larp.exe','bin/launch.ps1','series-s.cmd','series-x.cmd'):(l/n).touch()
  click('nav [data-tab=home]');click('#engines [data-pane=larp]');click('#reuse')
  page.fill('#localPath',str(l));click('#use');click('#openEngine')
  def folder_reply(route):
   if route.request.post_data_json['action']=='pick': route.fulfill(json={'path':str(d)})
   else:route.continue_()
  page.route("**/api",folder_reply)
  click('#folderLarp')
  page.wait_for_selector('#larpStart:enabled')
  assert (l/'game-dir.txt').read_text(encoding="utf-8-sig").strip()==str(d)
  shot("LarpLauncher");click("#close")
  assert page.locator('[data-start=larp]').is_visible()
  page.unroute("**/api",folder_reply)
  print('LarpCity folder assistant, UTF8, game detection OK')
  click('nav [data-tab=community]');shot('Chat');click('nav [data-tab=transfer]');shot('Transfer');click('#dTab');shot('Direct')
  assert page.request.post(url.split('#')[0]+'api',data={'action':'host'}).status==403
  print('Menyoo bindings, save, settings, UI, mock host, game, mods, token OK')
 finally:proc.terminate()
