"""Verify the Plaza Studio package without treating Luau service doubles as Studio."""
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


files = (sorted(P('plaza').rglob('*.luau')) + sorted(P('tests').glob('plaza*.luau'))
         + sorted(P('scripts').glob('plaza*.luau')))
run(tool('stylua'), '--check', '--syntax', 'Luau', *files)
run(tool('luau-analyze'), *files)
for src in files:
    sp.run([tool('luau-compile'), src], check=True, stdout=sp.DEVNULL)
print('PASS format, analysis, bytecode compilation for', len(files), 'Luau files')
assert run(tool('luau'), 'scripts/zenith_chart.luau') == P('zenith/shared/Preview.luau').read_text()
print('PASS course cards use the same sample paths as the server')
print(run('python3', 'scripts/plaza_station.py', '--check'), end='')
for k in ('handlers', 'ui', 'hud', 'scene'):
    print(run('python3', 'scripts/plaza_' + k + '.py'), end='')
for k in ('optics','feedback','racing'):
    log = run(tool('luau'), 'tests/plaza_' + k + '.luau')
    print(log, end='')
    if k == 'racing':
        rows = [v[5:] for v in log.splitlines() if v.startswith('RACE,')]
        assert len(rows) == 54 and sum(int(r.split(',')[4]) for r in rows) == 756
        sample = 'course,hull,path,seconds,sectors,hits,resets,dives,air_seconds,peak_clearance_studs,phase\n'
        P('evidence/plaza-racing.csv').write_text(sample + '\n'.join(rows) + '\n')

stem = 'build/GalacticRacing-Plaza.'
project = 'plaza.project.json'
for ext in ('rbxl', 'rbxlx'):
    print(run(tool('rojo'), 'build', project, '-o', stem+ext).strip())
kit_file = 'plaza/editor/FlightDeck.rbxmx'
print(run(tool('rojo'), 'build', 'plaza-hangar.project.json', '-o', kit_file).strip())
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
g = json.loads(P('plaza/editor/FlightDeck.model.json').read_text())['Children']
assert len(poses) == len(g)
for o in g:
    assert all(math.isclose(a,b,abs_tol=.002) for a,b in
               zip(poses[o['Name']],o['Properties']['CFrame'])), o['Name']
assert props['StarterGui.FlightDeckHUD']['ResetOnSpawn'].text == 'false'
assert xml['Workspace.FlightDeck.Arrival'][0] == 'SpawnLocation'
assert {k.split('.')[-1] for k,v in xml.items() if v[0]=='ProximityPrompt'} == {
    'Play', 'Garage', 'Plaza', 'Course_Loop', 'Course_Metro', 'Course_Fjord'}
assert not any(k.startswith('Workspace.GR_ActiveRoute') or v[0]=='Humanoid' for k,v in xml.items())
kit = ET.parse(kit_file).find('Item')
assert kit.get('class')=='Model' and len(kit.findall('.//Item')) == sum(k.startswith('Workspace.FlightDeck.') for k in xml)
assert not any('Script' in v.get('class') for v in kit.iter('Item'))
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
