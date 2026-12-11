"""Construct the actual scene graph with Luau value/service doubles. Count instances, not GPU/FPS."""
from pathlib import Path
import tempfile,subprocess
pre="""
local function enum()return setmetatable({},{__index=function(_,k)return k end})end
local Enum={Material=enum(),PartType=enum()};local Color3={fromRGB=function(...)return {...}end}
local vec={};local function v(x,y,z)return setmetatable({X=x,Y=y,Z=z},vec)end
local function dot(a,b)return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
vec.__index=function(a,k)if k=="Magnitude" then return math.sqrt(dot(a,a)) elseif k=="Unit" then return a/math.sqrt(dot(a,a)) end;return vec[k]end
vec.Dot=dot;vec.Cross=function(a,b)return v(a.Y*b.Z-a.Z*b.Y,a.Z*b.X-a.X*b.Z,a.X*b.Y-a.Y*b.X)end
vec.__add=function(a,b)return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end;vec.__sub=function(a,b)return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
vec.__unm=function(a)return v(-a.X,-a.Y,-a.Z)end;vec.__mul=function(a,k)return v(a.X*k,a.Y*k,a.Z*k)end;vec.__div=function(a,k)return a*(1/k)end
vec.Min=function(a,b)return v(math.min(a.X,b.X),math.min(a.Y,b.Y),math.min(a.Z,b.Z))end;vec.Max=function(a,b)return v(math.max(a.X,b.X),math.max(a.Y,b.Y),math.max(a.Z,b.Z))end
local Vector3={new=v};local cf={};cf.__mul=function(a)return a end
local function pose(p,y,z)return setmetatable({Position=if type(p)=="table" then p else v(p,y,z),RightVector=v(1,0,0),UpVector=v(0,1,0),LookVector=v(0,0,-1)},cf)end
local CFrame={new=pose,lookAt=pose,fromMatrix=pose,Angles=pose}
local Content={fromObject=function(x)return x end}
local n={};local function obj(kind)n[kind]=(n[kind] or 0)+1;return setmetatable({Destroy=function()end,Destroying={Once=function()end}},{__index=function(x,k)if k=="Position" then return x.CFrame.Position end end})end
local Instance={new=obj};local has=true;local asset={CreateEditableMesh=function()if has then return {AddVertex=function()return 1 end,AddTriangle=function()end,Destroy=function()end}end end,CreateMeshPartAsync=function()return obj("MeshPart")end}
local game={GetService=function()return asset end};local warn=function()end
local thread;local task={spawn=function(f) thread=coroutine.create(f)end,wait=function() if thread and coroutine.running()==thread then coroutine.yield()end end}
local function view()
"""
tail="""
end
local S=require("../expanse/shared/Series");local A=require("../expanse/shared/Art")
for _,mesh in ipairs({true,false})do
 for _,key in ipairs({"Loop","Metro","Fjord"})do
  has=mesh;n={};local t=S.track(require("../expanse/shared/Course"),require("../src/shared/Track"),require("../expanse/shared/Sectors"),key)
  local insertCount=0;local observer,dispose=view().world(t,A.forVenue(t.venue.theme),t.geo,{},function()insertCount+=1 end)
  local initial=0;for _,v in pairs(n)do initial+=v end
  local a=t.sections[1];observer(a.x,a.z);assert(coroutine.resume(thread));dispose();assert(coroutine.resume(thread))
  assert(coroutine.status(thread)=="dead" and initial<11000)
  assert(if mesh then n.MeshPart and not n.WedgePart else not n.MeshPart and n.WedgePart and insertCount>0)
  print(key,if mesh then "mesh" else "fallback",initial,"instances on initial course construction (excluding ships, UI, service internals)")
 end
end
"""
with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir='scripts') as f:
 f.write(pre+Path('expanse/client/MeshView.luau').read_text()+tail);f.flush();subprocess.run(['.tools/luau',f.name],check=True)
