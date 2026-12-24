"""Verify the v0.15 Studio package without treating Luau service doubles as Studio."""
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


files = (sorted(P('v015').rglob('*.luau')) + sorted(P('tests').glob('v015_*.luau'))
         + sorted(P('scripts').glob('v015_*.luau')))
run(tool('stylua'), '--check', '--syntax', 'Luau', *files)
run(tool('luau-analyze'), *files)
for src in files:
    sp.run([tool('luau-compile'), src], check=True, stdout=sp.DEVNULL)
print('PASS format, analysis, bytecode compilation for', len(files), 'Luau files')
for case in ('routes','clearance','pilot','server','fx'):
    print(run(tool('luau'), '-O2', 'tests/v015_'+case+'.luau'), end='')
for k in ('hangar','geometry','hud','fx','runtime'):
    print(run('python3', 'scripts/v015_' + k + '.py','--check'),end='')
replay=run(tool('luau'),'-O2','tests/v015_laps.luau')
assert replay==P('evidence/v0.15-laps.csv').read_text()
rows=list(csv.DictReader(replay.splitlines()))
assert len(rows)==len({(r['route'],r['hull'],r['inputs']) for r in rows})==36
for r in rows:
    attack=r['inputs']=='attack'
    assert 120<float(r['seconds'])<240 and int(r['contact_ticks'])==0 and int(r['gates'])==72
    assert int(r['wrecks'])==0 and int(r['pads'])>=30 and int(r['landings'])==(9 if attack else 6)
    assert int(r['shortcuts'])==(3 if attack else 0) and (int(r['manual'])>=3 if attack else int(r['manual'])==0)
assert all(float(a['seconds'])>float(b['seconds']) for a,b in zip(rows[::2],rows[1::2]))
print("PASS 36 complete races, 108 laps, 2592 gates, 270 landings incl. 54 shortcuts")
stem = 'build/GalacticRacing-v0.15.'
project = 'v015.project.json'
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
g = json.loads(P('v015/editor/Hangar.model.json').read_text())['Children']
assert sum(name.startswith('Galaxy') for name in poses)==16
assert 'OrbitalPanorama' not in poses
assert sum(name.startswith('ArcSill') for name in poses)==11
assert 'v0.15' in props['StarterPlayer.StarterPlayerScripts.ApexClient.Console']['Source'].text
assert len(poses) == len(g) == 499
for name,r,cz,count,angle in [('ArcSill',44,-37,11,130),('Galaxy',145,-45,16,156)]:
    edges=[]
    for index in range(count):
        a=next(p['Properties'] for p in g if p['Name']==name+'%02d'%(index+1))
        x,y,z,*matrix=a['CFrame']
        w,h,d=a['Size']
        left=tuple(q+ax*(-w/2)+bz*d/2 for q,ax,bz in zip((x-16000,z),(matrix[0],matrix[6]),(matrix[2],matrix[8])))
        right=tuple(q+ax*(w/2)+bz*d/2 for q,ax,bz in zip((x-16000,z),(matrix[0],matrix[6]),(matrix[2],matrix[8])))
        assert abs(math.hypot(x-16000,z-cz)-d/2-r)<.001
        if edges: assert math.dist(left,edges[-1])<.03
        edges.extend((left,right))
    span=math.degrees(math.atan2(edges[-1][0],cz-edges[-1][1])-math.atan2(edges[0][0],cz-edges[0][1]))
    assert abs(span-angle)<.05
print('PASS bowed glass and 16 sky panels, tangent continuity and angular spans')
assert sum(kind=="SurfaceGui" for kind,_ in xml.values()) == 10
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
print(run('python3','scripts/package_v015.py','--check').strip())
print('BLOCKED: Roblox Studio F5, real multiplayer clients, audio output, device frame time and published services.')
