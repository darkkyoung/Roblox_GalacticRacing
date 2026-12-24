"""Run the real route builder and flight controller with Luau service substitutes."""
from passage_fixture import literal,Path,run
from plaza_ui import PREAMBLE
pre=literal('scripts/tour_scene_fixture.py','pre')
pre=pre.replace('local function view()', '''local Vector2={new=v,zero=v(0,0,0)}
local UDim2={fromScale=v}
Enum.Font=enum()
Enum.NormalId=enum()
Color3.fromRGB=function(...)return {Lerp=function(self)return self end}end
local uvs=0
asset.CreateEditableImage=function(_,t)
 assert(t.Size.X==128)
 return {WritePixelsBuffer=function(_,_,_,bytes) assert(buffer.len(bytes)==65536) end, Destroy=function()end}
end
local function view()''')
run(pre+Path('v023/client/World.luau').read_text().replace('require(script.Parent.Strata)','{apply=function()return false end}').replace('require(script.Parent.Film)','{get=function(k)return k end,surface=function(p)local t=Instance.new("Texture") t.Parent=p return t end}')+r'''
end
local W=view()
local C=require("../v023/shared/Circuit")
local K=require("../v023/shared/Kit")
local objects={}
local make=Instance.new
Instance.new=function(kind)
 local object=make(kind)
 objects[#objects+1]=object
 return object
end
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
 return triangles
 end
 mesh.AddUV=function(_,uv) return uv end
 mesh.SetFaceUVs=function(_,f,t)
 assert(f and #t==3) uvs+=1
 end
 end
 return mesh
end
local function yes()return true end
local function blank()end
for i=4,4 do
 for _,mode in ipairs({"Mesh","Native","Partial"}) do
 has=mode~="Native"
 calls=0
 table.clear(objects)
 n={}
 triangles=0
 partial=mode=="Partial"
 local scene=obj("Folder")
 local result=W.build(C.get(i),K,scene,yes,blank)
 for _,o in ipairs(C.get(i).movers) do
   W.focus(scene,o.p.x,o.p.z,2.5)
   W.focus(scene,o.p.x,o.p.z,3.7)
 end
 assert(result==(if mode=="Mesh" then "Mesh" else "Native"))
 local off,count=W.focus(scene,0,0)
 if mode=="Mesh" then assert(count==0) else
  assert(count>0 and off<count)
  local hidden,all=W.focus(scene,99999,99999)
  assert(hidden==all and all==count)
  assert(W.focus(scene,0,0)<count)
  if mode=="Native" then
   local route=C.get(i)
   local peak,least=0,math.huge
   for d=0,route.length,80 do
    local point=route.sample(d)
    W.focus(scene,point.x,point.z)
    local visible=0
    for _,node in ipairs(objects) do
     local item=node
     while item and item~=scene do item=item.Parent end
     if item==scene then visible+=1 end
    end
    peak,least=math.max(peak,visible),math.min(least,visible)
   end
   print("pool audit",peak,n.Texture) assert(peak<#objects and least>0 and peak<4300 and n.Texture<1200)
   print("Native peak texture pool",n.Texture)
   print("Native parented instances, every 80 stud",i,least,peak)
  end
 end
 local total=0
 for _,v in pairs(n) do total+=v end
 print("world",mode,total) assert(total < (if mode=="Mesh" then 2050 else 9800))
 if mode=="Mesh" then
 assert(uvs>100 and n.MeshPart and not n.WedgePart and triangles>8000)
 print("Mesh",i,triangles,"triangles",total,"instances")
 elseif mode=="Native" then assert(n.WedgePart>700) print("Native",i,total,"instances")
 else assert(n.MeshPart==2 and n.WedgePart>700) end
 end
end
print("PASS single route, mesh, native and rollback on third mesh")
''')
# Reuse value/GUI doubles only. The input handlers, view states and simulation run here.
run(PREAMBLE.split('local function requireBroadcast')[0]+pre[pre.index('local vec='):pre.index('local n={}')]+r'''
local NumberSequence={new=coords}
local NumberSequenceKeypoint={new=coords}
local new=Instance.new
Instance.new=function(k)
 local o=new(k) o.MouseEnter=signal() o.MouseLeave=signal() return o
end
local function noop() end
local function mock()return setmetatable({},{__index=function()return noop end})end
local function child(t,k) return assert(t[k],k) end
local calls={}
task.spawn=function(fn,...)fn(...)end
Enum.KeyCode=setmetatable({},{__index=function(t,k)local value={Name=k} t[k]=value return value end})
local ui=Instance.new("ScreenGui")
local api={Market=require("../v021/shared/Market"),Ignition=require("../overdrive/shared/Ignition"),Tune=require("../src/shared/Tune"),Circuit=require("../v023/shared/Circuit"),
 Shipyard=require("../v022/shared/Shipyard"),Kit=require("../v023/shared/Kit"),
 Contact=require("../overdrive/shared/Contact"),Pilot=require("../v021/shared/Pilot"),WaitForChild=child,
 Signal={FireServer=function(_,...)table.insert(calls,{...})end, OnClientEvent=signal()}}
local cues={}
local audio=mock()
audio.cue=function(kind)cues[kind]=(cues[kind] or 0)+1 end
local bursts={}
local pool=mock()
pool.burst=function(_,kind)bursts[kind]=(bursts[kind] or 0)+1 end
workspace.WaitForChild=child
services.StarterGui={GetCoreGuiEnabled=function()return true end,SetCoreGuiEnabled=noop}
local onDeck=true
local driveDeck={new=function()
 return {show=function(b)onDeck=b end,destroy=noop}
end}
audio.levels={Master=90,Engine=80,SFX=60,Music=30,Ambience=60}
local p=api.Pilot(api.Tune,api.Contact)
local function Console()
'''+Path('v023/client/Console.luau').read_text()+r'''
end
local builds=0
Enum.ScaleType={Fit="Fit"}
local modules={Canyon={new=mock},Film={get=function(k)return k end,releasePortraits=noop},WaitForChild=child,Console=Console(),ChaseRig=require("../v015/client/ChaseRig"),
 World={focus=noop,build=function(t,k,folder,alive,progress) assert(alive()) progress(88) builds+=1 return "Mesh" end},
 HullView={build=function(id) return Instance.new("Model"),id end},
 Backdrop=driveDeck,SpeedFX={new=mock},Flux={new=function()return pool end},Mixer={new=function()return audio end}}
function methods:ScaleTo() end
function methods:GetPivot() return CFrame.new(0,0,0) end
function methods:GetDescendants() return self:GetChildren() end
local script={Parent=modules,Destroying=signal()}
player.PlayerGui=Instance.new("PlayerGui")
player.WaitForChild=child
services.Players={LocalPlayer=player,GetPlayers=function()return {player}end}
services.ReplicatedStorage={Apex=api,WaitForChild=child}
local run={IsStudio=function()return true end,BindToRenderStep=function(self,_,_,fn)self.frame=fn end,UnbindFromRenderStep=noop}
services.RunService=run
services.Lighting={FogStart=33,FogEnd=425,FogColor=1,ClockTime=15.5,OutdoorAmbient=4,Ambient=5,Brightness=2}
workspace.CurrentCamera={GetPartsObscuringTarget=function()return {}end,ViewportSize={X=1440,Y=810}}
local function require(x)return x end
local function flight()
'''+Path('v023/client/Flight.client.luau').read_text()+r'''
end
flight()
local edgeLayer
for _,n in ipairs(nodes) do
 if n.Name=="RedwashHUD" then ui=n end
 if n.Name=="HybridEdges" then edgeLayer=n end
end
assert(edgeLayer and edgeLayer.ScreenInsets==Enum.ScreenInsets.None and not edgeLayer.ClipToDeviceSafeArea)
local profile=api.Market.new()
local function sync() api.Signal.OnClientEvent.emit("Profile",0,{data=profile,message="",localOnly=true}) end
sync()
assert(find(ui,"v0.23"))
local function key(k)
 local e={UserInputType="Keyboard",KeyCode=Enum.KeyCode[k]}
 inputs.InputBegan.emit(e,false)
 return e
end
local function event(...)api.Signal.OnClientEvent.emit(...)end
local function named(k)
 for j=#nodes,1,-1 do local el=nodes[j]
  if el.Name==k and not el.dead and el:IsDescendantOf(ui) then return el end
 end
 error("Missing "..k)
end
local function apply(op,id)
 local msg=calls[#calls]
 assert(msg[1]==op and msg[2]==id)
 assert(api.Market.transact(profile,op,id,msg[3]))
 sync()
end
local i,id,route=1,"Iris",4
do
 key("G")
 assert(named("PortraitSable").ImageContent=="Sable")
 for _,h in ipairs(api.Shipyard.ids) do
  named("Select"..h).Activated.emit()
  for n=1,4 do local bar=named("Stat"..n) assert(bar.Size[1]>0 and bar.Size[1]<=180) end
 end
 named("SelectIris").Activated.emit()
 tap(ui,"상점에서 보기")
 named("TradeIris").Activated.emit()
 apply("Buy","Iris")
 named("TradeIris").Activated.emit()
 apply("Equip","Iris")
 tap(ui,"외형")
 named("TradeEmber").Activated.emit()
 apply("Buy","Ember")
 named("TradeEmber").Activated.emit()
 apply("Equip","Ember")
 tap(ui,"연출")
 named("TradeNova").Activated.emit()
 apply("Buy","Nova")
 named("TradeNova").Activated.emit()
 apply("Equip","Nova")
 tap(ui,"뒤로")
 key("G")
 tap(ui,"업그레이드")
 tap(ui,"강화    ")
 apply("Upgrade","Iris")
 assert(find(ui,"+10%"))
 tap(ui,"뒤로")
 key("K")
 tap(ui,"음향")
 tap(ui,"테스트 소리")
 tap(ui,"뒤로")
 tap(ui,"키 조작")
 tap(ui,"가속")
 key("Z")
 tap(ui,"뒤로")
 tap(ui,"완료")
 tap(ui,"경기 시작")
 tap(ui,"혼자 달리기")
 local chrome=named("DialogBackdrop")
 assert(chrome.Visible and #chrome:GetChildren()>=5 and chrome.BackgroundTransparency<0.1)
 assert(builds==0)
 tap(ui,"장비   /")
 assert(find(ui,"전술 장비") and find(ui,"에너지 실드") and find(ui,"블링크") and find(ui,"오버차지") and find(ui,"그래비티 앵커") and find(ui,"페이즈 시프트"))
 local function equip(ix)
   for j=#nodes,1,-1 do local node=nodes[j] if node.Name=="Equip"..ix and not node.dead then node.Activated.emit() return end end
   error("Missing loadout button")
 end
 tap(ui,"무료 보급")
 assert(calls[#calls][1]=="Supply")
 event("Inventory",0,{3,3,3,3,3})
 tap(ui,"Q    ")
 equip(2)
 equip(5)
 tap(ui,"출격 준비로 돌아가기")
 tap(ui,"출격")
 assert(calls[#calls][4][1]==2 and calls[#calls][4][2]==5)
 assert(calls[#calls][1]=="Join" and calls[#calls][2]==route and calls[#calls][3]==id)
 event("Queue",i,{size=2,time=1,route=route})
 event("Load",i,{route=route})
 assert(builds==i and calls[#calls][1]=="Ready")
 local t=api.Circuit.get(route)
 local a,b=p.new(t,id,1),p.new(t,"Sable",2)
 a.id,a.name=2,"A"
 b.id,b.name=3,"B"
 a.loadQ,a.loadE=2,5
local function frame(mode,tick)
  event("Frame",i,{phase=mode,time=2,tick=tick,list={p.pack(a),p.pack(b)}})
 end
 frame("Count",0)
 assert(not onDeck)
 run.frame(.02)
 local shift=key("LeftShift")
 run.frame(.1)
 assert(calls[#calls][3]==16)
 inputs.InputEnded.emit(shift)
 key("Z")
 run.frame(.04)
 assert(calls[#calls][3]==1)
 for _=1,55 do api.Ignition.rev(a,1)end
 frame("Count",0)
 run.frame(.01)
 assert(find(ui,"90~100%"))
 api.Ignition.release(a)
 frame("Race",0)
 key("Z")
 for j=1,50 do
  p.step(t,a,1) p.step(t,b,1)
  if j%3==0 then frame("Race",j)end
  run.frame(1/60)
 end
 assert(calls[#calls][1]=="Keys" and calls[#calls][3]==1)
 assert(find(ui,"LAP"))
 local click=key("Q")
 assert(calls[#calls][1]=="Use" and calls[#calls][2]==i and calls[#calls][3]=="Q")
 inputs.InputEnded.emit(click)
 click=key("E")
 assert(calls[#calls][1]=="Use" and calls[#calls][3]=="E")
 inputs.InputEnded.emit(click)
 a.usedE,a.phase=true,1.8
 frame("Race",50) run.frame(.02)
 assert(find(ui,"페이즈") and find(ui,"1.8s"))
 a.phase,a.guard=0,3
 frame("Race",51) run.frame(.02)
 a.guard=0

 local ctrl=key("LeftControl")
 run.frame(.04)
 assert(calls[#calls][3]==33)
 inputs.InputEnded.emit(ctrl)
 local back=key("R")
 run.frame(.04)
 assert(calls[#calls][3]==65)
 inputs.InputEnded.emit(back)
 a.wreck,a.boost,a.kind,a.speed,a.vx,a.vz=2,0,"None",0,0,0
 frame("Race",57)
 run.frame(.02)
 assert(find(ui,"기체 파괴") and bursts.Wreck==i)
 for _=1,120 do p.step(t,a,1) end
 frame("Race",177)
 run.frame(.02)
 assert(find(ui,"보호막") and bursts.Return==i)
 assert(cues.Return==i and cues.Wreck==i and cues.Boost>=i)
 event("Result",i,{list={p.pack(a),p.pack(b)}})
 tap(ui,"메인으로")
 assert(calls[#calls][1]=="Leave")
 event("Lobby",i,"")
 assert(onDeck and services.Lighting.FogStart==33)
 event("Frame",i-1,{})
end
script.Destroying.emit()
print("PASS client callbacks, six stat panels, purchases, cosmetics, upgrade, controls, audio menu, route lifecycle, local/remote frames, results and return")
''')
