"""Verify the Apex Studio package without treating Luau service doubles as Studio."""
from pathlib import Path as P
import json
import math
import subprocess as sp
import tempfile
import xml.etree.ElementTree as ET


def run(*args):
    return sp.check_output(list(map(str, args)), text=True)


def tool(k):
    return P('.tools') / k


files = (sorted(P('apex_s').rglob('*.luau')) + sorted(P('tests').glob('apex_s*.luau'))
         + sorted(P('scripts').glob('apex_s*.luau')))
run(tool('stylua'), '--check', '--syntax', 'Luau', *files)
run(tool('luau-analyze'), *files)
for src in files:
    sp.run([tool('luau-compile'), src], check=True, stdout=sp.DEVNULL)
print('PASS format, analysis, bytecode compilation for', len(files), 'Luau files')
print(run(tool('luau'), 'tests/apex_s.luau'), end='')
for k in ('cabin','geometry','runtime'):
    print(run('python3', 'scripts/apex_s_' + k + '.py','--check'),end='')
import csv
replay=run(tool('luau'),'-O2','tests/apex_s_laps.luau')
assert replay==P('evidence/apex-s.csv').read_text()
rows=list(csv.DictReader(replay.splitlines()))
assert len({(r['route'],r['hull'],r['inputs']) for r in rows})==36
for r in rows:
    assert 120<float(r['seconds'])<240 and (r["inputs"]=="mixed" or int(r["contact_ticks"])==0) and int(r['gates'])==72
    assert (int(r['boosts'])>0 and int(r['bonus_ticks'])>0)==(r['inputs']=='mixed')
assert sum(int(r['contact_ticks'])>0 for r in rows)==8
print("PASS 36 complete races, 108 laps, 2592 gates. No resets, no basic contacts, 8 mixed runs touched rails")
stem = 'build/GalacticRacing-ApexS.'
project = 'apex_s.project.json'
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
g = json.loads(P('apex_s/editor/Cabin.model.json').read_text())['Children']
assert len(poses) == len(g) < 350
assert sum(kind=="SurfaceGui" for kind,_ in xml.values()) == 3
assert sum(kind=="PointLight" for kind,_ in xml.values()) == 2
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
print('BLOCKED: Roblox Studio F5, real multiplayer clients, audio output, device frame time and published services.')
