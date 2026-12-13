"""Verify the Airframes Studio package without treating Luau service doubles as Studio."""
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


files = (sorted(P('airframes').rglob('*.luau')) + sorted(P('tests').glob('airframes*.luau'))
         + sorted(P('scripts').glob('airframes*.luau')))
run(tool('stylua'), '--check', '--syntax', 'Luau', *files)
run(tool('luau-analyze'), *files)
for src in files:
    sp.run([tool('luau-compile'), src], check=True, stdout=sp.DEVNULL)
print('PASS format, analysis, bytecode compilation for', len(files), 'Luau files')
print(run(tool('luau'), 'tests/airframes.luau'), end='')
for k in ('station','verify','test','hud'):
    print(run('python3', 'scripts/airframes_' + k + '.py','--check'),end='')
stem = 'build/GalacticRacing-Airframes.'
project = 'airframes.project.json'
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
g = json.loads(P('airframes/editor/FlightDeck.model.json').read_text())['Children']
assert len(poses) == len(g)
for o in g:
    assert all(math.isclose(a,b,abs_tol=.002) for a,b in
               zip(poses[o['Name']],o['Properties']['CFrame'])), o['Name']
assert props['StarterGui.FlightDeckHUD']['ResetOnSpawn'].text == 'false'
assert xml['Workspace.FlightDeck.Arrival'][0] == 'SpawnLocation'
assert {k.split('.')[-1] for k,v in xml.items() if v[0]=='ProximityPrompt'} == {
    'Play', 'Garage', 'Plaza', 'Course_Loop', 'Course_Metro', 'Course_Fjord'}
assert not any(k.startswith('Workspace.GR_ActiveRoute') or v[0]=='Humanoid' for k,v in xml.items())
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

# Use exactly the same race authority, prediction and camera as the reviewed build.
def mapping(project):
    def walk(t,prefix):
        if '$path' in t:
            yield prefix,t['$path']
        for k,item in t.items():
            if isinstance(item,dict):
                yield from walk(item,prefix+'.'+k)
    return dict(walk(json.loads(P(project).read_text())['tree'],''))
old=mapping('plaza.project.json')
new=mapping('airframes.project.json')
assert {k.split('.')[-1] for k in old.keys()|new.keys() if old.get(k)!=new.get(k)}=={'FlightDeck','Flight','HullView','Shipyard'}
print('PASS Plaza controller, collision, lobby commands, camera, server and track modules unchanged')
