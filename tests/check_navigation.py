"""Render the embedded UI without accounts or game data, exercise the native bridge with fixtures."""
import os,subprocess,tempfile
from pathlib import Path
src=Path('src')
doc=(src/'index.html').read_text(encoding='utf8')
for key,name in zip('STUDIO_CSS VI_I18N VI_FEATURED VI_IMPROVEMENTS STUDIO_JS'.split(),'studio.css i18n.js featured-mods.js improvements.js studio.js'.split()):
    doc=doc.replace('/*'+key+'*/',(src/name).read_text(encoding='utf8'))
doc=doc.replace('<script src="/peer.js"></script>','<script>window.fetch=async()=>({ok:true,json:async()=>[]})</script>')
doc=doc[:doc.index('      api("state").then(() => {',doc.index('      drawIcons();\n      go("home");'))]+'''
(async()=>{
const check=(ok,name)=>{if(!ok)throw Error(name)};
let calls=[];
api=async(a,b)=>{calls.push([a,b]);return a==='profiles'?{values:{},engine:'vodka'}:{ok:true}};
S.installed=[true,true];S.playable=[true,true];cfg.vodka="ok";cfg.larp="ok";
for(const locale of ['fr','en','es']){
 viApplyLanguage(locale);
 check(new Set(all('nav button').map(b=>b.offsetTop)).size===1,'wrap '+locale);
 check($('nav').scrollWidth<=$('nav').clientWidth+1,'overflow '+locale+' '+$('nav').scrollWidth+' vs '+$('nav').clientWidth);
}
viApplyLanguage('fr');
check(viHistory.length>0,'empty history');
fetch=async()=>({ok:false,status:403});
await viReadReleaseNotes(true);
check($('.viNoteItem') && $('#historyStatus').textContent.includes('403'),'archive');
fetch=async()=>({ok:true,json:async()=>[{name:'VI',body:'test desc',tag_name:'test'}]});
await viReadReleaseNotes(true);
check($('.viNoteBody').textContent==='test desc','sync');
cloud=async()=>null;
go('mods');
check(all('#mods [data-engine]').length===2 && !$('#modV') && !$('#browseMods'),'duplicate controls');
check(all('.viCuratedMod').length>5,'catalog');
await panel('viStudio');
$('.viModes button').click();
await $('#viRun').onclick();
check(calls.some(([a,b])=>a==='play' && b.workers===2 && b.lean && b.engine==='vodka'),'play');
document.body.textContent='NAV_PASS';
})().catch(e=>{document.body.textContent='NAV_FAIL '+e.message});
</script></body></html>'''
if __name__=='__main__':
    chrome=Path(os.environ['ProgramFiles'])/'Google/Chrome/Application/chrome.exe'
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as d:
        path=Path(d)/'ui.html'
        path.write_text(doc,encoding='utf8')
        for w in (984,1280,1600):
            p=subprocess.run([str(chrome),'--headless','--disable-gpu','--disable-background-networking','--no-first-run','--user-data-dir='+str(Path(d)/str(w)),'--window-size='+str(w)+',850','--virtual-time-budget=1500','--dump-dom',path.as_uri()],capture_output=True,timeout=40)
            print(w,p.returncode)
            if b'<body>NAV_PASS</body>' not in p.stdout and b'>NAV_PASS</body>' not in p.stdout:
                print(p.stderr[-280:],p.stdout[-280:])
                raise SystemExit('Navigation failed')
