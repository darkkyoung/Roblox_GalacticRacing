"""Drive both model paths in Luau with service doubles. No Studio screenshots."""
from passage_fixture import literal,Path,run
from plaza_ui import PREAMBLE

run(PREAMBLE+'''
local S=require("../airframes/shared/Shipyard")
require("../tests/plaza_framing")(menu.fit,S,fleet)
''')
pre=literal('scripts/tour_scene_fixture.py','pre').split('local n={}')[0]
run(pre+r'''
Enum.MeshType=enum()
local created={}
local workspace={}
local Instance={}
local methods={}
local function clone(t)
    local c=Instance.new(t.kind)
    c.Name=t.Name
    c.Transparency=t.Transparency
    for _,p in ipairs(t:GetChildren()) do local copy=clone(p) copy.Parent=c end
    return c
end
function methods:IsA(k)return k==self.kind or k=="BasePart" and self.kind:find("Part")end
function methods:Clone()return clone(self)end
function methods:GetChildren()
    local arr={}
    for _,p in ipairs(created)do if not p.dead and p.Parent==self then table.insert(arr,p)end end
    return arr
end
function methods:Destroy()
    self.dead=true
    for _,f in ipairs(self.events)do f() end
    self:ClearAllChildren()
end
function methods:ClearAllChildren()for _,p in ipairs(self:GetChildren())do p:Destroy()end end
function methods:PivotTo(pose)self.pose=pose end
function methods:ScaleTo(size)self.scale=size end
function Instance.new(kind)
    local events={}
    local obj=setmetatable({kind=kind,Transparency=0,events=events,Destroying={Once=function(_,fn)table.insert(events,fn)end}},{__index=methods})
    table.insert(created,obj)
    return obj
end
local asset={}
local count,release,fail,faces=0,0,math.huge,0
function asset:CreateEditableMesh()
    count+=1
    return {
        AddVertex=function(_,p)assert(p.X==p.X)return {} end,
        AddTriangle=function(_,a,b,c)assert(a and b and c)faces+=1 end,
        Destroy=function()release+=1 end,
    }
end
function asset:CreateMeshPartAsync()
    if count>=fail then error("Injected allocation failure") end
    return Instance.new("MeshPart")
end
local game={GetService=function()return asset end}
local warn=function()end
local function loadView()
'''+Path('airframes/client/HullView.luau').read_text()+r'''
end
local S=require("../airframes/shared/Shipyard")
local H=loadView()
for _,mode in ipairs({"Mesh","Native"}) do
    local templates={}
    if mode=="Native" then fail=count+3 end
    for _,id in ipairs(S.ids) do
        local data=S.ship(id)
        faces=0
        local m,path=H.build(id,data)
        assert(mode==path)
        if mode=="Mesh" then assert(faces==#data.faces) end
        templates[id]=m
        assert(m.PrimaryPart.Name=="Origin")
        local children=m:GetChildren()
        local n=0
        local paints={}
        for _,p in ipairs(children) do
            assert(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery)
            local pos=if p.Name=="Origin" then v(0,0,0) else p.CFrame.Position
            assert(math.abs(pos.X)<4 and math.abs(pos.Z)<7 and math.abs(pos.Y)<2)
            if p.Name~="Origin" then
                paints[p.Name]=true
                if path=="Native" then
                    assert(math.min(p.Size.X,p.Size.Y,p.Size.Z)>0)
                    assert(p.CFrame.RightVector.X==p.CFrame.RightVector.X)
                end
            end
            n+=1
        end
        assert(n<140 and paints.hot and paints.gold and paints.enamel and paints.glass)
        for _,skin in ipairs({2,3}) do
            local copy=m:Clone()
            H.finish(copy,skin,false)
            for _,p in ipairs(copy:GetChildren()) do
                if p.Name=="gold" then assert(p.Color[1]==(if skin==2 then 89 else 220)) end
            end
            H.finish(copy,skin,true)
            for _,p in ipairs(copy:GetChildren())do assert(p.Transparency>=.65)end
            copy:Destroy()
        end
        print("HULL",mode,id,n)
    end
    local room=H.showroom(templates,S.ids)
    local folder=created[#created]
    local seen={}
    for i=1,5 do
        room.sync("Lobby","Vector",3,i*30)
        local ships=folder:GetChildren()
        assert(#ships==3 and ships[1].Name=="Vector" and ships[1].scale>2)
        for _,m in ipairs(ships)do seen[m.Name]=true end
        room.sync("Queue","Vector",3,i*30)
        assert(folder:GetChildren()[1]==ships[1])
    end
    for _,id in ipairs(S.ids) do assert(seen[id])end
    room.sync("Loading",nil,nil,190)
    assert(#folder:GetChildren()==0)
    room.destroy()
    for _,model in pairs(templates)do model:Destroy() end
    assert(release==count)
    table.clear(created)
end
print("PASS six templates, partial mesh failure rollback, no colliders, skins, ghosts, gallery rotation and cleanup")
''')
