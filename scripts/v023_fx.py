"""Headless client-side geometry/effects test. Optional --export passes coordinates to the art audit."""
import sys
from passage_fixture import Path, literal,run
pre=literal('scripts/tour_scene_fixture.py','pre').split('local function view()')[0]
p=Path('v023/client/Canyon.luau').read_text().replace('require(script.Parent.Film)','film').replace('require(script.Parent.Strata)','strata')
s=Path('v023/client/Strata.luau').read_text().replace('require(game:GetService("ReplicatedStorage"):WaitForChild("Apex"):WaitForChild("Relief"))','require("../v023/shared/Relief")')
run(pre+'\nlocal dump='+('true' if '--export' in sys.argv else 'false')+r'''
Enum.NormalId=enum()
local function value(...) return {...} end
local ColorSequence,Vector2,NumberSequence,NumberRange,NumberSequenceKeypoint,UDim2={new=value},{new=value,zero={0,0}},{new=value},{new=value},{new=value},{fromScale=value}
local instances={}
local function cfpose(p,r,u,b)
 local data={Position=p,RightVector=r,UpVector=u,LookVector=-b}
 return setmetatable(data,cf)
end
local function rot(a,p) return a.RightVector*p.X+a.UpVector*p.Y-a.LookVector*p.Z end
cf.__mul=function(a,b)
 return cfpose(a.Position+rot(a,b.Position),rot(a,b.RightVector),rot(a,b.UpVector),rot(a,-b.LookVector))
end
CFrame.fromMatrix=cfpose
CFrame.new=function(x,y,z)return cfpose(v(x or 0,y or 0,z or 0),v(1,0,0),v(0,1,0),v(0,0,1))end
CFrame.lookAt=function(p,t)
 local f=(t-p).Unit local r=f:Cross(v(0,1,0)).Unit
 return cfpose(p,r,r:Cross(f),-f)
end
CFrame.Angles=function(x,y,z)
 local c,s=math.cos,math.sin
 local a=cfpose(v(0,0,0),v(1,0,0),v(0,c(x),s(x)),v(0,-s(x),c(x)))
 local b=cfpose(v(0,0,0),v(c(y),0,-s(y)),v(0,1,0),v(s(y),0,c(y)))
 local d=cfpose(v(0,0,0),v(c(z),s(z),0),v(-s(z),c(z),0),v(0,0,1))
 return a*b*d
end
Color3.fromRGB=function(r,g,b)
 local self={r,g,b}
 function self:Lerp(other,t)return Color3.fromRGB(r*(1-t)+other[1]*t,g*(1-t)+other[2]*t,b*(1-t)+other[3]*t) end
 return self
end
local function make(k)
 local item=obj(k) item.kind=k
 function item:Clone() local c=make(k) c.Color=self.Color c.CFrame=self.CFrame c.Name=self.Name c.Size=self.Size return c end
 function item:Destroy()self.dead=true end
 function item:PivotTo(cf)self.CFrame=cf end
 function item:GetChildren()return {} end
 table.insert(instances,item)
 return item
end
Instance.new=make
asset.GetSunDirection=function()return v(.88,.38,.28).Unit end
local images=0
asset.CreateEditableImage=function(_,size)
 images+=1
 return {WritePixelsBuffer=function(_,o,sz,buf)assert(buffer.len(buf)==sz[1]*sz[2]*4)end}
end
asset.CreateSurfaceAppearanceAsync=function(_,maps)
 assert(maps.ColorMap and maps.NormalMap and maps.RoughnessMap)
 return make("SurfaceAppearance")
end
local function geology()
'''+s+'''
end
local strata=geology()
local film={surface=function()end,get=function() return true end}
local function effects()
'''+p+r'''
end
local t=require("../v023/shared/Circuit").get(4)
local kit=require("../v023/shared/Kit")
local shipyard=require("../v022/shared/Shipyard")
local Hull={distant=function()return make("Model")end}
for _,key in ipairs({"sand","stone","alloy"}) do
 assert(strata.get(key))
 assert(strata.apply(make("MeshPart"),key,Color3.fromRGB(210,210,210)))
end
local world=make("Folder")
local fx=effects().new(world,t,shipyard,Hull,function()end)
local function at(d,u,h)
 local p=t.sample(d)
 local pos=v(p.x-p.dz*u,t.height(d,u)+h,p.z+p.dx*u)
 return CFrame.lookAt(pos,pos+v(p.dx,0,p.dz))
end
local bloom={}
local function frame(d,boost,low)
 local camera={CFrame=at(d-15,0,7)}
 local cf=at(d,0,2.5)
 local p=cf.Position
 local q={x=p.X,y=p.Y,z=p.Z,yaw=0,d=d,id=1,craft="Sable",rail=0,wreck=0,boost=boost}
 fx.actor(q,cf,true)
 fx.draw(0.14,q,camera,low,bloom)
end
for d=1320,1680,4 do
 local a=t.sample(d)
 assert(math.abs(a.y-144)<.01 and math.abs(t.bank(d))<.0001 and math.abs(t.half(d)-47)<.02)
end
frame(1500,1,false)
local function by(tag)
 for _,obj in ipairs(instances) do if obj.Name==tag or obj.kind==tag then return obj end end
 error(tag)
end
assert(images==14 and n.Texture==54 and n.Beam==46 and n.ParticleEmitter==14)
local reflection=by("WaterReflection")
local texture=by("Texture")
local previous=texture.OffsetStudsV
assert(math.abs(reflection.CFrame.Position.Y-141.5)<.001 and reflection.Parent~=nil)
assert(bloom.Intensity>.09)
frame(1520,0,false)
assert(previous~=texture.OffsetStudsV and bloom.Intensity<.045)
frame(260,0,false)
assert(not reflection.Parent and by("ParticleEmitter").Enabled and by("Beam").Enabled)
frame(270,0,true)
assert(not by("ParticleEmitter").Enabled and not by("Beam").Enabled and bloom.Intensity==0)
frame(1500,1,false)
if dump then
 local function triple(p)return string.format("%.5f %.5f %.5f",p.X,p.Y,p.Z) end
 for k,color in pairs(kit.palette(4)) do print("COLOR",k,color) end
 kit.build(t,function(c,a,b,d,e,tag)
 print("QUAD",c,tag,triple(v(table.unpack(a))),triple(v(table.unpack(b))),triple(v(table.unpack(d))),triple(v(table.unpack(e))))
 end,function(c,x,y,z,w,h,l,a,b)
 local f=CFrame.new(x,y,z)*CFrame.Angles(0,a,0)*CFrame.Angles(0,0,b)
 print("BOX",c,triple(f.Position),triple(f.RightVector),triple(f.UpVector),triple(-f.LookVector),w,h,l)
 end)
 for _,o in ipairs(instances) do
 if (o.kind=="Part" or o.kind=="WedgePart") and o.Transparency~=1 and o.Name~="WaterReflection" and (o.CFrame.Position.Y>=143 or o.Name=="RiverStone") then
 local f=o.CFrame
 print("PROP",o.Name,triple(f.Position),triple(f.RightVector),triple(f.UpVector),triple(-f.LookVector),triple(o.Size),o.Color[1],o.Color[2],o.Color[3])
 end
 end
 for d=0,8399,2 do
 local p=t.sample(d)
 print("PT",d,p.x,p.y,p.z,p.dx,p.dz,t.bank(d),t.half(d))
 end
end
fx.destroy()
assert(reflection.dead)
print("PASS PBR map binding via doubles, ford plane, light, reflection, scrolling caustics, 46 spires, 14 plumes, low quality, cleanup")
''')
