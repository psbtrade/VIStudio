"""Build the same ZIP locally or from the Windows release workflow."""
import hashlib
from pathlib import Path
import sys
import zipfile

app, client, source = map(Path, sys.argv[1:])
def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

if sha(client) != '0921f22667d3be82164c4609cf17d9f098fcd86e510e23ab6c25d37272f767e8':
    raise ValueError("unexpected client")
if sha(source) != 'cc4d4f78565dca1cac906f6ec9ba4f79a466e80614fdb4887b0023b149df1a1e':
    raise ValueError("unexpected sources")
files = {'VIStudio.exe':app, 'WebView2Loader.dll':Path('release/WebView2Loader.dll'),
         'Runtime/qbittorrent.exe':client, 'Sources/qBittorrent-release-5.3.1.zip':source,
         'DEMARRER.txt':Path('release/DEMARRER.txt')}
for path in Path('release/Licences').rglob('*'):
    if path.is_file():
        files[path.relative_to('release').as_posix()]=path
for tree in ['src','community','menyoo-mp-proto','release']:
    for path in Path(tree).rglob('*'):
        if path.is_file() and path.suffix not in ['.pyc','.dll'] and 'Licences' not in path.parts:
            files['Sources/'+path.as_posix()] = path
for name in ['Cargo.toml','Cargo.lock','README.md',*Path('tests').glob('test_*.py')]:
    files['Sources/'+str(name)] = Path(name)
name=Path("VIStudio-Windows-x64.zip")
with zipfile.ZipFile(name,'w',zipfile.ZIP_DEFLATED,compresslevel=7) as z:
    for dest,path in sorted(files.items()):
        z.write(path,'VIStudio/'+dest)
    z.writestr('VIStudio/SHA256.txt',''.join(f'{sha(path)}  {dest}\r\n' for dest,path in sorted(files.items())))
with zipfile.ZipFile(name) as z:
    if z.testzip() is not None:
        raise ValueError("invalid archive")
print(sha(name),name.stat().st_size)
