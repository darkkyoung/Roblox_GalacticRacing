from passage_fixture import *
p=literal('scripts/tour_scene_fixture.py','pre').replace('local Color3=', 'Enum.Font=enum();local UDim2={fromOffset=function()end,fromScale=function()end};local Color3=')
p=p.replace('local Instance={new=obj}', 'local lastPart,lastEM,pause;local Instance={new=obj}').replace('if has then return {AddVertex', 'if has then lastEM={AddVertex').replace('Destroy=function()end}end end,CreateMeshPartAsync=function()return obj("MeshPart")end','Destroy=function(s)s.dead=true end};return lastEM end end,CreateMeshPartAsync=function()if pause then coroutine.yield()end;lastPart=obj("MeshPart");lastPart.Destroy=function(s)s.dead=true end;return lastPart end')
run(p+Path('zenith/client/MeshView.luau').read_text()+r'''
end
local S=require("../zenith/shared/Series");local A=require("../zenith/shared/Art");local road=require("../zenith/shared/RoadArt");local routes=require("../zenith/shared/Routes")
for _,mesh in ipairs({true,false})do
 for _,key in ipairs({"Loop","Metro","Fjord"})do
  has=mesh;n={};local legacy=require("../src/shared/Track");local t=routes.build(S.track(require("../zenith/shared/Course"),legacy,require("../zenith/shared/Sectors"),key),legacy)
  local art=A.forVenue(t.venue.theme);art.colors=road.palette(art,t.venue.theme);local job={alive=true,resources={}}
  local seen=view().world(t,art,t.geo,{},function()end,job,road)
  local initial=0;for _,v in pairs(n)do initial+=v end
  local a=t.sections[1];seen.update(a.x,a.z);thread=coroutine.create(seen.stream);assert(coroutine.resume(thread))
  local function count()local l=0;for _ in pairs(job.resources)do l+=1 end;return l end
  local peak=count()
  for _,seg in ipairs(t.sectors)do
   for _,lane in ipairs({seg.main,seg.cut})do
    for _,pt in ipairs(lane.rows)do
     seen.update(pt.x,pt.z)
     local ok,why=coroutine.resume(thread)
     assert(ok,why);assert(coroutine.status(thread)=="suspended")
     peak=math.max(peak,count())
    end
   end
  end
  assert(peak<440,"tiles did not retire")
  job.alive=false;assert(coroutine.resume(thread));assert(coroutine.status(thread)=="dead")
  assert(if mesh then n.MeshPart else n.WedgePart and not n.MeshPart)
  print(key,if mesh then "mesh" else "fallback",initial,"initial instances; peak dynamic meshes",peak)
  assert(initial<=7899, "fallback budget exceeded")
  for _,release in pairs(job.resources)do release()end;assert(next(job.resources)==nil)
 end
end
has=true;pause=true;local j={alive=true,resources={}};local f=view()
local co=coroutine.create(function()local ok=pcall(f.mesh,"pending",{v={{0,0,0},{3,0,0},{0,0,4}},faces={{1,2,3,"metal"}}},{metal={200,200,200}},{},j);assert(not ok)end)
assert(coroutine.resume(co) and coroutine.status(co)=="suspended");j.alive=false;assert(coroutine.resume(co) and coroutine.status(co)=="dead");assert(lastPart.dead and lastEM.dead)
print("PASS late CreateMeshPartAsync discards returned MeshPart and EditableMesh; streaming cancellation")
''')
