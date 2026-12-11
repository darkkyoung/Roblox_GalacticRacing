"""Draw from real course samples + telemetry, not a screenshot."""
import csv, subprocess as sp
from pathlib import Path
def render(env):
    pts=[];gates=[]
    for l in sp.check_output(['luau','tests/layout.luau'],text=True,env=env).splitlines():
        tag,*v=l.split(); (pts if tag=='P' else gates).append(list(map(float,v)))
    # -Z is page up. Real telemetry positions sampled once per simulated second.
    def xy(x,z):return (320+x,54+z)
    def path(v):return ' '.join('%.2f,%.2f'%xy(x,z) for x,z in v)
    out=['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 670 385"><title>Kestrel test circuit: planned gates and measured positions</title><rect width="670" height="385" fill="#15202b"/>']
    for i,a in enumerate(pts):
        b=pts[(i+1)%len(pts)]
        poly=[a[3:5],a[5:7],b[5:7],b[3:5]]
        col='#527779' if (a[2]+b[2])/2>11 else '#414f62'
        out.append(f'<polygon points="{path(poly)}" fill="{col}"/>')
    rows=list(csv.DictReader(Path('evidence/session.csv').open()))
    series=[(float(r['x']),float(r['z'])) for r in rows if r['trial']=='loop' and r['lap']=='1' and r['phase']=='Racing']
    for x,z in series:
        a,b=xy(x,z);out.append(f'<circle cx="{a:.2f}" cy="{b:.2f}" r="2.2" fill="#f5d58a"/>')
    for i,x,z in gates:
        a,b=xy(x,z);lab='FINISH / START →' if i==8 else '%02d'%i
        out.append(f'<circle cx="{a:.2f}" cy="{b:.2f}" r="3" fill="#a3ead3"/><text x="{a:.2f}" y="{b-8:.2f}" fill="#d5f6ec" font-family="sans-serif" font-size="12">{lab}</text>')
    out.append('<text x="28" y="25" fill="#e1f0ef" font-family="sans-serif" font-size="15">KESTREL / TEST LOOP 01</text><text x="28" y="366" fill="#b9cccf" font-family="sans-serif" font-size="13">Gold dots: lap 1 at 1 s intervals   ·   Green road: elevated section   ·   Units: studs</text></svg>')
    Path('evidence/course.svg').write_text('\n'.join(out)+'\n')
