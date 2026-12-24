"""Phase 4 isolated candidate. Run from repository root after the frozen baselines."""
from pathlib import Path as P
import subprocess as sp,json,xml.etree.ElementTree as E,math,tempfile
def run(*args):return sp.check_output(list(map(str,args)),text=True)
def tool(k):return P('.tools')/k
src=sorted(P('deck').rglob('*.luau'))+[P('tests/deck_rooms.luau')]
run(tool('stylua'),'--check','--syntax','Luau',*src)
run(tool('luau-analyze'),*src)
for f in src:sp.run([tool('luau-compile'),f],check=True,stdout=sp.DEVNULL)
print('PASS formatting, analysis and compilation:',len(src),'new Luau files')
print(run(tool('luau'),'tests/deck_rooms.luau')+run('python3','scripts/deck_handlers.py')+run('python3','scripts/deck_ui.py'),end='')
stem='build/GalacticRacing-FlightDeck.';project='deck.project.json'
for ext in ['rbxl','rbxlx']:print(run(tool('rojo'),'build',project,'-o',stem+ext).strip())
print(run(tool('rojo'),'build','deck-hangar.project.json','-o','deck/editor/FlightDeck.rbxmx').strip())
xml={};poses={};props={}
def walk(n,path=''):
 for node in n.findall('Item'):
  p={k.get('name'):k for k in node.find('Properties')};name=p['Name'].text;k='.'.join(filter(None,(path,name)));assert k not in xml
  typ=node.get('class');xml[k]=(typ,p['Source'].text if 'Source' in p else None);props[k]=p
  if typ in ('Part','WedgePart','SpawnLocation'):
   assert 'Position' not in p and len(p['CFrame'])==12;poses[name]=[float(v.text) for v in p['CFrame']]
  walk(node,k)
walk(E.parse(stem+'rbxlx').getroot())
g=json.loads(P('deck/editor/FlightDeck.model.json').read_text())['Children']
assert len(poses)==len(g) and all(all(math.isclose(a,b,abs_tol=.0006) for a,b in zip(poses[o['Name']],o['Properties']['CFrame'])) for o in g)
assert props['StarterGui.FlightDeckHUD']['ResetOnSpawn'].text=='false'
assert (xml['Workspace.FlightDeck.Arrival'][0],xml['Workspace.FlightDeck.GarageConsole.Garage'][0],xml['Workspace.FlightDeck.PlayConsole.Play'][0])==('SpawnLocation','ProximityPrompt','ProximityPrompt')
assert not any(k.startswith('Workspace.GR_ActiveRoute') or v[0]=='Humanoid' for k,v in xml.items())
kit=E.parse('deck/editor/FlightDeck.rbxmx').find('Item')
assert kit.get('class')=='Model' and len(kit.findall('.//Item'))==sum(k.startswith('Workspace.FlightDeck.') for k in xml)
with tempfile.TemporaryDirectory(dir='build') as tmp:
 f=P(tmp)/'manifest.json';run(tool('rbxmk'),'run','scripts/readplace.lua',stem+'rbxl',f)
 assert {r['path']:(r['kind'],r.get('source')) for r in json.loads(f.read_text())}==xml
sources=[]
def paths(o):
 if isinstance(o,dict):
  for k,v in o.items():
   if k=='$path':
    p=P(v);sources.extend(p.glob('*.luau') if p.is_dir() else [p] if p.suffix=='.luau' else [])
   else:paths(v)
paths(json.loads(P(project).read_text()))
assert sorted(f.read_text() for f in sources)==sorted(src for _,src in xml.values() if src)
assert sum(k=='Script' for k,s in xml.values())==sum(k=='LocalScript' for k,s in xml.values())==1
print('PASS',len(xml),'binary/XML instances;',len(poses),'serialized hub transforms;',len(sources),'matching sources; reusable script-free hangar kit')
print('BLOCKED: Roblox Studio F5, 2/4/6/8 real clients, avatar movement/visibility, real audio, frame time, published services.')

# Keep the existing draft PR's validation chain, including the immutable Flight Deck checks.
sp.run(['python3', 'scripts/check_zenith.py'], check=True)
sp.run(['sha256sum', '-c', 'evidence/zenith-sha256.txt'], check=True)
sp.run(['git', 'diff', '--exit-code', '--', 'evidence/zenith-racing.csv'], check=True)

# Zenith Plaza is a separately packaged Studio candidate.
sp.run(['python3', 'scripts/check_plaza.py'], check=True)
sp.run(['sha256sum', '-c', 'evidence/plaza-sha256.txt'], check=True)
sp.run(['git', 'diff', '--exit-code', '--', 'evidence/plaza-racing.csv'], check=True)

# The Airframes art build shares the Plaza driving and race modules.
sp.run(['python3', 'scripts/check_airframes.py'], check=True)
sp.run(['sha256sum', '-c', 'evidence/airframes-sha256.txt'], check=True)

# Apex keeps its own race and model checks, without rewriting the earlier candidates.
sp.run(['python3', 'scripts/check_apex.py'], check=True)
sp.run(['sha256sum', '-c', 'evidence/apex-sha256.txt'], check=True)

# Narrow-road edition runs independently and retains the original Apex reference.
sp.run(['python3', 'scripts/check_apex_s.py'], check=True)
sp.run(['sha256sum', '-c', 'evidence/apex-s-sha256.txt'], check=True)

# Run the independent OVERDRIVE gate after all earlier playtests.
sp.run(['python3', 'scripts/check_overdrive.py'], check=True)
sp.run(['sha256sum', '-c', 'evidence/overdrive-sha256.txt'], check=True)

# Verify the versioned candidate and its portable Studio bundle on every run.
sp.run(['python3', 'scripts/check_v015.py'], check=True)
sp.run(['sha256sum', '-c', 'evidence/v0.15-sha256.txt'], check=True)

# HYBRID includes its own route, controls, asset and prior-generation parity checks.
sp.run(['python3', 'scripts/check_v016.py'], check=True)
sp.run(['sha256sum', '-c', 'evidence/v0.16-sha256.txt'], check=True)

# DYNAMIC + TACTICAL combines both systems in a single portable build.
sp.run(['python3', 'scripts/check_v018.py'], check=True)
sp.run(['sha256sum', '-c', 'evidence/v0.18-sha256.txt'], check=True)

sp.run(['python3', 'scripts/check_v019.py'], check=True)
