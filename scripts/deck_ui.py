"""Execute the actual hub menu with independent, in-memory Roblox UI adapters; not screenshots."""
from passage_fixture import Path,run
run(r'''
local gui={};local inputs={GamepadEnabled=false}
local function signal()return {Connect=function(s,f)s.fn=f end}end
inputs.InputBegan=signal();local game={GetService=function(_,k)return ({GuiService=gui,UserInputService=inputs,ProximityPromptService={PromptTriggered=signal()}})[k]end}
local task={delay=function()end};local function coords(...)return {...}end
local Vector2={new=coords,zero={}};local Vector3=Vector2;local CFrame={new=coords,lookAt=coords}
local UDim2={new=coords,fromScale=coords,fromOffset=coords};local UDim={new=coords};local Color3={fromRGB=coords}
local Enum=setmetatable({},{__index=function()return setmetatable({},{__index=function(_,s)return s end})end})
local nodes={};local methods={}
function methods:IsA(k)return self.kind==k end
function methods:GetChildren() local r={};for _,v in ipairs(nodes) do if v.Parent==self and not v.dead then table.insert(r,v)end end;return r end
function methods:IsDescendantOf(v)local a=self.Parent;while a do if a==v then return true end;a=a.Parent end;return false end
function methods:Destroy()self.dead=true;for _,v in ipairs(self:GetChildren())do v:Destroy()end end
function methods:GetPropertyChangedSignal()return signal()end
local Instance={new=function(k)local v=setmetatable({kind=k,Visible=true,Activated=signal()},{__index=methods});table.insert(nodes,v);return v end}
local function module()
'''+Path('deck/client/Concourse.luau').read_text()+r'''
end
local ui=module();local seq=require("../expanse/shared/Series");local fleet=seq.fleet(require("../expanse/shared/FlightRules").fleet(require("../candidate/shared/Fleet")))
for _,size in ipairs({{1920,1080},{1024,768},{390,844},{667,375}})do
 local w,h=ui.layout(unpack(size));assert(w<=size[1]-16 and h+60<size[2])
 local screen=Instance.new("ScreenGui");screen.AbsoluteSize={X=size[1],Y=size[2]};local calls={};local modal=false
 local function find(text,k)
 for i=#nodes,1,-1 do local b=nodes[i];if not b.dead and b:IsDescendantOf(screen) and (not k or b.kind==k) and (not text or b.Text and b.Text:find(text,1,true))then
 local a=b;while a and a.Visible~=false do a=a.Parent end;if a==nil then return b end end end
 end
 local function click(text)local b=assert(find(text,"TextButton"),text);b.Activated.fn()end
 local o={screen=screen,player={UserId=2},base=require("../src/shared/Tune"),charts=require("../passage/shared/Preview"),fleet=fleet,series=seq,
 template=function()return {Clone=function()return {PivotTo=function()end}end}end,modal=function()return modal end,settings=function()modal=true end,send=function(k,v)table.insert(calls,{k,v})end}
 local d=ui.new(o);local s={stage="Lobby",version=1,craft="Sable",course="Loop",mode="Speed",cards={},profile=fleet.profile()}
 d.sync(s);assert(not find(nil,"ViewportFrame"));click("차고");assert(find(nil,"ViewportFrame"));click("Vector");click("이 기체 장착");assert(calls[#calls][1]=="Craft" and calls[#calls][2]=="Vector")
 click("↶");click("＋");click("닫기");assert(not find(nil,"ViewportFrame"))
 click("경기");click("청람 환승구");assert(calls[#calls][1]=="Course" and calls[#calls][2]=="Metro");click("공개 방 목록");click("공개 방 만들기");assert(calls[#calls][1]=="Public")
 local q=table.clone(s);q.stage="Queue";q.roomId="A";q.revision=4;q.room=1;q.host=true;q.roster={{name="pilot",user=2,craft="Sable",grade=1,ready=false}}
 d.sync(q);click("준비 완료");assert(calls[#calls][1]=="Check" and calls[#calls][2].rev==4);click("대기방 나가기");assert(calls[#calls][1]=="Leave")
 local load=table.clone(q);load.stage="Loading";d.sync(load);assert(not find("대기방","TextButton"))
 s.version=3;d.sync(s);click("설정 K");d.modal();assert(not find("차고","TextButton"));modal=false;d.modal();assert(find("차고","TextButton"));screen:Destroy()
end
print("PASS actual menu callbacks at 16:9, 4:3, portrait, short landscape: garage/rotate/zoom/equip, route/room selection, ready/leave, settings focus and return. Layout bounds, not engine text or pixels.")
''')
