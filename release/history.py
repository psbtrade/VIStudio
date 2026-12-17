"""Bundle public release text as data only, before compiling the Windows build."""
import base64, json, subprocess
from pathlib import Path
out=Path('src/improvements.js')
rows=[]
for page in range(1,101):
    payload=subprocess.check_output(['gh','api',f'repos/psbtrade/VIStudio/releases?per_page=100&page={page}'])
    batch=json.loads(payload)
    rows.extend({key:item.get(key) for key in ('name','tag_name','body','published_at','html_url')} for item in batch if not item['draft'])
    if len(batch)<100:
        break
print('Public releases bundled',len(rows))
data=base64.b64encode(json.dumps(rows,ensure_ascii=True).encode()).decode()
out.write_text(out.read_text(encoding="utf-8").replace('/*HISTORY_BASE64*/',data),encoding="utf-8")
