"""Execute Airframes's actual client callbacks. Roblox rendering, audio and networking are doubles."""
from plaza_ui import PREAMBLE
from passage_fixture import Path,run

run(PREAMBLE + r'''
local function child(t,k) return assert(t[k],k) end
local function noop() end
local function mock()
    return setmetatable({},{__index=function() return noop end})
end
local function service() return mock() end
local function vec(x,y,z)
    return setmetatable({X=x,Y=y,Z=z},{__add=function(a,b) return a end,__mul=function(a,b) return a end})
end
Vector3={new=vec,zero=vec(0,0,0)}
CFrame={lookAt=vec,new=vec,Angles=vec}
workspace.WaitForChild=function()return {WaitForChild=function()return Instance.new("Part")end} end
workspace.CurrentCamera={GetPartsObscuringTarget=function()return {}end,ViewportSize={X=1440,Y=810}}
local screen=Instance.new("ScreenGui")
screen.AbsoluteSize=workspace.CurrentCamera.ViewportSize
player.PlayerGui={FlightDeckHUD=screen,WaitForChild=child}
player.WaitForChild=child
local calls,actions={},{}
local net={WaitForChild=child}
for _,name in ipairs({"Command","Input","State","Frame"}) do
    net[name]={OnClientEvent=signal(),FireServer=function(_,...) table.insert(calls,{name,...}) end}
end
local api={
    Shipyard=require("../airframes/shared/Shipyard"),
    Arcade=require("../plaza/shared/Arcade"),
    Contact=require("../expanse/shared/Contact"),
    FlightRules=require("../expanse/shared/FlightRules"),
    Series=series,Preview=charts,
    Fleet=require("../candidate/shared/Fleet"),
    Predict=require("../candidate/shared/Predict"),
    Presentation=require("../candidate/shared/Presentation"),
    Course=require("../zenith/shared/Course"),
    Sectors=require("../zenith/shared/Sectors"),
    Routes=require("../plaza/shared/Routes"),
    Art=require("../zenith/shared/Art"),
    RoadArt=require("../zenith/shared/RoadArt"),
}
local common={
    Tune=base,
    Controls=require("../src/shared/Controls"),
    Driving=require("../src/shared/Driving"),
    Track=require("../src/shared/Track"),
}
local OpenSession=require("../zenith/shared/Session")(api.Sectors)
services.ReplicatedStorage={WaitForChild=child,GR_Phase1=common,Foundry=api,FoundryNet=net}
services.Players={LocalPlayer=player}
services.ContextActionService={
    UnbindAction=noop,
    BindActionAtPriority=function(_,action,fn)actions[action]=fn end,
}
services.RunService={
    IsStudio=function()return true end,
    UnbindFromRenderStep=noop,
    BindToRenderStep=function(r,name,level,fn)r.render=fn end,
}
local sky={FogStart=50,FogEnd=300,FogColor=1,ClockTime=14,Ambient=2,OutdoorAmbient=3}
services.Lighting=sky
local initial=table.clone(sky)
local track
local audio=mock()
local lastDrive
audio.drive=function(...)lastDrive={...}end
audio.levels={Master=100,SFX=100,Engine=100,Music=100,Ambience=100}
audio.adjust=function(k,d) audio.levels[k]+=d end
audio.status=function()return "audio" end
local mesh={mesh=function()return Instance.new("Model")end}
function methods:Clone()
    local m=Instance.new(self.kind)
    m.PrimaryPart=Instance.new("Part")
    m.PrimaryPart.Parent=m
    return m
end
function methods:Clear()end
function methods:GetDescendants()return {}end
local builds,mounts,skins=0,0,0
local adapter={
    build=function(id,data)
        assert(data==api.Shipyard.ship(id))
        builds+=1
        local m=Instance.new("Model")
        m.Name=id
        return m,"Mesh"
    end,
    finish=function(m,skin,ghost)
        if skin==3 and not ghost then skins+=1 end
    end,
    showroom=function()return {sync=noop,destroy=noop} end
}
local jet=mock()
jet.mount=function(m,pair)
    local craft=api.Shipyard.ids[mounts+1]
    assert(pair==api.Shipyard.sockets[craft])
    mounts+=1
end
local script={Destroying=signal(),Parent={
    FindFirstChild=function()return true end,
    Concourse=menu,Broadcast=TV,
    Mixer={new=function() return audio end},
    MeshView=mesh,HullView=adapter,
    SpeedFX={new=service},
    Flux={new=function()return jet end},
    ChaseRig=require("../plaza/client/ChaseRig"),
    CameraClearance={new=function()return function()return 1 end end},
    SceneLease=require("../passage/client/SceneLease"),
}}
-- Use a resumable LOD worker so scene retirement runs for every track change.
local worker
task.spawn=function(fn)
    local co=coroutine.wrap(fn)
    co()
    if track then worker=co end
end
mesh.world=function(t)
    track=t
    return {update=noop,stream=function(job)while job.alive do coroutine.yield() end end}
end
local require=function(x)return assert(x)end
local warn=print
local function boot()
''' + Path("airframes/client/Flight.client.luau").read_text() + r'''
end
boot()
local function sent(op,arg,context)
    local r=calls[#calls]
    assert(r[1]=="Command" and r[2]==op and r[3]==arg and r[4]==context,op)
end
local function render()services.RunService.render(1/60)end
local function has(text) return find(screen,text,"TextLabel")~=nil end
sent("Hello")
assert(builds==6)
for i,craft in ipairs(api.Shipyard.ids) do
    local key=series.keys[(i-1)%3+1]
    local before=skins
    local match="match"..i
    local profile=fleet.profile()
    local function state(stage)
        net.State.OnClientEvent.emit({
            stage=stage,version=i,craft=craft,course=key,mode="Trial",profile=profile,
            ticket="abc",match=match,roster={{name="pilot",ready=true}},loaded=1,
        })
    end
    state("Lobby")
    render()
    assert(find(screen,"경기","TextButton"))
    state("Loading")
    sent("Ready",match,"abc")
    assert(track.venue==series.venues[key])
    render()
    assert(has(track.venue.title))
    assert(sky.ClockTime~=initial.ClockTime)
    state("Race")
    local cfg=fleet.tune(base,profile,craft,false)
    local drives=api.Routes.drive(api.Arcade(common.Driving,api.Contact,track.geo),track)
    local sim=OpenSession(drives,{},api.FlightRules.keys(common.Controls),cfg,track)
    local snap=sim.snapshot()
    snap.model=craft
    snap.skin=3
    snap.id="2"
    snap.stamp=90
    snap.name="pilot"
    local board={{id=snap.id,name=snap.name,craft=snap.model,rank=1,status="Racing"}}
    local packet={
        id=snap.id,course=key,match=match,cfg=cfg,body=sim.car,mode="Trial",board=board,
        poses={snap},reward=0,credits=0,
    }
    local function deliver()
        snap.stamp+=0.05
        net.Frame.OnClientEvent.emit(packet)
        render()
    end
    deliver()
    assert(has(track.venue.difficulty))
    assert(lastDrive[5]==track.venue.theme)
    snap.phase="Racing"
    snap.clock=12
    snap.speed=150
    for j,e in ipairs(track.sectors) do
        snap.cp=j
        local start=e.main.rows[1]
        snap.x,snap.z,snap.yaw=start.x,start.z,math.atan2(start.dz,start.dx)
        snap.fraction,snap.branch=0,0
        if e.cut then
            deliver()
            assert(has("오른쪽 금색 지름길"))
            snap.branch,snap.fraction=2,0.86
            deliver()
            assert(has("좌우 확인"))
        elseif track.dives[j] then
            deliver()
            assert(has("전방 낙차"))
            snap.air=true
            packet.body.ground=false
            packet.body.vy=-42
            packet.body.y+=60
            deliver()
            assert(has("착지 준비"))
            assert(lastDrive[6] and lastDrive[7]<-42)
            snap.air=false
            packet.body.ground=true
        end
    end
    snap.away=0.1
    deliver()
    assert(has("항로 이탈"))
    snap.away=0
    snap.item="Pulse"
    packet.mode="Item"
    deliver()
    tap(screen,"감속 펄스")
    sent("Item",nil,match)
    snap.item="Shield"
    deliver()
    tap(screen,"보호막")
    sent("Item",nil,match)
    packet.mode="Survey"
    deliver()
    assert(has("자유 탐사"))
    packet.mode="Trial"
    tap(screen,"설정 K")
    assert(not find(screen,"복귀   /   R","TextButton"))
    tap(screen,"키 조작")
    tap(screen,"복귀   /   R")
    inputs.InputBegan.emit({UserInputType="Keyboard",KeyCode="X"},false)
    assert(find(screen,"예약 또는 중복","TextButton"))
    inputs.InputBegan.emit({UserInputType="Keyboard",KeyCode={Name="R"}},false)
    assert(find(screen,"복귀   /   R","TextButton"))
    tap(screen,"뒤로")
    tap(screen,"음악 및 소리")
    local sliders=0
    for _,b in ipairs(nodes) do
        if b.Name and b.Name:find("Slider") then
            sliders+=1
            local k=b.Name:gsub("Slider","")
            b.AbsolutePosition={X=100}
            b.AbsoluteSize={X=400}
            b.InputBegan.emit({UserInputType="MouseButton1",Position={X=200}})
            assert(audio.levels[k]==25)
            inputs.InputChanged.emit({UserInputType="MouseMovement",Position={X=540}})
            assert(audio.levels[k]==100)
            inputs.InputChanged.emit({UserInputType="MouseMovement",Position={X=0}})
            inputs.InputEnded.emit({UserInputType="MouseButton1"})
            inputs.InputChanged.emit({UserInputType="MouseMovement",Position={X=230}})
            assert(audio.levels[k]==0)
        end
    end
    assert(sliders==5)
    render()
    assert(has("audio"))
    tap(screen,"뒤로")
    tap(screen,"완료")
    snap.phase,snap.finish="Finished",141.12
    board[1].status,board[1].finish=snap.phase,snap.finish
    packet.reward,packet.credits,packet.best,packet.returnIn=90,100,140,18
    packet.match="stale"
    deliver()
    assert(not has("완주"))
    packet.match=match
    deliver()
    assert(has("완주") and has("+90 CR") and has("개인 최고"))
    assert(skins>=before+2 and mounts==i)
    tap(screen,"정거장 복귀")
    sent("Leave",nil,match)
    state("Lobby")
    worker()
    render()
    assert(not has("완주"))
    for k,v in pairs(initial)do assert(sky[k]==v,k) end
end
print("PASS six craft selection, drive sockets, podium skin and Flight client UI state and render callbacks under doubles for three courses, all split and dive sectors, survey, item inputs, key rebinding, audio settings, stale frame, receipt and sky restoration.")
''')
