"""Run after the unchanged historical gates. Real Luau core, Rojo and binary decoder; no Studio."""
import io,json,math,struct,subprocess as sp,tempfile,wave,zipfile
import xml.etree.ElementTree as E
from pathlib import Path as P
def run(*args):return sp.check_output(list(map(str,args)),text=True)
def tool(s):return P('.tools')/s
files=sorted(P('passage').rglob('*.luau'))+sorted(P('scripts').glob('passage*.luau'))+sorted(P('tests').glob('passage*.luau'))
run(tool('stylua'),'--check','--syntax','Luau',*files);run(tool('luau-analyze'),*files)
for f in files:sp.run([tool('luau-compile'),f],stdout=sp.DEVNULL,check=True)
print('Format, analysis and compile:',len(files),'Luau files')
log=''
for name in ('passage_before','passage_rooms','passage_scene','passage_audio'):
 log+=run('python3','scripts/'+name+'.py')
for name in ('passage_lease','passages'):
 log+=run(tool('luau'),'tests/'+name+'.luau')
print(log);P('evidence/passage-checks.txt').write_text(log)
project='passage.project.json';stem='build/GalacticRacing-GrandTour-3A.'
for ext in ['rbxl','rbxlx']:print(run(tool('rojo'),'build',project,'-o',stem+ext).strip())
xml={};poses={}
def walk(n,path=''):
 for node in n.findall('Item'):
  p={k.get('name'):k for k in node.find('Properties')};name=p['Name'].text;k='.'.join(filter(None,(path,name)));assert k not in xml
  typ=node.get('class');xml[k]=(typ,p['Source'].text if 'Source' in p else None)
  if typ in ('Part','WedgePart','SpawnLocation'):
   assert 'Position' not in p and len(p['CFrame'])==12;poses[name]=list(map(lambda v:float(v.text),p['CFrame']))
  walk(node,k)
walk(E.parse(stem+'rbxlx').getroot())
g=json.loads(P('expanse/editor/TourGarage.model.json').read_text())['Children']
assert len(poses)==len(g) and all(all(math.isclose(a,b,abs_tol=.0006) for a,b in zip(poses[o['Name']],o['Properties']['CFrame'])) for o in g)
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
print(len(xml),'matching binary/XML instances,',len(poses),'authored CFrames,',len(sources),'matching sources')
for key in ['Loop','Metro','Fjord']:
 with zipfile.ZipFile('passage/art/'+key+'/Import.zip')as z:
  assert not z.testzip() and len(z.namelist())==9
  for file in z.namelist():
   if not file.endswith('.glb'):continue
   b=z.read(file);magic,version,size,n,tag=struct.unpack_from('<5I',b);assert version==2 and size==len(b) and magic==0x46546c67 and tag==0x4e4f534a
   a=json.loads(b[20:20+n]);assert all('uri' not in bb for bb in a['buffers'])
   assert all({'NORMAL','POSITION','TEXCOORD_0'}<=set(p['attributes']) for m in a['meshes'] for p in m['primitives'])
   if file==key+'.glb':
    assert {'Pavement','Structures','Markings','MeridianField'}<={v['name'] for v in a['nodes']}
    count=sum(a['accessors'][p['indices']]['count']//3 for m in a['meshes'] for p in m['primitives']);print(key,'editable venue:',count,'triangles')
with zipfile.ZipFile('passage/audio/Passage-Stems.zip')as z:
 assert len(z.namelist())==15 and not z.testzip()
 for n in z.namelist():
  with wave.open(io.BytesIO(z.read(n))) as w:
   assert (w.getsampwidth(),w.getframerate(),w.getnchannels())==(2,24000,1) and w.getnframes()>=2400
print('Studio F5/clients/real audio and Roblox GPU performance: BLOCKED')
