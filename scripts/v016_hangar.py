"""Regenerate the editable orbital carrier and six flight berths from the repo root."""
import math
import json
import sys
from pathlib import Path

parts = []
colors = {
    "carbon": "141E2C", "alloy": "415369", "steel": "8292A5",
    "ivory": "DDDCD1", "ice": "B6CADA", "base": "253448",
    "signal": "FFC15B", "mint": "68E7EF", "lamp": "F5FAFF",
    "shadow": "0D1523", "void": "060A1B", "paint": "D4903A",
    "aqua": "3CBBEA", "red": "F67B54",
}


def add(name, color, x, y, z, w, h, d, *, roll=0, yaw=0, solid=False,
        lit=False, cylinder=False, alpha=0.0):
    c, s = math.cos(roll), math.sin(roll)
    a, b = math.cos(yaw), math.sin(yaw)
    matrix = [a*c, -a*s, b, s, c, 0, -b*c, b*s, a]
    props = dict(
        Anchored=True, CanCollide=solid, CanTouch=False, CanQuery=solid,
        Size=[w,h,d],
        CFrame=[16000+x,y,z]+[round(q,7) for q in matrix],
        Color=[round(int(colors[color][i:i+2],16)/255,6) for i in (0,2,4)],
        Material="Neon" if lit else "SmoothPlastic" if color in ("void","paint") else "Metal",
        CastShadow=not lit and min(w,h,d) > .65 and color != "void",
    )
    if alpha:
        props.update(Transparency=alpha,CastShadow=False)
    if cylinder:
        props["Shape"]="Cylinder"
    node = dict(Name=f"{name}_{len(parts):03d}",ClassName="Part",Properties=props)
    parts.append(node)
    return node


def sign(name, caption, x, y, z, w, h, yaw=0):
    panel=add(name,"carbon",x,y,z,w,h,.22,yaw=yaw)
    panel["Children"]=[
        dict(Name="Stencil",ClassName="SurfaceGui",Properties=dict(
            Face="Front" if name=="Exit" else "Back", CanvasSize=[round(w*108/h),108], SizingMode="FixedSize",
            LightInfluence=0,MaxDistance=164),
            Children=[dict(Name="Letters",ClassName="TextLabel",Properties=dict(
                BackgroundTransparency=1,Size={"UDim2":[[1,0],[1,0]]},
                Font="GothamBold",Text=caption,TextColor3=[.90,.97,1],
                TextScaled=True))])]
    return panel


def light(node, reach, strength):
    node.setdefault("Children",[]).append(dict(
        Name="SoftLight",ClassName="PointLight",Properties=dict(
            Brightness=strength,Color=node["Properties"]["Color"],Range=reach,Shadows=False)))


add("Runway","base",0,-1,-1,104,2,118,solid=True)
add("AftWall","carbon",0,20,58,104,44,2,solid=True)
add("Vault","carbon",0,43,-1,104,3,118,solid=True)
add("CenterLane","alloy",0,.008,-1,14,.06,115)
add("LaunchRail","carbon",0,.04,-1,1.6,.05,115)
add("Keel","base",0,40,-1,13,3,114)
for z in range(-52,58,12):
    add("DeckJoint","carbon",0,.063,z,102,.04,.18)
    add("CatapultGuide","ivory",0,.09,z+4,.45,.06,5)
    add("VaultSeam","alloy",0,38.37,z,11,.3,1.3)

