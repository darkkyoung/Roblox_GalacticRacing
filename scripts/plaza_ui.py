"""Exercise the packaged Plaza concourse using Luau UI doubles, without rendering."""
from passage_fixture import Path, run

PREAMBLE = r'''
local function signal()
    local callbacks={}
    return {
        Connect=function(_,fn) table.insert(callbacks,fn) end,
        emit=function(...) for _,fn in ipairs(callbacks) do fn(...) end end,
    }
end
local gui,prompts={},{PromptTriggered=signal()}
local inputs={GamepadEnabled=false,InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),WindowFocusReleased=signal(),GetFocusedTextBox=function() end}
local services={GuiService=gui,UserInputService=inputs,ProximityPromptService=prompts}
local game={GetService=function(_,k) return assert(services[k],k) end}
local workspace={FlightDeck={FindFirstChild=function()return {}end},FindFirstChild=function(self,k)return self[k]end,GetServerTimeNow=function() return 90 end}
local task={delay=function()end,spawn=function(fn) coroutine.wrap(fn)() end,wait=coroutine.yield}
local function coords(...)return {...}end
local Vector2={new=coords,zero={}}
local Vector3=Vector2
local CFrame={new=coords,lookAt=coords}
local UDim2={new=coords,fromScale=coords,fromOffset=coords}
local UDim={new=coords}
local Color3={fromRGB=coords}
local ColorSequence={new=coords}
local Enum=setmetatable({RenderPriority={Camera={Value=100}}},{__index=function()
    return setmetatable({},{__index=function(_,s)return s end})
end})
local nodes,methods={},{}
function methods:IsA(k) return self.kind==k end
function methods:GetChildren()
    local arr={}
    for _,v in ipairs(nodes) do
        if v.Parent==self and not v.dead then table.insert(arr,v) end
    end
    return arr
end
function methods:IsDescendantOf(v)
    local a=self.Parent
    while a do if a==v then return true end a=a.Parent end
    return false
end
function methods:Destroy()
    self.dead=true
    self:ClearAllChildren()
end
function methods:ClearAllChildren()
    for _,v in ipairs(self:GetChildren()) do v:Destroy() end
end
function methods:GetPropertyChangedSignal() return signal() end
function methods:PivotTo() end
local Instance={}
function Instance.new(k)
    local v=setmetatable({kind=k,AbsoluteSize={X=610,Y=270},Visible=true,Activated=signal(),InputBegan=signal()},{__index=methods})
    table.insert(nodes,v)
    return v
end
function methods:Clone() return Instance.new(self.kind) end
local function find(screen,text,kind)
    for i=#nodes,1,-1 do
        local b=nodes[i]
        if not b.dead and b:IsDescendantOf(screen) and (not kind or b.kind==kind)
        and (not text or b.Text and b.Text:find(text,1,true)) then
            local a=b
            while a and a.Visible~=false and not a.dead do a=a.Parent end
            if a==nil then return b end
        end
    end
end
local function tap(screen,text)
    assert(find(screen,text,"TextButton"),text).Activated.emit()
end
local player={UserId=2}
local function trigger(name,own)
    prompts.PromptTriggered.emit({Name=name,IsDescendantOf=function(_,parent)
        return parent==workspace.FlightDeck
    end},if own==false then {} else player)
end
local function requireBroadcast()
''' + Path('plaza/client/Broadcast.luau').read_text() + r'''
end
local TV=requireBroadcast()
local function requireConcourse()
''' + Path('plaza/client/Concourse.luau').read_text() + r'''
end
local menu=requireConcourse()
local series=require("../zenith/shared/Series")
local fleet=series.fleet(require("../expanse/shared/FlightRules").fleet(require("../candidate/shared/Fleet")))
local charts=require("../zenith/shared/Preview")
local base=require("../src/shared/Tune")
'''


