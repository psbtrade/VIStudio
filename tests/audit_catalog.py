"""Inspect ZIP metadata from catalog publishers without extracting or running any mod."""
import hashlib,io,json,re,subprocess,zipfile,urllib.request
from pathlib import Path
src=Path('src/featured-mods.js').read_text().split('const viModLocale')[0]
for repo in dict.fromkeys(re.findall(r'url"?\s*:\s*"https://github.com/([\w.-]+/[\w.-]+)"',src)):
    try:
        release=json.loads(subprocess.check_output(['gh','api','repos/'+repo+'/releases/latest'],timeout=20))
        print('PROJECT',repo,ascii(release['tag_name']))
        for a in release['assets'][:12]:
            name=a['name']
            print('FILE',ascii(name),a['size'],str(a.get('digest'))[:10])
            if not name.lower().endswith('.zip') or a['size']>90000000 or not a.get('digest'):continue
            if re.search(r'darner|linux|victory|symbols|debug|android|source',name,re.I):continue
            url=a['browser_download_url']
            if not url.lower().startswith('https://github.com/'+repo.lower()+'/releases/download/'):continue
            with urllib.request.urlopen(url,timeout=30) as resp:
                data=resp.read(a['size']+1)
            if 'sha256:'+hashlib.sha256(data).hexdigest()!=a['digest']:raise ValueError('digest')
            with zipfile.ZipFile(io.BytesIO(data)) as z:
                print('SHA_OK',len(z.namelist()),ascii(z.namelist()[:18])[:500])
    except Exception as e:
        print('UNAVAILABLE',repo,type(e).__name__)

# Distinguish GitHub downloads (including updates) from participating local profiles.
def releases(repo):
    pages=json.loads(subprocess.check_output(['gh','api','--paginate','--slurp','repos/'+repo+'/releases?per_page=100'],timeout=60))
    return [r for page in pages for r in page if not r['draft'] and not r['prerelease']]
public=releases('psbtrade/VIStudio')
counts=[(r['tag_name'],a['download_count']) for r in public for a in r['assets'] if a['name']=='VIStudio-Windows-x64.zip']
print('ZIP downloads',sum(c[1] for c in counts),len(counts),'releases',ascii(counts[:6]))
upstream=json.loads(subprocess.check_output(['gh','api','repos/skuza-oss/vodka/releases/tags/v0.7.7']))
print('BASE',ascii([(a['name'],a['size']) for a in upstream['assets']]))