for s in (-1,1):
    accent = "mint" if s<0 else "signal"
    add("Hull","base",s*51,21,0,2,44,120,solid=True)
    add("LowerRun","carbon",s*47,1.24,-1,6,2.5,115,solid=True)
    add("SideTruss","steel",s*43,22,-1,8,2,114)
    add("ShadowGap","shadow",s*44,23.2,-1,8,.7,114)
    add("Balustrade","ivory",s*39.2,24.4,-1,.5,1.65,114)
    add("Rim","lamp",s*39,22,-1,.22,.27,114,lit=True)
    add("PowerConduit","carbon",s*11,40,-1,4,4,114)
    add("LightBlade","lamp",s*11,37.91,-1,1.2,.26,114,lit=True)
    add("InnerStrip","ice",s*7,.13,-1,.22,.07,115)
    add("OuterStrip","carbon",s*14,.048,-1,3.6,.065,115)
    add("MainGuide",accent,s*14,.096,-1,.19,.07,115,lit=True)
    add("Warning","paint",s*17,.083,-1,.24,.06,115)
    add("CargoLine","paint",s*43,.083,-1,.24,.06,115)
    # Paired tracery and splayed braces give the vault a clear span of 78 studs.
    for z in (-56,-27,2,31,56):
        add("Foot","alloy",s*46,4,z,7,8,6,solid=True)
        add("Strut","ivory",s*45,16,z,5,30,4,solid=True)
        add("OuterInlay","steel",s*45,16,z+2.06,1.54,30,.36)
        add("Knee","ivory",s*34.5,32.2,z,4.2,32,4,roll=s*.88)
        add("KneeInlay","steel",s*34.5,32.2,z+2.1,1.35,32,.3,roll=s*.88)
        add("Blade","lamp",s*33.6,30.15,z+1.78,.54,24,.59,roll=s*.88,lit=True)
        add("Spandrel","steel",s*22.4,40,z,22,3.6,4)
        add("Joint","carbon",s*24.6,39,z,3.2,5.4,5.4)
        add("Pylon","ivory",s*40,5,z,2.5,14,4,roll=s*.5,solid=True)
        add("Warning","paint",s*43.5,8.45,z,8,1.2,6)
    # Tiled industrial shutters, service terraces and charging plinths.
    for j,z in enumerate((-42,-13,16)):
        x=s*32
        add("ServiceRecess","shadow",s*49,11,z,3,18,22)
        add("ServicePanel","steel",s*47.4,10,z,.3,14,20)
        add("ServiceSlot","base",s*47,7,z,.53,6,18)
        add("ServiceLuminaire","lamp",s*47,17,z,.52,.46,20,lit=True)
        add("UpperShutter","steel",s*49,31,z,3,10,21)
        add("UpperGlass","shadow",s*47.36,31,z,.65,5.9,19)
        add("Zebra","signal",s*47,29,z,.28,.21,19,lit=True)
        add("LockRing","carbon",x,.21,z,.4,23,23,cylinder=True,roll=math.pi/2)
        add("Halo",accent,x,.48,z,.16,21.7,21.7,cylinder=True,roll=math.pi/2,lit=True)
        add("Plinth","steel",x,.66,z,.31,21,21,cylinder=True,roll=math.pi/2,solid=True)
        add("Induction","alloy",x,.88,z,.19,18.5,18.5,cylinder=True,roll=math.pi/2)
        add("Lift","base",x,1.03,z,.19,15,15,cylinder=True,roll=math.pi/2)
        add("BayLine","paint",x,.098,z+12,25,.055,.32)
        add("BayLight",accent,x,.17,z+12,8,.1,.45,lit=True)
        add("Kerb","carbon",s*13,.13,z,1.1,.09,15)
        add("Warning","ivory",s*13,.21,z,.38,.09,8)
        for dz in (-1,1):
            add("StopMark","ivory",s*18,.1,z+dz*7,.72,.05,4)
            add("Clip","ivory",s*19.7,.1,z+dz*8.65,2.8,.05,.7)
        add("GantryPost","carbon",s*42,8,z-8,2,16,2)
        add("GantryTop","steel",s*39,15.8,z-8,8,1.5,2)
        add("LiftArm","paint",s*36,13,z-8,1.2,5.4,1.5)
        add("Magnet","carbon",s*36,10.5,z-8,2.2,1,2.5)
        code = 1+j*2+(s>0)
        sign("Berth","B  /  %02d"%code,s*32.4,14,z-7.95,6.4,1.65)
        # A six-light budget for the whole play space, all non-shadow-casting.
        light(add("Emitter","ice",s*29,25,z,1,.2,7,lit=True),32,1.15)
    # Forward-facing consoles near the spawn point; E prompt or G/P anywhere.
    x=s*11
    add("Desk","carbon",x,1.53,-.25,8,3,2.5,solid=True)
    add("ConsoleRim","ivory",x,1.56,-.25,8.3,1.7,2.67)
    sign("Terminal","G   /   GARAGE" if s<0 else "P   /   LAUNCH",x,2.08,1.245,8.6,1.63)
    add("ConsolePin",accent,x,1.18,1.24,8.65,.21,.21,lit=True)
    mode="Garage" if s<0 else "Play"
    emitter=add("Console",accent,x,3.16,-.25,8.6,.26,2.62,lit=True)
    emitter["Name"]=mode+"Console"
    emitter["Children"]=[dict(Name=mode,ClassName="ProximityPrompt",Properties=dict(
        ActionText="열기",ObjectText="기체 선택  /  G" if s<0 else "개인 스피드전  /  P",
        MaxActivationDistance=10,RequiresLineOfSight=False,HoldDuration=0))]
    for n in range(3):
        add("Arrow",accent,x,.14,3.3+1.4*n,3,.092,.41,yaw=s*.32,lit=True)
    # Aft service wing and central bulkhead doors.
    for j in (0,1):
        add("MaintenanceDoor","alloy",s*(17+j*18),9,56,15,18,2)
        add("DockIdentification","signal",s*(17+j*18),16,54.9,13,.35,.22,lit=True)
        add("Seal","base",s*(17+j*18),7,54.9,.5,14,.22)
        for n in (0,1):
            add("Stores","steel" if n else "base",s*(17+j*18)+s*4*n,2,45-5*j,3.9,4,6,solid=True)
            add("TieDown","paint",s*(17+j*18)+s*4*n,2,45-5*j,.55,4.2,6.2)
    add("Airlock","ivory",s*4,7,55.4,7.85,14,2.5)
    add("Release","steel",s*4.2,6,54,6.8,2,.4)
    add("DoorGuide","mint",s*8.4,7,54,.4,14,.38,lit=True)
    add("TerminalRib","alloy",s*25,23,54,50,6,8)
    add("ShieldColumn","alloy",s*46,18,-58,12,36,3,solid=True)
    add("FieldEmitter","mint",s*39.74,18,-57,.45,36,.9,lit=True)
    add("Threshold","base",s*37,2,-57,7,7,4,roll=s*.78,solid=True)
    add("ShieldBeam","aqua",s*27,36,-55,23,.42,.42,lit=True)
    add("HighBeam","steel",s*23,39,-57,53,7,4,solid=True)

