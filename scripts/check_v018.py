"""Verify the v0.18 Studio package without treating Luau service doubles as Studio."""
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


files = (sorted(P('v018').rglob('*.luau')) + sorted(P('tests').glob('v018_*.luau'))
         + sorted(P('scripts').glob('v018_*.luau')))
run(tool('stylua'), '--check', '--syntax', 'Luau', *files)
run(tool('luau-analyze'), *files)
for src in files:
    sp.run([tool('luau-compile'), src], check=True, stdout=sp.DEVNULL)
print('PASS format, analysis, bytecode compilation for', len(files), 'Luau files')
for case in ('routes','clearance','pilot','server','splits'):
    print(run(tool('luau'), '-O2', 'tests/v018_'+case+'.luau'), end='')
for k in ('hangar','geometry','runtime'):
    print(run('python3', 'scripts/v018_' + k + '.py','--check'),end='')
replay=run(tool('luau'),'-O2','tests/v018_laps.luau')
assert replay==P('evidence/v0.18-laps.csv').read_text()
rows=list(csv.DictReader(replay.splitlines()))
assert len(rows)==len({(r['route'],r['hull'],r['inputs']) for r in rows})==54
for r in rows:
    attack=r['inputs']=='attack'
    assert 110<float(r['seconds'])<240 and int(r['contact_ticks'])==0 and int(r['gates'])==72
    assert int(r['wrecks'])==0 and int(r['pads'])>=30
    assert int(r['landings'])==(9 if attack and r['route']!='Metro' else 6)
    assert int(r['shortcuts'])==(3 if attack else 0)
    assert int(r['manual'])==(0 if r['inputs']=='main' else 3)
for a,b in zip(rows[1::3],rows[2::3]):
    assert a['route']==b['route'] and a['hull']==b['hull']
    assert a['inputs']=='control' and b['inputs']=='attack'
    assert float(a['seconds'])>float(b['seconds'])
    gain=float(a['branchWindow'])-float(b['branchWindow'])
    assert gain>{'Copper':2.5,'Metro':5.5,'Fjord':6.5}[a['route']]
    if a['hull']=='Sable': print(a['route'], 'equal boost Sable seconds per split saved', round(gain,3))
print("PASS 54 complete races, 162 laps, 3888 gates, 360 landings incl. 54 shortcuts")
stem = 'build/GalacticRacing-v0.18.'
project = 'v018.project.json'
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
assert 'v0.18' in props['StarterPlayer.StarterPlayerScripts.ApexClient.Console']['Source'].text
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
print(run('python3','scripts/package_v018.py','--check').strip())
print('BLOCKED: Roblox Studio F5, real multiplayer clients, audio output, device frame time and published services.')