if __name__ == "__main__":
    run(PREAMBLE + r'''
require("../tests/plaza_framing")(menu.fit,require("../zenith/shared/Art"),fleet)
for _,size in ipairs({{1920,1080},{1024,768},{390,844},{667,375}})do
    table.clear(nodes)
    prompts.PromptTriggered=signal()
    inputs.InputBegan=signal()
    inputs.GamepadEnabled=size[1]==1024
    local w,h=menu.layout(unpack(size))
    assert(w<=size[1]-16 and h+60<size[2])
    local screen=Instance.new("ScreenGui")
    screen.AbsoluteSize={X=size[1],Y=size[2]}
    local calls={}
    local modal=false
    local function click(text) tap(screen,text) end
    local function sent(name,v)
        local pair=assert(calls[#calls])
        assert(pair[1]==name and (not v or pair[2]==v),name)
        return pair[2]
    end
    local tv=TV.new(Instance.new("Part"),charts)
    local d=menu.new({
        broadcast=tv,vertices=function(k)return require("../zenith/shared/Art").ship(k).v end,
        screen=screen,player=player,base=base,charts=charts,fleet=fleet,series=series,
        template=function() return Instance.new("Model") end,modal=function()return modal end,
        settings=function()modal=true end,send=function(k,v)table.insert(calls,{k,v})end,
    })
    local s={stage="Lobby",version=1,craft="Sable",course="Loop",mode="Speed",cards={},profile=fleet.profile()}
    d.sync(s)
    assert(not find(screen,nil,"ViewportFrame"))
    trigger("Garage",false)
    prompts.PromptTriggered.emit({Name="Garage",IsDescendantOf=function()return false end},player)
    trigger("Course_Run")
    assert(not find(screen,"타임어택","TextButton"))
    assert(not find(screen,nil,"ViewportFrame"))
    trigger("Garage")
    assert(find(screen,nil,"ViewportFrame"))
    assert(not find(screen,"전지","TextButton"))
    local view=assert(find(screen,nil,"ViewportFrame"))
    local start=view.CurrentCamera.CFrame
    view.InputBegan.emit({UserInputType="MouseButton1",Position={X=60,Y=60}})
    inputs.InputChanged.emit({UserInputType="MouseMovement",Position={X=190,Y=194}})
    local moved=view.CurrentCamera.CFrame
    assert(start[1][1]~=moved[1][1])
    inputs.InputEnded.emit({UserInputType="MouseButton1"})
    inputs.InputChanged.emit({UserInputType="MouseMovement",Position={X=80,Y=90}})
    assert(moved==view.CurrentCamera.CFrame)
    click("업그레이드")
    assert(not find(screen,"Vector","TextButton"))
    click("전지")
    click("강화    /    60")
    assert(sent("Shop")[2]==6)
    click("보유 기체")
    for _,k in ipairs(fleet.ids) do
        click(k)
        local tuning=fleet.tune(base,s.profile,k,false)
        assert(find(screen,("최고 %.0f stud/s"):format(tuning.top),"TextLabel"))
    end
    click("Vector")
    click("이 기체 장착")
    sent("Craft","Vector")
    click("시점 초기화")
    click("닫기")
    assert(not find(screen,nil,"ViewportFrame"))
    trigger("Play")
    for _,key in ipairs({"Metro","Fjord","Loop"}) do
        trigger("Course_"..key)
        sent("Course",key)
        s=table.clone(s)
        s.version+=1
        s.course=key
        d.sync(s)
        local venue=series.venues[key]
        assert(find(screen,venue.difficulty,"TextButton"))
        assert(find(screen,venue.title,"TextLabel"))
        assert(find(screen,if key=="Fjord" then "다이빙 2회" else "다이빙 1회","TextLabel"))
        assert(not find(screen,nil,"ViewportFrame"))
    end
    click("청람 환승구")
    sent("Course","Metro")
    assert(not find(screen,"타임어택","TextButton"))
    click("싱글")
    sent("Mode","Trial")
    s=table.clone(s)
    s.mode="Trial"
    s.version+=1
    d.sync(s)
    click("출격")
    sent("Quick")
    assert(not find(screen,"팀 아이템","TextButton"))
    click("팀전")
    sent("Mode","Team")
    s=table.clone(s)
    s.mode="Team"
    s.version+=1
    d.sync(s)
    click("팀 아이템")
    sent("Mode","TeamItem")
    click("개인전")
    sent("Mode","Speed")
    s=table.clone(s)
    s.mode="Speed"
    s.version+=1
    d.sync(s)
    click("빠른 참가")
    sent("Quick")
    click("공개 방 목록")
    click("공개 방 만들기")
    sent("Public")
    click("닫기")
    trigger("Plaza")
    tv.update(2,true)
    click("루멘")
    assert(tv.fan()==1)
    tv.update(110,true)
    assert(find(screen,"시범 중계","TextLabel"))
    click("닫기")
    trigger("Play")
    click("공개 방 목록")
    click("코드 방 만들기")
    sent("Private")
    local q=table.clone(s)
    q.stage="Queue"
    q.roomId="A"
    q.revision=4
    q.room=1
    q.host=true
    q.roster={{name="pilot",user=2,craft="Sable",grade=1,ready=false}}
    d.sync(q)
    click("준비 완료")
    assert(sent("Check").rev==4)
    click("경기 방 나가기")
    sent("Leave")
    local load=table.clone(q)
    load.stage="Loading"
    d.sync(load)
    assert(not find(screen,"대기방","TextButton"))
    s.version+=1
    d.sync(s)
    click("설정 K")
    d.modal()
    assert(not find(screen,"차고","TextButton"))
    modal=false
    d.modal()
    assert(find(screen,"차고","TextButton"))
end
print("PASS Plaza menu callbacks at four dimensions, six station prompts, difficulty and course selection, six garage previews, parts, queue, settings. No pixel or input-device claim.")
''')
