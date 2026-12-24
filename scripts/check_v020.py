"""Verify the v0.20 Studio package without treating Luau service doubles as Studio."""
from pathlib import Path as P
import csv
import json
import math
import subprocess as sp
import tempfile
import xml.etree.ElementTree as ET


def run(*args):
    return sp.check_output(list(map(str, args)), text=True)


def tool(k):
    return P('.tools') / k


files = (sorted(P('v020').rglob('*.luau')) + sorted(P('tests').glob('v020_*.luau'))
         + sorted(P('scripts').glob('v020_*.luau')))
run(tool('stylua'), '--check', '--syntax', 'Luau', *files)
run(tool('luau-analyze'), *files)
for src in files:
    sp.run([tool('luau-compile'), src], check=True, stdout=sp.DEVNULL)
print('PASS format, analysis, bytecode compilation for', len(files), 'Luau files')
for case in ('clearance','server','splits','drift'):
    print(run(tool('luau'), '-O2', 'tests/v020_'+case+'.luau'), end='')
for k in ('geometry','runtime'):
    print(run('python3', 'scripts/v020_' + k + '.py'),end='')
before=run(tool('luau'),'-O2','tests/v020_regression.luau')
old=list(csv.DictReader(P('evidence/v0.18-laps.csv').read_text().splitlines()))
new=list(csv.DictReader(before.splitlines()))
assert len(old)==len(new)==54
assert [r for r in old if r['inputs']=='main']==[r for r in new if r['inputs']=='main']
assert all(int(r['gates'])==72 and int(r['wrecks'])==0 for r in new)
assert before==P('evidence/v0.20-regression.csv').read_text()
print('PASS 54 prior-course races; no-drift main rows identical to v0.18; contacts:',sum(int(r['contact_ticks']) for r in new))
replay=run(tool('luau'),'-O2','tests/v020_laps.luau')
assert replay==P('evidence/v0.20-laps.csv').read_text()
rows=list(csv.DictReader(replay.splitlines()))
old=list(csv.DictReader(P('evidence/v0.19-laps.csv').read_text().splitlines()))
assert [r for r in old if r['inputs']=='main']==[r for r in rows if r['inputs']=='main']
print('PASS Saffron no-drift main rows identical to v0.19')
assert len(rows)==len({(r['hull'],r['inputs']) for r in rows})==24
for r in rows:
    assert 110<float(r['seconds'])<240 and int(r['contact_ticks'])==0 and int(r['gates'])==72
    assert int(r['wrecks'])==0 and r['route']=='Saffron'
    assert int(r['shortcuts'])==(3 if r['inputs'] in ('attack','all') else 0)
    assert int(r['manual'])==(0 if r['inputs']=='main' else 3)
    assert int(r['A'])==(3 if r['inputs']=='all' else 0)
assert sum(int(r['B']) for r in rows)>5
for c,a in zip(rows[1::4],rows[2::4]):
    gain=float(c['branchWindow'])-float(a['branchWindow'])
    print(c['hull'],'same boost, launch window savings', round(gain,3))
    assert gain>3
print('PASS Saffron 24 races, 72 laps, 1728 gates')
stem = 'build/GalacticRacing-v0.20.'
project = 'v020.project.json'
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
g = json.loads(P('v018/editor/Hangar.model.json').read_text())['Children']
assert 'v0.20' in props['StarterPlayer.StarterPlayerScripts.ApexClient.Console']['Source'].text
assert len(poses)==len(g)==773
shell=[v for n,v in poses.items() if n.startswith("Galaxy")]
assert len(shell)==112 and min(v[1] for v in shell)<7 and max(v[1] for v in shell)>60.8
for x,y,z,*matrix in shell:
    v=(x-16000,y,z+107)
    assert abs(math.hypot(*v)-61.16)<.002
    assert math.dist(v,[-61.16*matrix[i] for i in (2,5,8)])<.002
print('PASS 112 inward-facing panels tangent to a hemisphere of radius 61, from deck to zenith')
assert sum(kind=="SurfaceGui" for kind,_ in xml.values()) == 11
assert sum(kind=="PointLight" for kind,_ in xml.values()) == 6
for o in g:
    assert all(math.isclose(a,b,abs_tol=.002) for a,b in
               zip(poses[o['Name']],o['Properties']['CFrame'])), o['Name']
assert props['StarterGui.FlightDeckHUD']['ResetOnSpawn'].text == 'false'
assert xml['Workspace.FlightDeck.Arrival'][0] == 'SpawnLocation'
assert {k.split('.')[-1] for k,v in xml.items() if v[0]=='ProximityPrompt'} == {
    'Play','Garage'}
assert not any(k.startswith('Workspace.ApexRoute') or v[0]=='Humanoid' for k,v in xml.items())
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
print(run('python3','scripts/package_v020.py','--check').strip())
print('BLOCKED: Roblox Studio F5, real multiplayer clients, audio output, device frame time and published services.')
