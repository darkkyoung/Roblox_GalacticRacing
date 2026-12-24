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
sign("FlightBanner","G R O U N D L I N E",0,37.5,-53.13,28,3.15)
# A pressure bow, shallow amphitheatre and starlight beyond the pressure glass.
# Each tangent chord shares both endpoints with its neighbours on the inner face.
def bow(label,n,arc,r,cz,y,h,d,metal,**props):
    da=math.radians(arc/n)
    width=2*r*math.tan(da/2)
    panels=[]
    for index in range(n):
        a=(index-(n-1)/2)*da
        p=add(label,metal,(r+d/2)*math.sin(a),y,cz-(r+d/2)*math.cos(a),
              width+.022,h,d,yaw=-a,**props)
        p['Name']=label+'%02d'%(index+1)
        panels.append(p)
    return panels
add("Belvedere","base",0,-1.08,-73,94,2,31,solid=True)
add("Raft","carbon",0,41,-72,98,4,32,solid=True)
bow("ArcSill",11,130,44,-37,1.13,2.3,3,"steel",solid=True)
bow("ArcLintel",11,130,44,-37,37.55,5,3,"alloy",solid=True)
bow("ArcTrim",11,130,43.86,-37,2.23,.23,.25,"mint",lit=True)
bow("ArcTrimTop",11,130,43.86,-37,35.17,.27,.33,"mint",lit=True)
bow("SafetyLine",11,130,40.5,-37,.036,.08,.43,"signal",lit=True)
bow("Field",11,130,44.6,-37,18.6,33,.18,"aqua",solid=True,alpha=.962)
for i in (0,2,4,7,9,11):
    a=math.radians((i-5.5)*130/11)
    for name,r,w,h,col in [('Strut',44.1,1.22,36,'carbon'),('Inset',43.2,.18,30,'ice')]:
        add(name,col,r*math.sin(a),18,-37-r*math.cos(a),w,h,1.1,yaw=-a,lit=col=='ice')
# A mid-distance service spar and docking lights give a different angular
# displacement from the planet when walking between the two sides.
for side in (-1,1):
    add("Jamb","steel",side*42,17,-56,4,36,6,solid=True)
    add("Shielded","void",side*50,19,-77,8,40,45)
    add("Relay","steel",side*59,9,-122,4,49,4,roll=-side*.28)
    add("Receiver","base",side*65,33,-122,8,9,9)
    add("Beacon","red",side*65,38,-122,4,.8,4,lit=True)
    add("Outrigger","alloy",side*42,-2,-120,48,4,8)
    add("Lane","mint",side*42,-.5,-115,44,.4,.55,lit=True)
    add("Baffle","void",side*166,24,-129,4,370,160)
    add("FarPlane","void",0,30+side*130,-125,340,4,220)
add("OuterDark","void",0,28,-216,380,420,4)
bow("Galaxy",16,156,145,-45,37,198,1,"void")
arrival=add("Spawn","alloy",0,.13,13,12,.18,6,solid=True)
arrival.update(Name="Arrival",ClassName="SpawnLocation")
arrival["Properties"].update(Neutral=True,Duration=0)
data='{"ClassName":"Model","Children":[\n'+',\n'.join(
    json.dumps(k,ensure_ascii=False,separators=(',',':')) for k in parts)+'\n]}\n'
out=Path("v015/editor/Hangar.model.json")
if "--check" in sys.argv:
    assert out.read_text() == data
else:
    out.write_text(data)
print("v0.15 hangar",len(parts),"editable parts")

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
local board={WaitForChild=function(self,name) assert(name:match("^Galaxy%d%d$")) return {} end}
local Enum={NormalId={Back=2},SurfaceGuiSizingMode={FixedSize=0}}
local game={GetService=function()
    return {CreateEditableImage=function(self,o)
        assert(o.Size[1]==1024 and o.Size[2]==512)
        if mode=="Budget" then return nil end
        if mode=="Denied" then error("Permission") end
        tex=true
        return {
            WritePixelsBuffer=function(self,pos,size,b)
                assert(buffer.len(b)==1024*512*4 and buffer.readu8(b,3)==255)
                local noon=(232*1024+530)*4
                assert(buffer.readu8(b,noon)>buffer.readu8(b,0)+80)
            end,
            Destroy=function() tex=false end
        }
    end}
end}
local function build()
''' + Path("v015/client/Hangar.luau").read_text()+r'''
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
    if not cancel and k=="OK" then assert(frames==0 and image==16)
    elseif not cancel then assert(frames>=1024 and gradients==1024 and image==0) end
    deck.destroy()
    deck.destroy()
    assert(not alive and not tex)
end
test("OK",false)
test("OK",true)
test("Denied",true)
test("Budget",false)
test("Denied",false)
print("PASS 156-degree sky, 130-degree glazed bow, six hangar stands, procedural texture, permission and memory fallbacks, disposal")
''')
