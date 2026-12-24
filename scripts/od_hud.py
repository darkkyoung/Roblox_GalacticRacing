"""Exercise the production console with GUI doubles. This cannot certify GPU rendering."""
from passage_fixture import Path, run
from plaza_ui import PREAMBLE

source = Path("overdrive/client/Console.luau").read_text()
run(PREAMBLE.split("local function requireBroadcast")[0] + """
local function console()
""" + source + r'''
end
local C=require("../overdrive/shared/Circuit")
local P=require("../overdrive/shared/Pilot")(require("../src/shared/Tune"),require("../overdrive/shared/Contact"))
local Deck=console()
local route=C.get(1)
local key={gas={Name="W"},boost={Name="LeftControl"},reset={Name="R"}}
local enabled=true
services.StarterGui={
 GetCoreGuiEnabled=function(_,kind)assert(kind=="PlayerList") return enabled end,
 SetCoreGuiEnabled=function(_,kind,b)assert(kind=="PlayerList") enabled=b end
}
for _,size in ipairs({{320,625},{390,844},{610,270},{667,340},{800,480},{1152,864},{1280,680},{1920,1080},{2560,720}}) do
 local w,h=size[1],size[2]
 table.clear(nodes)
 local screen=Instance.new("ScreenGui")
 screen.AbsoluteSize={X=w,Y=h}
 local args={screen=screen,input=inputs,audio={cue=function()end},id=1,craft="Sable",
  phase="Lobby",bind=key,lines=true,shake=true,blur=true,cam=1}
 local deck=Deck.new(args)
 assert(find(screen,"공용 격납고"))
 local list={}
 for i=1,8 do
  local s=P.new(route,"Sable",i)
  s.id,s.name=i,"Player"..i
  list[i]=s
 end
 local q=list[1]
 deck.setup(route)
 args.phase="Frame"
 deck.show(nil)
 assert(not enabled)
 local boxes={}
 for _,el in ipairs(nodes) do
  if el.kind=="UIScale" and el.Parent.Parent.Name=="RaceHUD" then
   local p=el.Parent
   local ww,hh=el.Scale*p.Size[1],el.Scale*p.Size[2]
   local pos=p.Position
   local dx=pos[1]*w+(pos[4] and pos[2] or 0)-ww*p.AnchorPoint[1]
   local dy=(pos[3] or pos[2])*h+(pos[4] or 0)-hh*p.AnchorPoint[2]
   assert(dx>=0 and dy>=0 and dx+ww<=w and dy+hh<=h,p.Name)
   boxes[p.Name]={dx,dy,dx+ww,dy+hh,p}
  end
 end
 local function layout()
  for k,a in pairs(boxes) do
   for j,b in pairs(boxes) do
    if k<j and a[5].Visible and b[5].Visible then
     assert(a[3]<=b[1] or b[3]<=a[1] or a[4]<=b[2] or b[4]<=a[2],k.." + "..j.." at "..w.."x"..h)
    end
   end
  end
 end
 q.power=94
 deck.paint(route,q,list,1,.85)
 assert(find(screen,"94%") and find(screen,"90~100%") and find(screen,"Player8"))
 assert(boxes.StartGauge[5].Visible and not boxes.Engine[5].Visible)
 layout()
 args.toggle("Settings")
 assert(not deck.active())
 q.power,q.overload=100.1,true
 deck.paint(route,q,list,1,.3)
 assert(find(screen,"과부하"))
 q.power=78
 deck.paint(route,q,list,1,.1)
 assert(find(screen,"과부하"))
 local allocated=#nodes
 for _,start in ipairs({"Perfect","Good","Weak","Bad"}) do
  q.start=start
  deck.paint(route,q,list,1,nil)
  assert(find(screen,string.upper(start).." START"))
  layout()
 end
 q.age,q.speed,q.vx,q.vz,q.charge,q.draft=60,151,151,0,1,.96
 q.best=57.25
 deck.paint(route,q,list,1,nil)
 assert(find(screen,"SLIPSTREAM") and find(screen,"00:57.250") and find(screen,"Ctrl"))
 assert(boxes.BoostReady[5].Visible and boxes.Engine[5].Visible and not boxes.StartGauge[5].Visible)
 layout()
 q.wreck=2
 deck.paint(route,q,list,1,nil)
 assert(find(screen,"기체 파괴") and not find(screen,"Ctrl"))
 q.wreck,q.shield=0,1
 deck.paint(route,q,list,1,nil)
 assert(find(screen,"보호막"))
 q.shield,q.air=0,true
 deck.paint(route,q,list,1,nil)
 assert(find(screen,"AIRBORNE") and not find(screen,"Ctrl"))
 q.air,q.kind,q.charge,q.boost=false,"Pad",.75,1
 deck.paint(route,q,{q},1,nil)
 assert(find(screen,"SPEED PAD") and not find(screen,"Player8"))
 q.kind="Boost"
 deck.paint(route,q,list,1,nil)
 assert(find(screen,"OVERDRIVE") and find(screen,"1.0 s") and not find(screen,"Ctrl"))
 assert(#nodes==allocated)
 args.toggle("Settings")
 tap(screen,"카메라 진동")
 tap(screen,"완료")
 assert(not args.shake and not deck.active())
 args.phase="Lobby"
 deck.show(nil)
 assert(enabled)
end
print("PASS HUD bounds in 9 viewports, launch targets, latch, boost, shield, roster, telemetry and camera control")
''')