sign("Exit","C R E W     /     0 7",0,16,54,14,2)
add("Brow","carbon",0,37.5,-54.3,35,5.8,2)
sign("FlightBanner","H Y B R I D     /     1 6",0,37.5,-53.13,28,3.15)
# Convex spherical support planes, looking inward. The only missing faces
# are the 4x4 opening into the hangar. Every ray above the deck hits the
# tangent envelope or the hangar. The same basis feeds the Luau sky sampler.
r,cz=61,-107
def plane(name,metal,az,elev,radius,w,h,d,lit=False,solid=False):
    a,b=math.cos(az),math.sin(az)
    c,s=math.cos(elev),math.sin(elev)
    q=add(name,metal,b*c*radius,s*radius,cz-a*c*radius,w,h,d,lit=lit,solid=solid)
    q['Properties']['CFrame'][3:]=[round(x,7) for x in [a,-b*s,-b*c, 0,c,-s, b,a*s,a*c]]
    q['Properties']['CastShadow']=False
    return q

for row in range(8):
    elev=(row+.5)*math.pi/16
    h=2*r*math.tan(math.pi/32)+.07
    w=2*(r*math.cos(elev)+h/2*math.sin(elev))*math.tan(math.pi/16)+.10
    for col in range(16):
        if row<4 and col in (0,1,14,15): continue
        az=(col-7.5)*math.pi/8
        plate=plane("Galaxy","void",az,elev,r+.16,w,h,.32)
        plate["Name"]="Galaxy%03d"%(row*16+col)
# Walkable raised disk, with lit orbit inlays and recessed, non-climbable rim.
add("Observatory","carbon",0,-1.12,cz,2.2,121.8,121.8,solid=True,cylinder=True,roll=math.pi/2)
for i,(radius,col) in enumerate([(53,"steel"),(52.55,"base"),(36,"alloy"),(35.75,"base"),(16,"mint"),(15.77,"carbon"),(12,"alloy"),(11.7,"base")]):
    add("Inlay",col,0,-.25+i*.012,cz,.5,radius*2,radius*2,cylinder=True,roll=math.pi/2,lit=col=="mint")
for i in range(32):
    a=(i-15.5)*math.pi/16
    if abs(a)<math.radians(135):
        plane("Sill","steel",a,0,55.5,11.2,4.6,2,solid=True)
        plane("Perimeter","mint",a,0,54.42,10.9,4.52,.13,lit=True)
        plane("DarkRim","carbon",a,0,54.26,10.9,4.04,.18)
        plane("TopRail","ivory",a,0,55.4,11.2,5,.36)
    plane("Graduation","signal" if i%4==0 else "ice",a,.004,35,.2,.07,2.6 if i%4==0 else 1.1,lit=i%4==0)
# Meridian ribs follow the dome from the deck to a small luminous oculus.
for i in range(6):
    a=i*math.pi/3+math.pi/6
    for j in range(7):
        if j<4 and i in (2,3): continue
        e=(j+.5)*math.pi/16
        plane("Meridian","alloy",a,e,59,.88,11.85,.7)
        plane("Spine","ice",a,e,58.56,.14,11.72,.18,lit=True)
