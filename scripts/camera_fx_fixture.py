"""Execute the actual client FX object lifecycle with small instance/value doubles, not Roblox rendering."""
from pathlib import Path
import subprocess,tempfile
p=Path('expanse/client/SpeedFX.luau')
pre='''
local made={}
local Instance={new=function(kind)
 local obj={ClassName=kind, AbsoluteSize={X=1280,Y=720}}
 function obj:Destroy() self.dead=true end
 table.insert(made,obj);return obj
end}
local NumberSequence={new=function(...)return {...}end};local NumberSequenceKeypoint=NumberSequence
local Color3={fromRGB=function(...) return {...} end}
local Vector2={new=function(...)return {...}end}
local UDim2={fromScale=function(x,y)return {x,y} end,fromOffset=function(x,y)return {x,y} end}
local function loadFx()
'''
test='''
end
local fx=loadFx().new({});assert(#made==41)
local layer=made[1];local a,b={},{}
assert(fx.attach(a) and not fx.attach(a));local post=made[42];assert(post.Parent==a)
for _=1,144 do fx.draw(1/144,3,.79,true,true,false)
 for i=2,21 do local p=made[i];assert(math.max(math.abs(p.Position[1]-.5),math.abs(p.Position[2]-.5))>=.38) end
end
assert(#made==42 and post.Enabled and layer.Visible and post.Size==3)
fx.draw(1/60,3,.79,false,true,true);assert(not post.Enabled and post.Size==0 and layer.Visible)
local count=0;for i=2,21 do if made[i].Visible then count+=1 end end;assert(count==10)
fx.draw(1/60,2,1,true,false,false);assert(post.Enabled and not layer.Visible)
for _,mode in ipairs({"Cruise","Pulse","Burn"}) do fx.draw(1/60,.5,.8,true,true,false,mode,.27);local count=0
 for i=2,21 do if made[i].Visible then count+=1;assert(math.max(math.abs(made[i].Position[1]-.5),math.abs(made[i].Position[2]-.5))>=.38) end end
 assert(count==({Cruise=8,Pulse=16,Burn=20})[mode] and #made==42)
end
fx.reset();assert(not layer.Visible and not post.Enabled and post.Size==0)
fx.attach(b);assert(post.dead and made[43].Parent==b and not made[43].Enabled)
fx.draw(1/30,0,0,true,true,false);assert(not made[43].Enabled and not layer.Visible)
fx.destroy();assert(made[43].dead and layer.dead)
print("PASS client FX adapter: pooled 20/10 edge streaks; no central streaks; independent switches; camera replacement, reset, disposal")
'''
with tempfile.NamedTemporaryFile(dir='scripts',suffix='.luau',mode='w') as f:
 f.write(pre+p.read_text()+test);f.flush();subprocess.run(['.tools/luau',f.name],check=True)
