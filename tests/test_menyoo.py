"""Start the locally compiled Menyoo server with public registration disabled. No game required."""
import tempfile,pathlib,subprocess,os,time,json,urllib.request,shutil,tomllib
with tempfile.TemporaryDirectory() as td:
 d=pathlib.Path(td)
 game=d/'vodka-launcher.exe'
 game.write_text('#!/bin/sh\nprintf "%s" "$1" > arg.txt\n')
 game.chmod(0o700)
 (d/'vodka.exe').touch()
 (d/'game_scarlett_master.exe').touch()
 (d/'launcher-config.json').write_text(json.dumps({'paths':{'gameDir':str(d)}}))
 (d/'mods/menyooStuff').mkdir(parents=True)
 (d/'mods/MenyooDX12.dll').touch()
 srv=d/'VI-Menyoo'
 srv.mkdir()
 shutil.copy2(os.environ['MENYOO_SERVER'],srv/'menyoo-server.exe')
 proc=subprocess.Popen(['target/debug/VIStudio'],env={**os.environ,'LOCALAPPDATA':td},stdout=subprocess.PIPE,text=True)
 try:
  origin,key=proc.stdout.readline().strip().split('/#')
  c=urllib.request.build_opener(urllib.request.ProxyHandler({}))
  def api(action,**kw):
   v=json.load(c.open(urllib.request.Request(origin+"/api",data=json.dumps(dict(action=action,**kw)).encode(),headers={"Origin":origin,"X-Club":key})))
   assert not v.get('error'), v.get('error')
   return v
  api('select',engine="vodka",path=str(d))
  state=api("host",name="Studio Local",max=6,public=False)
  time.sleep(0.5)
  print((srv/'vi-server.log').read_text()[:340])
  assert state['host'] and api('state')['host']
  server=tomllib.loads((srv/'vi-session.toml').read_text())
  assert not server['public'] and not server['master_relays'] and server['max_players']==6
  assert (srv/'data/vi-studio.db').exists()
  assert (d/'arg.txt').read_text()=='--play'
  join=json.loads((d/'mods/menyooStuff/auto_join.json').read_text())
  assert join['password']==server['password'] and join['address']=='127.0.0.1:27025'
  api('stop')
  time.sleep(1)
  assert not api('state')['host']
  print('Real dedicated server lifecycle OK')
 finally:
  try:api('stop')
  finally:proc.terminate()
