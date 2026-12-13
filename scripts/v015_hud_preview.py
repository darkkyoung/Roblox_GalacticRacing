"""Preview real Console GUI nodes over Blender art. This is not a Studio capture.

Run Blender for Copper-v0.15.jpg and for ../v015_review/Launch.jpg (v015_art.py -- launch).
This optional renderer needs Inkscape, ImageMagick, Noto Sans CJK and Luau.
Pass --html to keep standalone, inspectable HTML beside the backgrounds.
"""
from pathlib import Path
import subprocess
import sys
from tempfile import NamedTemporaryFile

from plaza_ui import PREAMBLE

art = Path("v015/art")
source = (
    PREAMBLE.split("local function requireBroadcast")[0]
    + r'''
local w,h=1600,900
local UDim2={new=coords,fromOffset=function(x,y)return {0,x,0,y}end,fromScale=function(x,y)return {x,0,y,0}end}
local NumberSequence,NumberSequenceKeypoint={new=coords},{new=coords}
local Content={fromObject=coords}
services.AssetService={CreateEditableImage=function()return {WritePixelsBuffer=function()end}end}
local function console()
'''
    + Path("v015/client/Console.luau").read_text()
    + "\nend\nlocal function fx()\n"
    + Path("v015/client/SpeedFX.luau").read_text()
    + r'''
end
local C=require("../v015/shared/Circuit")
local P=require("../overdrive/shared/Pilot")(require("../src/shared/Tune"),require("../overdrive/shared/Contact"))
local ignition=require("../overdrive/shared/Ignition")
local route=C.get(1)
local key={gas={Name="W"},boost={Name="LeftControl"},reset={Name="R"}}
local screen=Instance.new("ScreenGui")
screen.AbsoluteSize={X=w,Y=h}
local args={screen=screen,input=inputs,audio={cue=function()end},id=1,craft="Sable",
 phase="Lobby",bind=key,lines=true,shake=true,blur=true,cam=1}
local rays=fx().new(screen)
local deck=console().new(args)
local list={}
local ids={"Sable","Iris","Manta","Vector"}
for i,name in ipairs(ids) do
 local s=P.new(route,name,i)
 s.id,s.name=i,name
 table.insert(list,1,s)
end
local q=list[4]
deck.setup(route)
args.phase="Frame"
deck.show(nil)
local function draw(start)
 for i,s in ipairs(list) do
  local d=if start then ({-10,-10,-26,-26})[i] else ({3090,3062,3042,3010})[i]
  local side=if start then ({9,-9,9,-9})[i] else ({4,0,-3,0})[i]
  local p=route.sample(d)
  s.x,s.z=p.x-side*p.dz,p.z+side*p.dx
  s.yaw=math.atan2(p.dz,p.dx)
 end
 if start then
  repeat ignition.rev(q,1) until q.power>=94
  deck.paint(route,q,list,4,.07)
 else
  q.age,q.gate,q.best=68.642,33,48.273
  q.speed,q.charge,q.kind,q.boost=272,0,"Boost",1.68
  q.vx,q.vz=math.cos(q.yaw)*q.speed,math.sin(q.yaw)*q.speed
  local layer=screen:GetChildren()[1]
  layer.AbsoluteSize={X=w,Y=h}
  for _=1,10 do rays.draw(1/60,0,1,false,true,false,"Boost",0,q) end
  deck.paint(route,q,table.clone(list),4,nil)
 end
end
local serial=0
local function rgb(c)
 return ("rgb(%d,%d,%d)"):format(c[1],c[2],c[3])
end
local function gradient(grad,alpha)
 serial+=1
 local id="fade"..serial
 local theta=math.rad(grad.Rotation or 0)
 local x,y=math.cos(theta)*.5,math.sin(theta)*.5
 print(('<defs><linearGradient id="%s" x1="%f" x2="%f" y1="%f" y2="%f">'):format(id,.5-x,.5+x,.5-y,.5+y))
 print(('<stop offset="0" stop-color="%s" stop-opacity="%f"/><stop offset="1" stop-color="%s" stop-opacity="%f"/>'):format(rgb(grad.Color[1]),alpha,rgb(grad.Color[2]),alpha))
 print("</linearGradient></defs>")
 return "url(#"..id..")"
end
local function element(node,pw,ph,z)
 if not node.Visible or not node.Size then return end
 local corners,grad,stroke
 local children=node:GetChildren()
 for _,c in ipairs(children) do
  if c.kind=="UIScale" then z*=c.Scale end
  if c.kind=="UICorner" then corners=c.CornerRadius[2]*z end
  if c.kind=="UIGradient" then grad=c end
  if c.kind=="UIStroke" then stroke=c end
 end
 local p,a,b=node.Position or {0,0,0,0},node.AnchorPoint or {0,0},node.Size
 local w0,h0=b[1]*pw+b[2]*z,b[3]*ph+b[4]*z
 local l,t=p[1]*pw+p[2]*z-w0*a[1],p[3]*ph+p[4]*z-h0*a[2]
 print(('<g transform="translate(%f %f) rotate(%f %f %f)">'):format(l,t,node.Rotation or 0,w0*.5,h0*.5))
 local alpha=1-(node.BackgroundTransparency or 0)
 local color=node.BackgroundColor3
 if node.kind=="TextButton" then
  print(('<rect width="%f" height="%f" rx="%f" fill="%s"/>'):format(w0,h0,6*z,rgb(color)))
 end
 if node.kind=="ImageLabel" then
  print(('<path d="M0,%f L%f,0 V%f Z" fill="%s" fill-opacity="%f"/>'):format(h0/2,w0,h0,rgb(node.ImageColor3),1-node.ImageTransparency))
 elseif node.Text then
  local face=if node.Font=="GothamMedium" then 500 else 700
  local fs=node.TextSize*z*.93
  local align=node.TextXAlignment
  local x=if align=="Left" then 0 elseif align=="Right" then w0 else w0/2
  local pos=if align=="Left" then "start" elseif align=="Right" then "end" else "middle"
  local text=node.Text:gsub("</?i>","")
  local italic=if text~=node.Text then " skewX(-10)" else ""
  local ink=if grad then gradient(grad,1) else rgb(node.TextColor3)
  local offset=if node.TextStrokeColor3 then .95*z else 0
  if offset>0 then
   print(('<text transform="translate(%f %f)%s" text-anchor="%s" font-weight="%d" font-size="%f" stroke="#071322" stroke-width="%f" fill="#071322">%s</text>'):format(x,h0/2+fs*.35+offset,italic,pos,face,fs,offset*2,text))
  end
  print(('<text transform="translate(%f %f)%s" text-anchor="%s" font-weight="%d" font-size="%f" fill="%s">%s</text>'):format(x,h0/2+fs*.35,italic,pos,face,fs,ink,text))
 elseif color and alpha>0 then
  local bg=if grad and grad.Color then gradient(grad,alpha) else rgb(color)
  local outline=if stroke then ('stroke="%s" stroke-width="%f" stroke-opacity="%f"'):format(rgb(stroke.Color),stroke.Thickness*z,1-stroke.Transparency) else ""
  print(('<rect width="%f" height="%f" rx="%f" fill="%s" fill-opacity="%f" %s/>'):format(w0,h0,math.min(w0/2,h0/2,corners or 0),bg,if grad then 1 else alpha,outline))
 end
 if node.kind=="ViewportFrame" then
  print(('<image x="%f" y="%f" width="%f" height="%f" xlink:href="Manta.png"/>'):format(-w0*.18,-h0*.21,w0*1.36,h0*1.36))
 end
 for _,c in ipairs(children)do element(c,w0,h0,z)end
 print('</g>')
end
for _,start in ipairs({true,false}) do
 draw(start)
 print('<!-- VIEW -->')
 for _,v in ipairs(screen:GetChildren())do element(v,w,h,1)end
end
rays.reset()
args.phase="Lobby"
args.S=require("../airframes/shared/Shipyard")
args.P=P
args.templates={Manta=Instance.new("Model")}
args.choice="Manta"
deck.show("Garage")
print("<!-- VIEW -->")
for _,v in ipairs(screen:GetChildren()) do element(v,w,h,1) end
'''
)
template = """<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"
  width="1600" height="900" viewBox="0 0 1600 900" font-family="DejaVu Sans, Noto Sans CJK KR, sans-serif">
<image x="0" y="0" width="1600" height="900" xlink:href="BACKGROUND"/>
LAYOUT
<rect x="34" y="837" width="310" height="37" fill="#08172b" fill-opacity=".86" />
<rect x="34" y="837" width="4" height="37" fill="#5cffff"/>
<text x="54" y="861" fill="#f8feff" font-size="14" font-weight="700" letter-spacing="2">v0.15  /  BLENDER + HUD</text>
</svg>"""
with NamedTemporaryFile(mode="w", dir="scripts", suffix=".luau") as f:
    f.write(source)
    f.flush()
    views = subprocess.check_output([".tools/luau", f.name], text=True).split("<!-- VIEW -->")
for shot, bg, view in (
    ("Garage", Path("../v015_review/Launch.jpg"), views[3]),
    ("Start", Path("../v015_review/Launch.jpg"), views[1]),
    ("HUD", art / "Copper-v0.15.jpg", views[2]),
):
    assert bg.is_file(), bg
    svg = template.replace("LAYOUT", view).replace("BACKGROUND", bg.name)
    if shot=="Garage":
        svg=svg.replace('<image x="0" y="0" width="1600" height="900" xlink:href="Launch.jpg"/>','<rect width="1600" height="900" fill="#142437"/>')
    if "--html" in sys.argv:
        html = '<!DOCTYPE html><meta charset="utf-8"><title>OVERDRIVE</title><body style="margin:0">'
        bg.with_name(shot + "-Preview.html").write_text(html + svg + "</body>")
    with NamedTemporaryFile(mode="w", dir=bg.parent, suffix=".svg") as f:
        f.write(svg)
        f.flush()
        rendered = subprocess.check_output(["inkscape", f.name, "--export-type=png", "--export-filename=-"])
        subprocess.run(["convert", "png:-", "-quality", "93", art / (shot + "-v0.15.jpg")], input=rendered, check=True)
