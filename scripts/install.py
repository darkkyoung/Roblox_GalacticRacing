"""Pinned Linux x86_64 CLI tools. Installs only into the local, ignored .tools/."""
import hashlib, io, pathlib, urllib.request as u, zipfile, json
dest=pathlib.Path('.tools'); dest.mkdir(exist_ok=True)
pins=json.loads(pathlib.Path('tools.lock.json').read_text())
for spec in pins:
    names=spec['files']
    def digest(data): return hashlib.sha256(data).hexdigest()
    if all((dest/n).exists() and digest((dest/n).read_bytes())==h for n,h in names.items() if h) and all(names.values()): continue
    for url in spec['urls']:
        try:
            req=u.Request(url,headers={'Accept':'application/octet-stream','User-Agent':'GalacticRacing-build'})
            data=u.urlopen(req,timeout=45).read()
            if 'archive' in spec: assert digest(data)==spec['archive']
            archive=zipfile.ZipFile(io.BytesIO(data))
            for n,h in names.items():
                b=archive.read(next(x for x in archive.namelist() if x.split('/')[-1]==n))
                if h: assert digest(b)==h
                p=dest/n;p.write_bytes(b);p.chmod(0o755)
            break
        except Exception as e: print(url, type(e).__name__,flush=True)
    else: raise SystemExit('Unable to install '+spec['version'])
