"""Measure live native fallback objects while moving a synthetic viewport on each main path."""
from passage_fixture import literal,run,Path
p=literal('scripts/tour_scene_fixture.py','pre').replace('local Color3=', 'Enum.Font=enum();local UDim2={fromOffset=function()end,fromScale=function()end};local Color3=')
p=p.replace('local Instance={new=obj}', '''local live=0
local function retire(s)
 if s.disposed then return end
 s.disposed=true
 live-=1
 for _,child in ipairs(s.children) do retire(child) end
 table.clear(s.children)
end
local function newObject(kind)
 live+=1
 return setmetatable({children={}, Destroy=retire}, {__newindex=function(t,k,v)
   if k=="Parent" and v and v.children then table.insert(v.children,t) end
   rawset(t,k,v)
 end})
end
local Instance={new=newObject}''')
run(p+Path('zenith/client/MeshView.luau').read_text()+r'''
end
local S=require("../zenith/shared/Series");local A=require("../zenith/shared/Art");local road=require("../zenith/shared/RoadArt");local routes=require("../zenith/shared/Routes")
for _,key in ipairs({"Loop","Metro","Fjord"}) do
 has=false;n={};live=-1;local legacy=require("../src/shared/Track");local t=routes.build(S.track(require("../zenith/shared/Course"),legacy,require("../zenith/shared/Sectors"),key),legacy)
 local art=A.forVenue(t.venue.theme);art.colors=road.palette(art,t.venue.theme); local job={alive=true,resources={}}
 local root=Instance.new('Folder');local scene=view().world(t,art,t.geo,root,function()end,job,road)
 local begin,max,at,total,n=live,live,0,0,0
 local peak=0
 thread=coroutine.create(scene.stream)
 for s=0,t.length,90 do
   local p=t.sample(s)
   scene.update(p.x,p.z)
   for i=1,8 do
      local old=live
      assert(coroutine.resume(thread))
      if live>max then max=live; at=s end
      peak=math.max(peak,live-old)
   end
   total+=live;n+=1
 end
 print(key,'initial',begin,'peak',max,'at',at,'avg',total/n,'peak step growth',peak)
 assert(max < 7800 and peak < 200)
 job.alive=false; assert(coroutine.resume(thread))
 root:Destroy(); assert(live==-1)
end
''')
