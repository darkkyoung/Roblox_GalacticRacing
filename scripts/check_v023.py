"""Verify the v0.23 Studio package without treating Luau service doubles as Studio."""
from pathlib import Path as P
import csv
import json
import base64
import subprocess as sp
import tempfile
import xml.etree.ElementTree as ET


def run(*args):
    return sp.check_output(list(map(str, args)), text=True)


def tool(k):
    return P('.tools') / k


files = (sorted(P('v023').rglob('*.luau')) + sorted(P('tests').glob('v023_*.luau'))
         + sorted(P('scripts').glob('v023_*.luau')))
run(tool('stylua'), '--check', '--syntax', 'Luau', *files)
run(tool('luau-analyze'), *files)
for src in files:
    sp.run([tool('luau-compile'), src], check=True, stdout=sp.DEVNULL)
print('PASS format, analysis, bytecode compilation for', len(files), 'Luau files')
for case in ('maps','clearance','seams','server','splits','market'):
    print(run(tool('luau'), '-O2', 'tests/v023_'+case+'.luau'), end='')
for k in ('runtime','profiles','hulls','fx'):
    print(run('python3', ('scripts/v022_' if k=='hulls' else 'scripts/v023_') + k + '.py'),end='')
replay=run(tool('luau'),'-O2','tests/v023_laps.luau')
P('evidence/v0.23-laps.csv').write_text(replay)
rows=list(csv.DictReader(replay.splitlines()))
assert len(rows)==len({(r['hull'],r['inputs']) for r in rows})==24
for r in rows:
    assert 110<float(r['seconds'])<240 and int(r['contact_ticks'])==0 and int(r['gates'])==72
    assert int(r['wrecks'])==0 and r['route']=='Redwash'
    assert int(r['shortcuts'])==(3 if r['inputs'] in ('attack','all') else 0)
    assert int(r['manual'])==(0 if r['inputs']=='main' else 3)
    assert int(r['A'])==(3 if r['inputs']=='all' else 0)
assert sum(int(r['B']) for r in rows)>5
for c,a in zip(rows[1::4],rows[2::4]):
    gain=float(c['branchWindow'])-float(a['branchWindow'])
    print(c['hull'],'same boost, launch window savings', round(gain,3))
    assert gain>3
print('PASS Redwash 24 races, 72 laps, 1728 gates')
stem = 'build/GalacticRacing-v0.23.'
project = 'v023.project.json'
for ext in ('rbxl', 'rbxlx'):
    print(run(tool('rojo'), 'build', project, '-o', stem+ext).strip())
xml, poses, props = {}, {}, {}


def walk(n, path=''):
    for node in n.findall('Item'):
        p = {k.get('name'): k for k in node.find('Properties')}
        name = p['Name'].text
        k = '.'.join(filter(None, (path, name)))
        assert k not in xml, k
        typ = node.get('class')
        xml[k] = (typ, p['Source'].text if 'Source' in p else None)
        props[k] = p
        if typ in ('Part', 'WedgePart', 'SpawnLocation'):
            assert 'Position' not in p and len(p['CFrame']) == 12
            poses[name] = [float(v.text) for v in p['CFrame']]
        walk(node, k)


walk(ET.parse(stem+'rbxlx').getroot())
assert 'v0.23' in props['StarterPlayer.StarterPlayerScripts.ApexClient.Console']['Source'].text
assert not poses and not any(k.startswith("Workspace.") for k in xml)
assert 'ReplicatedStorage.Apex.Market' in xml
chunks = ''.join(xml['StarterPlayer.StarterPlayerScripts.ApexClient.Art'+str(i)][1].split('[[')[1].split(']]')[0] for i in (1,2,3))
raw=sp.check_output(['zstd','-d','-c'],input=base64.b64decode(chunks,validate=True))
assert len(raw)==960*540*4 and set(raw[3::4])=={255}
print("PASS embedded menu background, 960 x 540 RGBA. No walkable lobby.")
for key in "Sable Iris Tern Vector Anvil Manta road stone alloy sand".split():
    encoded=xml["StarterPlayer.StarterPlayerScripts.ApexClient.Media"+key][1].split("[[")[1].split("]]")[0]
    raw=sp.check_output(["zstd","-d","-c"],input=base64.b64decode(encoded,validate=True))
    assert len(raw)==(704*352*4 if key.istitle() else 128*128*4)
    assert max(raw[3::4])==255 and (min(raw[3::4])==0)==key.istitle()
print("PASS six transparent portraits and four opaque material tiles decoded from place")
with tempfile.TemporaryDirectory(dir='build') as tmp:
    f=P(tmp)/'manifest.json'
    run(tool('rbxmk'),'run','scripts/readplace.lua',stem+'rbxl',f)
    decoded = json.loads(f.read_text())
    assert len(decoded) == len(xml)
    assert {r['path']:(r['kind'], r.get('source')) for r in decoded} == xml
sources = []


def paths(obj):
    if isinstance(obj,dict):
        for key,value in obj.items():
            if key == '$path':
                src = P(value)
                sources.extend(src.glob('*.luau') if src.is_dir() else [src] if src.suffix=='.luau' else [])
            else:
                paths(value)


paths(json.loads(P(project).read_text()))
assert sorted(f.read_text() for f in sources) == sorted(src for _,src in xml.values() if src)
assert sum(k=='Script' for k,s in xml.values()) == sum(k=='LocalScript' for k,s in xml.values()) == 1
print('PASS',len(xml),'binary/XML instances;',len(poses),'station transforms;',len(sources),'matching sources')
print(run('python3','scripts/package_v023.py').strip())
print(run('python3','scripts/package_v023.py','--check').strip())
print('BLOCKED: Roblox Studio F5, real multiplayer clients, audio output, device frame time and published services.')
