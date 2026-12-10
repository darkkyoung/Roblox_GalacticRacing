"""Run from repository root. No Studio, network or final owner assets involved."""
from pathlib import Path
import subprocess as sp, tempfile, json, hashlib, os, xml.etree.ElementTree as ET
p=Path
env=dict(os.environ, PATH=str(p('.tools').resolve())+os.pathsep+os.environ['PATH'])
def run(*cmd, capture=False, quiet=False):
    print('$',*map(str,cmd),flush=True)
    return sp.run([str(v) for v in cmd], check=True, env=env,text=True,
                  stdout=sp.PIPE if capture else (sp.DEVNULL if quiet else None)).stdout
def sha(b): return hashlib.sha256(b).hexdigest()
p('build').mkdir(exist_ok=True);p('evidence').mkdir(exist_ok=True)
for spec in json.loads(p('tools.lock.json').read_text()):
    for n,h in spec['files'].items(): assert sha((p('.tools')/n).read_bytes())==h,n
    print('PIN VERIFIED',spec['version'],flush=True)
run('stylua','--check','--syntax','Luau','src','tests')
sources=sorted(p('src').rglob('*.luau'))
run('luau-analyze',*sources)
for f in [*sources,*sorted(p('tests').rglob('*.luau'))]:run('luau-compile',f,quiet=True)
out=run('luau','tests/bench.luau',capture=True)
assert '17 pure test groups passed' in out
p('evidence/handling.csv').write_text('pattern,t_sec,speed_stud_s,steer,yaw_rad,yaw_rate_rad_s,slip_rad,charge,drift,boost,collision,air\n'+'\n'.join(l[4:] for l in out.splitlines() if l.startswith('CSV,'))+'\n')
p('evidence/session.csv').write_text('trial,tick,x,y,z,speed_stud_s,steer,yaw_rad,yaw_rate_rad_s,slip_rad,charge,drift,boost,hits,resets,air,phase,clock,lap,next_gate\n'+'\n'.join(l[6:] for l in out.splitlines() if l.startswith('TRACE,'))+'\n')
from course_plot import render
render(env)
for line in out.splitlines():
    if not line.startswith(('TRACE,','CSV,')): print(line,flush=True)
run("luau","tests/wall_rules.luau")
from compare import compare
compare()
for f in ('default','sandbox'):
    tree=json.loads(p(f+'.project.json').read_text())['tree']
    assert {k for k in tree if not k.startswith('$')}=={'ServerScriptService','ReplicatedStorage','StarterPlayer'}
    def visit(t):
        if '$className' in t and t['$className']!='BoolValue': assert t.get('$ignoreUnknownInstances') is True
        if '$path' in t: assert t['$path'] in ('src/shared','src/server','src/client')
        for k,v in t.items():
            if not k.startswith('$'):visit(v)
    visit(tree)
    print('PASS ownership boundaries:',f,flush=True)
def manifest(path):
    rows={}
    def walk(node,parent):
        for v in node.findall('Item'):
            props={e.attrib['name']:e.text for e in v.find('Properties')}
            n=parent+('.' if parent else '')+props['Name'];kind=v.attrib['class'];rows[n]=(kind,props.get('Source'),props.get('Value'))
            walk(v,n)
    walk(ET.parse(path).getroot(),'');return rows
with tempfile.TemporaryDirectory(dir='build') as tmp:
    tmp=p(tmp)
    run('rojo','build','default.project.json','-o',tmp/'managed.rbxlx')
    assert not any(k.endswith('.EnableTest') for k in manifest(tmp/'managed.rbxlx'))
    for ext in ('rbxl','rbxlx'):run('rojo','build','sandbox.project.json','-o','build/GalacticRacing-P1A.'+ext)
    run('rbxmk','run','scripts/readplace.lua','build/GalacticRacing-P1A.rbxl',tmp/'binary.json')
    actual=manifest('build/GalacticRacing-P1A.rbxlx')
    binary=json.loads((tmp/'binary.json').read_text())
    for row in binary:
        k=row['path'];kind,source,value=actual[k];assert kind==row['kind']
        if source is not None: assert row['source']==source,k
        if kind=='BoolValue': assert row['value'] is True and value=='true'
    assert len(binary)==len(actual)
    assert sorted(v[1] for v in actual.values() if v[1] is not None)==sorted(q.read_text() for q in sources)
    assert sorted(v[0] for v in actual.values() if v[0] in ('LocalScript','Script'))==['LocalScript','Script']
    assert sum(k.endswith('.EnableTest') for k in actual)==2
    print('PASS RBXL independent decode == RBXLX: paths/classes, both test switches, all',len(sources),'exact program sources; one server and one client.')
print('BLOCKED Roblox Studio F5, real input/camera/HUD, live Rojo sentinel. NOT TESTED original numeric parity or real FPS. Owner handling approval PENDING.')
