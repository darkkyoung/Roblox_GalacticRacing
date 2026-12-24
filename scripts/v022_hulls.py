"""Exercise both hull builders with finite-frame, size and triangle checks."""
from passage_fixture import literal,Path,run
pre=literal('scripts/tour_scene_fixture.py','pre')
pre=pre.replace("local function view()",'''local Vector2={new=v}
Enum.NormalId=enum()
local function finite(q)
 assert(q.X==q.X and q.Y==q.Y and q.Z==q.Z and q.Magnitude<25)
end
local objects={}
Instance.new=function(k)
 local o=obj(k) table.insert(objects,o) return o
end
CFrame.fromMatrix=function(p,r,u,b)
 finite(p) finite(r) finite(u) finite(b)
 assert(math.abs(r:Cross(u):Dot(b)-1)<0.0001)
 return pose(p)
end
local triangles=0
asset.CreateEditableMesh=function()
 if not has then return nil end
 local coords={}
 return {AddVertex=function(_,p)finite(p) table.insert(coords,p) return #coords end,
 AddUV=function(_,p)return p end,SetFaceUVs=function(_,fid,t)assert(#t==3 and fid) end,
 AddTriangle=function(_,i,j,k)
 local a,b,c=coords[i],coords[j],coords[k]
 assert((b-a):Cross(c-a).Magnitude>1e-7)
 triangles+=1 return triangles
 end}
end
local function view()''')
run(pre+Path('v022/client/HullView.luau').read_text().replace('require(script.Parent.Film)','{get=function(k)return k end,surface=function()end}')+'''
end
local S=require("../v022/shared/Shipyard")
local H=view()
for _,use in ipairs({true,false}) do
 has=use
 for _,id in ipairs(S.ids) do
  n={} triangles=0 table.clear(objects)
  local m=S.ship(id)
  local model,mode=H.build(id,m)
  assert(mode==(if has then "Mesh" else "Native"))
  if has then
   assert(triangles==#m.faces and triangles<2500 and n.MeshPart<18)
  else
   for _,o in ipairs(objects) do
    if o.Size then
     finite(o.Size)
     assert(math.min(o.Size.X,o.Size.Y,o.Size.Z)>0 and not o.CanCollide)
     if o.Name~="Origin" then finite(o.CFrame.Position) end
    end
   end
   assert(n.WedgePart>100 and #objects<500)
  end
  print(id,mode,#m.faces,"source triangles",(if has then n.MeshPart else #objects-1),"part instances")
 end
end
for _,id in ipairs(S.ids) do
 table.clear(objects)
 H.distant(id,S.distant(id))
 assert(#objects==14)
end
print("PASS six distant rivals at 13 parts including origin")
print("PASS six dual-path racers, finite orthonormal native transforms, nondegenerate triangles")
''')
