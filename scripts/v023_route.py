"""Author a closed racing line with a straight spring crossing and a series of hairpins."""
from pathlib import Path
import subprocess, os
os.environ["OPENBLAS_NUM_THREADS"]="1"
import numpy as np
from scipy.optimize import minimize
from scipy.ndimage import spline_filter1d
from scipy.integrate import cumulative_trapezoid

s=np.arange(8401)
centers=[400,890,2010,2560,3210,3890,4380,5010,5890,6480,7340,7980]
widths=[390,485,365,606,475,584,410,824,622,390,665,315]
bends=np.array([.44,-.89,.82,2.08,-1.33,1.79,.72,-1.63,2.75,-.61,2.75,-.55])
u=np.clip((s[:,None]-centers)/widths+.5,0,1)
basis=u*u*(3-2*u)
def line(x):
 a=basis@x
 return cumulative_trapezoid(np.column_stack([np.cos(a),np.sin(a)]),axis=0,initial=0)
def close(x):
 return [x.sum()-2*np.pi,*line(x)[-1]/1000]
x=minimize(lambda a:np.sum(((a-bends)*[1,1,1,1.8,1,1,1,1.4,1,1,1.4,1])**2),bends,constraints={'type':'eq','fun':close},bounds=[(-w*.00355,w*.00355) for w in widths],tol=1e-12).x
xy=line(x)
assert max(np.abs(close(x)))<1e-6
xy-=.5*(xy.max(0)+xy.min(0))
print(x.round(2),np.round(x*1.5/widths,4))
print(xy[::400].round().astype(int))
# The river is at a fixed elevation. Quintic transitions meet without an abrupt pitch change.
stations=[0,580,1230,1780,2470,3180,3890,4490,5210,5720,6450,6850,7500,8100,8400]
levels=[181,203,144,144,198,235,181,204,156,189,216,239,160,181,181]
y=np.zeros(len(s))
for a,b,l,h in zip(stations,stations[1:],levels,levels[1:]):
 v=np.linspace(0,1,b-a+1)
 y[a:b+1]=l+(h-l)*v**3*(10+v*(-15+6*v))
pts=np.column_stack([xy,(y-120)*5.4])[:-1:35]
nodes=spline_filter1d(pts,order=3,axis=0,mode='grid-wrap')
src=Path('v021/shared/Circuit.luau').read_text()
src=src[:src.index('nodes = {')]+ 'nodes = {\n'+''.join('  {%.7f,%.7f,%.7f},\n'%tuple(row) for row in nodes)+src[src.index('\n\t},\n}\nC.routes[4]'):]
src=src.replace('황금 균열','적풍 협곡').replace('Saffron','Redwash').replace('40 stud Redwash','35 stud Redwash').replace('오른쪽 암석 틈새 · 왼쪽 폐수로 · 왼쪽 금빛 도약로','여울 · 송곳바위 · 폐광 · 낙조 절벽').replace('암석 틈새','송곳바위 틈새').replace('폐수로','폐광 갱도')
a=src.index('{ 0, "Highway" }',src.index('{ 10740, "Plain" }'))
src=src[:a]+'''{0,"Highway"},{285,"Rift"},{1080,"Plain"},{1910,"Rift"},{3080,"Plain"},{3420,"Rift"},{3930,"Tunnel"},{4260,"Rift"},{5490,"Plain"},{6110,"Rift"},{6560,"Plain"},{6830,"Rift"},{7980,"Highway"},'''+src[src.index('\n\t\t},',a):]
a=src.index('{ 0, 100 }',src.index('{ length - 90, 70 }'))
src=src[:a]+'''{0,86},{243,78},{600,48},{950,58},{1210,94},{1500,94},{1750,94},{1950,61},{2200,60},{2590,49},{2780,43},{3120,93},{3340,104},{3660,53},{4020,57},{4330,73},{4510,62},{4790,53},{5200,43},{5550,70},{5800,102},{6080,93},{6390,54},{6580,86},{6810,66},{7180,56},{7430,43},{7720,56},{7980,78},{8400,86},'''+src[src.index('\n\t\t},',a):]
src=src.replace('return if d % length < 2200 or d % length >= 5550 then terrain.Salt else terrain.Sand','return terrain.Sand')
src=src.replace('{ 675, -1 }, { 1550, 1 }, { 3500, -1 }, { 3970, 1 }, { 5930, -1 }, { 6270, 1 }','{ 553, -1 }, { 1855, 1 }, { 3230, -1 }, { 4090, 1 }, { 5704, -1 }, { 6350, 1 }')
src=src.replace('{ 1460, -1 },','{ 1330, -1 },').replace('{ 1670, 1 },','{ 1750, 1 },')
src=src.replace('{ 1640, -6 }','{ 1650, -4 }').replace('{ 1630, 0 }','{ 1600, 0 }').replace('{ 3370, 0 }','{ 3440, 0 }')
src=src.replace("if u < 0.28 or u > 0.65 then","if u < 0.28 or u > 0.58 then").replace("math.sin(math.pi * u) * 0.62","math.sin(math.pi * u) * 1.15")
src=src.replace("local d = dist(p.t)","for _=1,8 do p=project(p.t,X,Z) end\n local d = dist(p.t)")
src=src.replace('local nodes = spec.nodes','local nodes: {{number}} = spec.nodes').replace('local knots, total = {}, 0','local knots: {[number]: {x:number,y:number,z:number,m:number}} = {}\n local total=0').replace('local function point(f)','local function point(f: number): (number,number,number)').replace('function C.get(id)','function C.get(id: number)')
out=Path('v023/shared/Circuit.luau')
out.write_text(src)
for _ in range(2):
    subprocess.run(['.tools/stylua','--syntax','Luau',str(out)],check=True)
