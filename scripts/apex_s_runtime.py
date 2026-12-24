"""Run the real route builder and flight controller with Luau service substitutes."""
from passage_fixture import literal,Path,run
from plaza_ui import PREAMBLE
pre=literal('scripts/tour_scene_fixture.py','pre')
run(pre+Path('apex_s/client/World.luau').read_text()+r'''
end
local W=view()
local C=require("../apex_s/shared/Circuit")
local K=require("../apex_s/shared/Kit")
local m=asset.CreateEditableMesh
local calls=0
local triangles=0
local partial=false
asset.CreateEditableMesh=function()
 calls+=1
 if partial and calls==3 then return nil end
 local mesh=m()
 if mesh then
 local i=0
 mesh.AddVertex=function(_,p)
 assert(p.X==p.X and p.Z==p.Z and p.Y==p.Y)
 i+=1
 return i
 end
 mesh.AddTriangle=function(_,a,b,c)
 assert(a~=b and a~=c and b~=c)
 triangles+=1
 end
 end
 return mesh
end
local function yes()return true end
local function blank()end
for i=1,3 do
 for _,mode in ipairs({"Mesh","Native","Partial"}) do
 has=mode~="Native"
 calls=0
 n={}
 triangles=0
 partial=mode=="Partial"
 local scene=obj("Folder")
 local result=W.build(C.get(i),K,scene,yes,blank)
 assert(result==(if mode=="Mesh" then "Mesh" else "Native"))
 local total=0
 for _,v in pairs(n) do total+=v end
 assert(total < (if mode=="Mesh" then ({863,2925,950})[i] else ({6172,8150,7791})[i]))
 if mode=="Mesh" then
 assert(n.MeshPart and not n.WedgePart and triangles>8000)
 print("Mesh",i,triangles,"triangles",total,"instances")
 elseif mode=="Native" then assert(n.WedgePart>700) print("Native",i,total,"instances")
 else assert(n.MeshPart==2 and n.WedgePart>700) end
 end
end
print("PASS 3 routes, mesh, native and rollback on third mesh")
''')
# Reuse value/GUI doubles only. The input handlers, view states and simulation run here.
run(PREAMBLE.split('local function requireBroadcast')[0]+pre[pre.index('local vec='):pre.index('local n={}')]+r'''
local function noop() end
local function mock()return setmetatable({},{__index=function()return noop end})end
local function child(t,k) return assert(t[k],k) end
local calls={}
task.spawn=function(fn,...)fn(...)end
Enum.KeyCode=setmetatable({},{__index=function(t,k)local value={Name=k} t[k]=value return value end})
local ui=Instance.new("ScreenGui")
local api={Tune=require("../src/shared/Tune"),Circuit=require("../apex_s/shared/Circuit"),
 Shipyard=require("../airframes/shared/Shipyard"),Kit=require("../apex_s/shared/Kit"),
 Contact=require("../expanse/shared/Contact"),Pilot=require("../apex_s/shared/Pilot"),WaitForChild=child,
 Signal={FireServer=function(_,...)table.insert(calls,{...})end, OnClientEvent=signal()}}
local audio=mock()
audio.levels={Master=90,Engine=80,SFX=60,Music=30,Ambience=60}
local p=api.Pilot(api.Tune,api.Contact)
local function Console()
'''+Path('apex/client/Console.luau').read_text()+r'''
end
local builds=0
local modules={WaitForChild=child,Console=Console(),ChaseRig=require("../plaza/client/ChaseRig"),
 World={build=function(t,k,folder,alive,progress) assert(alive()) progress(88) builds+=1 return "Mesh" end},
 HullView={build=function(id) return Instance.new("Model"),id end},
 SpeedFX={new=mock},Flux={new=mock},Mixer={new=function()return audio end}}
function methods:ScaleTo() end
local script={Parent=modules,Destroying=signal()}
player.PlayerGui={WaitForChild=child,FlightDeckHUD=ui}
player.WaitForChild=child
services.Players={LocalPlayer=player,GetPlayers=function()return {player}end}
services.ReplicatedStorage={Apex=api,WaitForChild=child}
local run={IsStudio=function()return true end,BindToRenderStep=function(self,_,_,fn)self.frame=fn end,UnbindFromRenderStep=noop}
services.RunService=run
services.Lighting={FogStart=33,FogEnd=425,FogColor=1,ClockTime=15.5,OutdoorAmbient=4}
workspace.CurrentCamera={GetPartsObscuringTarget=function()return {}end,ViewportSize={X=1440,Y=810}}
local function require(x)return x end
local function flight()
'''+Path('apex_s/client/Flight.client.luau').read_text()+r'''
end
flight()
local function key(k)
 local e={UserInputType="Keyboard",KeyCode=Enum.KeyCode[k]}
 inputs.InputBegan.emit(e,false)
 return e
end
local function event(...)api.Signal.OnClientEvent.emit(...)end
for i,id in ipairs(api.Shipyard.ids)do
 local route=(i-1)%3+1
 key("G")
 for j=#nodes,1,-1 do local el=nodes[j] if el.kind=="TextButton" and el.Text==id and not el.dead then el.Activated.emit() break end end
 tap(ui,"장착")
 key("K")
 tap(ui,"음향")
 tap(ui,"테스트 소리")
 tap(ui,"뒤로")
 tap(ui,"키 조작")
 tap(ui,"가속")
 key("Q")
 tap(ui,"뒤로")
 tap(ui,"완료")
 trigger("Play")
 local cards={}
 for _,b in ipairs(nodes)do
  if not b.dead and b.kind=="TextButton" and b.Text:find("선택",1,true) and b:IsDescendantOf(ui) then table.insert(cards,b)end
 end
 assert(#cards==3)
 cards[route].Activated.emit()
 assert(builds==i-1)
 tap(ui,"참가")
 assert(calls[#calls][1]=="Join" and calls[#calls][2]==route and calls[#calls][3]==id)
 event("Queue",i,{size=2,time=1,route=route})
 event("Load",i,{route=route})
 assert(builds==i and calls[#calls][1]=="Ready")
 local t=api.Circuit.get(route)
 local a,b=p.new(t,id,1),p.new(t,"Sable",2)
 a.id,a.name=2,"A"
 b.id,b.name=3,"B"
 local function frame(mode,tick)
  event("Frame",i,{phase=mode,time=2,tick=tick,list={p.pack(a),p.pack(b)}})
 end
 frame("Count",0)
 run.frame(.02)
 frame("Race",0)
 key("Q")
 for j=1,50 do
  p.step(t,a,1) p.step(t,b,1)
  if j%3==0 then frame("Race",j)end
  run.frame(1/60)
 end
 assert(calls[#calls][1]=="Keys" and calls[#calls][3]==1)
 assert(find(ui,"LAP"))
 event("Result",i,{list={p.pack(a),p.pack(b)}})
 tap(ui,"선내 복귀")
 assert(calls[#calls][1]=="Leave")
 event("Lobby",i,"")
 assert(services.Lighting.FogStart==33)
 event("Frame",i-1,{})
end
script.Destroying.emit()
print("PASS client callbacks, all six hulls, controls, audio menu, route lifecycle, local/remote frames, results and return")
''')
