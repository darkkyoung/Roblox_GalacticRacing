"""Execute the actual visual pool using value/container doubles; no GPU claim."""
from pathlib import Path
import tempfile,subprocess
pre="""
local V={};V.__index=V;function V.new(x,y,z)return setmetatable({X=x,Y=y,Z=z},V)end
V.__add=function(a,b)return V.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
local Vector3=V;local CFrame={lookAt=function(a,b)return {a,b}end}
local function seq(...)return {...}end;local NumberSequence={new=seq};local NumberSequenceKeypoint=NumberSequence;local ColorSequence=NumberSequence;local Color3={fromRGB=seq}
local workspace={};local Enum={Material={Neon=1}};local made={};local Instance={new=function(k)local o={kind=k,Destroy=function(s)s.dead=true end};table.insert(made,o);return o end}
local function mod()
"""
tail="""
end
local f=mod().new();local root={PrimaryPart={}};f.mount(root,{1,3});local n=#made
local lengths={}
for j,v in ipairs({.23,.79,1})do f.jet(root,v,j==3,false)
 for _,o in ipairs(made)do if o.kind=="Beam" then assert(o.Enabled);lengths[j]=o.Attachment1.Position.Z-o.Attachment0.Position.Z end end
end
assert(lengths[1]<lengths[2] and lengths[2]<lengths[3])
local function count(k,fn)local n=0;for _,o in ipairs(made)do if o.kind==k and fn(o)then n+=1 end end;return n end
f.jet(root,1,true,true);assert(count("Beam",function(o)return o.Enabled end)==2)
local q={x=0,z=0,speed=200,vx=200,vz=0};for i=1,180 do q.x+=200/60;f.ground(1/60,q,1,function(x,z)return x*.02+z*.03 end,"Fjord",false)end
assert(n==#made and count("Part",function(o)return o.Transparency<1 end)>=10)
for _,o in ipairs(made)do if o.kind=="Part" and o.Transparency<1 then local v=o.CFrame[1];assert(math.abs(v.Y-(v.X*.02+v.Z*.03+.32))<1e-6 and math.abs(v.Z)>=5)end end
f.ground(1/60,q,.3,function()return 0 end,"Metro",true);assert(count("Part",function(o)return o.Transparency<1 end)<=6)
f.reset();assert(count("Part",function(o)return o.Transparency<1 end)==0 and count("Beam",function(o)return o.Enabled end)==0)
f.release(root);f.releaseAll();f.destroy();assert(made[1].dead)
print("FX object adapter: cruise/pulse/thrust lengths, six/16 ground pool, off/low/reset/dispose, slope alignment and zero new Instances per frame PASS")
"""
with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir='scripts') as f:
 f.write(pre+Path('expanse/client/Flux.luau').read_text()+tail);f.flush();subprocess.run(['.tools/luau',f.name],check=True)