for j in range(24):
    a=j*math.pi/12
    plane("Halo","steel",a,7*math.pi/16,58.5,3.20,1.2,1)
    plane("Crown","mint",a,7*math.pi/16,57.91,3.10,.28,.18,lit=True)
# Close rear opening around the old hangar bulkhead, without a roof over the dome.
for sign0 in (-1,1):
    add("LockWall","base",sign0*46,22,-62,12,48,14,solid=True)
    add("Guide","ice",sign0*39.8,18,-66,.32,36,4,lit=True)
    add("Shoulder","alloy",sign0*36,36,-66,8,16,4,roll=-sign0*.68)
    add("Portal","carbon",sign0*41,19,-66,3,39,3,solid=True)
    add("Steps","alloy",sign0*4,.08,-70,.43,.07,20)
    for k in range(6):
        add("Pacer","mint",sign0*4,.15,-62-k*3,.62,.08,1.2,lit=True)
add("Transom","carbon",0,41,-61,95,12,12,solid=True)
sign("Exit","H Y B R I D     /     1 6",0,37.3,-67.2,28,2.5)
arrival=add("Spawn","alloy",0,.13,13,12,.18,6,solid=True)
arrival.update(Name="Arrival",ClassName="SpawnLocation")
arrival["Properties"].update(Neutral=True,Duration=0)
data='{"ClassName":"Model","Children":[\n'+',\n'.join(
    json.dumps(k,ensure_ascii=False,separators=(',',':')) for k in parts)+'\n]}\n'
out=Path("v016/editor/Hangar.model.json")
if "--check" in sys.argv:
    assert out.read_text() == data
else:
    out.write_text(data)
print("v0.16 hangar",len(parts),"editable parts")

if "--check" in sys.argv:
    from passage_fixture import run
    run(r'''
local co,gui,tex,mode,frames,image,gradients,alive
local task={wait=function() coroutine.yield() end,defer=function(f) co=coroutine.create(f) end}
local function pair(a,b) return {a,b} end
local function rgb(r,g,b) return {r,g,b} end
local Vector2,Color3={new=pair},{new=rgb,fromRGB=rgb}
local UDim2={fromScale=pair,fromOffset=pair}
local Content={fromObject=function(a) return a end}
local Instance={new=function(kind)
    local p={Destroy=function() alive=false end}
    if kind=="SurfaceGui" then gui=p
    elseif kind=="Frame" then frames+=1
    elseif kind=="ImageLabel" then image+=1 end
    return p
end}
local ColorSequenceKeypoint={new=pair}
local ColorSequence={new=function(points)
    assert(#points<=18 and points[1][1]==0 and points[#points][1]==1)
    for i=2,#points do assert(points[i-1][1]<points[i][1]) end
    gradients+=1
    return points
end}
local board={WaitForChild=function(self,name) assert(name:match("^Galaxy%d%d%d$")) return {} end}
local Enum={NormalId={Back=2},SurfaceGuiSizingMode={FixedSize=0}}
local game={GetService=function()
    return {CreateEditableImage=function(self,o)
        assert(o.Size[1]==1024 and o.Size[2]==1024)
        if mode=="Budget" then return nil end
        if mode=="Denied" then error("Permission") end
        tex=true
        return {
            WritePixelsBuffer=function(self,pos,size,b)
                assert(buffer.len(b)==1024*1024*4 and buffer.readu8(b,2*128*4+3)==255)
                local noon=(415*1024+954)*4
                assert(buffer.readu8(b,noon+3)==255)
            end,
            Destroy=function() tex=false end
        }
    end}
end}
local function build()
''' + Path("v016/client/Hangar.luau").read_text()+r'''
end
local H=build()
local function test(k,cancel)
    mode,frames,image,gradients,alive=k,0,0,0,true
    local deck=H.new(board)
    assert(#deck.stands==6)
    deck.show(false)
    assert(not gui.Enabled)
    deck.show(true)
    assert(gui.Enabled)
    local i=0
    while coroutine.status(co)~="dead" do
        i+=1
        if cancel and i==4 then deck.destroy() end
        assert(coroutine.resume(co))
    end
    if not cancel and k=="OK" then assert(frames==0 and image==112)
    elseif not cancel then assert(frames>=1120 and gradients==1120 and image==0) end
    deck.destroy()
    deck.destroy()
    assert(not alive and not tex)
end
test("OK",false)
test("OK",true)
test("Denied",true)
test("Budget",false)
test("Denied",false)
print("PASS hemisphere, 112 tangent panels, six hangar stands, procedural texture, permission and memory fallbacks, disposal")
''')
