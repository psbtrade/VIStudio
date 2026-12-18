"""Render the embedded UI without accounts or game data, exercise the native bridge with fixtures."""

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
$('#addEngine').click();
check(pane==='addEngine'&&$('#customName')&&screen!=='mods','engine route');
$('#customUrl').value='https://example.org/engine.zip';$('#customUrl').oninput();
check(!$('#customHash').hidden,'direct ZIP');
closePane();
go('mods');
check(all('#mods [data-engine]').length===2 && !$('#modV') && !$('#browseMods'),'duplicate controls');
check(all('.viCuratedMod').length>5,'catalog');
const discovery=document.createElement("div");
viFeaturedMods(discovery,"larp","","adult",false);
check(!discovery.querySelector(".viAdultMod"),"age filter");
viFeaturedMods(discovery,"larp","","adult",true);
check(discovery.querySelectorAll(".viAdultMod").length===2,"adult catalog");
discovery.querySelector(".viCuratedActions .viZip").click();
check(pane==="modImport"&&$("#zipLink"),"mod import");
closePane();
await panel('viStudio');
check($('#viAdaptive').disabled && !!$('#pane details'),'stable engine');
S.beta=true;
await panel('viStudio');
check($('#viAdaptive').checked && !$('#viAdaptive').disabled,'beta engine');
all('.viModes button')[3].click();
check($('#viRes').value==='2560x1440'&&$('#vi-upscaler').value==='dlss'&&$('#vi-upscaler_mode').value==='balanced','4070');
$('#viProfileName').value='Test';await $('#viSave').onclick();
check($('#viRecall').value==='Test','save profile');
$('.viModes button').click();
await $('#viRun').onclick();
check(calls.some(([a,b])=>a==='play' && b.workers===2 && b.adaptive && b.lean && b.engine==='vodka'),'play');
const chatOps=[];
screen="community";installation={};session="admin";$("#forum").hidden=false;
cloud=async(op,args)=>{
  chatOps.push([op,args]);
  return op==="list"?{admin:true,blocked:false,rows:[{id:1,body:"test",name:"VI",at:new Date().toISOString(),mine:true,extra:{}}]}:{ok:true};
};
await pollChat(true);
check(!attach.hidden,"admin upload");
emojiRow.firstChild.click();
check($("#talkText").value.length>0,"emoji");
const transfer=new DataTransfer();
transfer.items.add(new File([new Uint8Array(30001)],"test.zip"));
chatFile.files=transfer.files;chatFile.onchange();
await $("#talkForm").onsubmit({preventDefault(){}});
check(chatOps.filter(([op])=>op==="chat-part").length===2&&chatOps.some(([op,q])=>op==="post"&&q.filename==="test.zip"),"upload");
session="";await pollChat(true);check(attach.hidden,"member rights");
screen="home";
cloud=async(op)=>op==='support-config'?{enabled:true}:null;
await panel("donate");
$("#donationCard [data-donation-amount='15']").click();
check($("#donationAmount").value==="15" && !$("#supportWhop").disabled,"gift selection");
$("#donationAmount").value="501";$("#donationAmount").oninput();
check($("#supportWhop").disabled && $("#supportCrypto").disabled,"gift limits");
const mockFile=priv=>new File(["d4:infod4:name1:x6:pieces20:123456789012345678907:privatei"+priv+"eee"],"sample.torrent");
check((await viPublicMagnet(mockFile(0))).length===60,"magnet");
check(await viPublicMagnet(mockFile(1)).then(()=>false,()=>true),"private");
const box=document.createElement("div");box.innerHTML='<b id="zipCount"></b><span id="zipDetail"></span>';
fetch=async()=>({ok:true,json:async()=>[{tag_name:"test",assets:[{name:"VIStudio-Windows-x64.zip",download_count:17}]}]});
await downloadCounts(box);check(box.firstChild.textContent==="17","download counts");
window.navResult='NAV_PASS';
})().catch(e=>{window.navResult='NAV_FAIL '+e.message});
</script></body></html>'''
if __name__=='__main__':
    from playwright.sync_api import sync_playwright
    with sync_playwright() as pw:
        browser=pw.chromium.launch(channel="chrome")
        for w in (984,1280,1600):
            p=browser.new_page(viewport={"width":w,"height":850})
            errors=[]
            p.on("pageerror",lambda e: errors.append(ascii(e.stack[:280])))
            p.route('**/*',lambda route:route.fulfill(body=doc,content_type='text/html; charset=utf-8') if route.request.url=='http://127.0.0.1:8123/' else route.abort())
            p.goto('http://127.0.0.1:8123/',wait_until="domcontentloaded")
            p.wait_for_function('window.navResult?.startsWith("NAV_")',timeout=8000)
            result=p.evaluate("window.navResult")
            print(w,ascii(result))
            if result!='NAV_PASS':raise SystemExit('Navigation failed')
            p.close()
            if errors: raise SystemExit(str(errors))
        browser.close()
