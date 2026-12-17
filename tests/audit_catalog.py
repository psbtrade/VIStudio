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
