"""An enclosed passenger deck. All panels are editable, no uploaded assets."""
from pathlib import Path
import math, json, random, sys
from math import sin,cos,pi
R=random.Random(8023)
kids=[]
palette={'ink':'10192C','base':'21334B','silver':'98ADC1','snow':'DCE4ED','panel':'3A526B','glass':'153452','sea':'4DECDC','sun':'FFA24E','space':'060C20','blue':'328ACD','peach':'EF8055','moon':'FFD6A0','star':'CCDFFF'}
def add(name,color,x,y,z,w,h,d,angle=0,solid=False,neon=False,shape=None,yaw=0):
 c,s=cos(angle),sin(angle)
 a,b=cos(yaw),sin(yaw)
 mat=[a*c,-a*s,b,s,c,0,-b*c,b*s,a]
 props=dict(Anchored=True,CanCollide=solid,CanTouch=False,CanQuery=solid,Size=[w,h,d],CFrame=[16000+x,y,z]+[round(q,7) for q in mat],
 Color=[round(int(palette[color][i:i+2],16)/255,6) for i in (0,2,4)],Material='Neon' if neon else 'SmoothPlastic' if color in ('space','peach','moon','blue') else 'Metal',CastShadow=not neon)
 if shape: props['Shape']=shape
 o=dict(Name=name+'_%03d'%len(kids),ClassName='Part',Properties=props)
 kids.append(o)
 return o
def disc(name,color,x,y,z,r,thick,**kw):
 return add(name,color,x,y,z,thick,r*2,r*2,shape='Cylinder',yaw=pi/2,**kw)
def label(o,caption):
 o['Children']=[dict(Name="Display",ClassName='SurfaceGui',Properties=dict(Face="Back",CanvasSize=[720,110],SizingMode='FixedSize',LightInfluence=0,MaxDistance=85),Children=[dict(Name='Label',ClassName='TextLabel',Properties=dict(BackgroundTransparency=1,Size={'UDim2':[[1,0],[1,0]]},Font="GothamBold",Text=caption,TextColor3=[.91,.98,1],TextSize=71))])]
def lit(o):
 o.setdefault('Children',[]).append(dict(Name="SoftFill",ClassName='PointLight',Properties=dict(Brightness=.82,Color=o['Properties']['Color'],Range=14,Shadows=False)))
add('Deck','ink',0,-.75,0,76,1.5,57,solid=True)
add('Overhead','ink',0,25,0,76,2,57,solid=True)
add('Aft','panel',0,12,28,76,26,2,solid=True)
for s in (-1,1):
 add('Hull','panel',37*s,12,0,2,26,58,solid=True)
 add('Spine','silver',s*12,23.4,0,1.2,1.5,54)
 add('Strip','sea',s*11,22.7,0,.48,.23,54,neon=True)
 add('Locker','ink',s*22,9,26,21,18,2)
 add('AftLight','sea',s*22,15,24.9,18,.22,.3,neon=True)
 for j in range(4):
  add('Bay','base',s*(14+5*j),7.7,24.7,4.6,13.5,.8)
  add('BayKey','sun',s*(14+5*j),10,24.2,1,.44,.22,neon=True)
 for j in range(4):
  z=21-j*13
  add('Rib','base',s*35,11,z,2,23,1.6)
  add('Rib','silver',s*31,20,z,2,12,1.6,s*.79)
  add('CabinLight','snow',s*29.8,19.6,z,1.01,7,1.62,s*.79,neon=True)
  add('Vent','ink',s*35.8,10,z-4.3,.9,9,6.5)
  for l in range(2):
   add('Fin','panel',s*35.22,8+l*4,z-4.3,.32,1,6)
 color='sea' if s<0 else 'sun'
 add('Path','base',s*19,.016,0,33,.032,54)
 add('Guidance',color,s*8,.065,-9,.16,.07,33,neon=True)
 add('Runner','panel',s*4.6,.058,0,5,.06,54)
 add('Brake','silver',s*7.55,.08,0,.12,.06,54)
 add('Guide',color,s*13.5,.08,7.5,11,.09,.15,neon=True)
 add('Guide',color,s*19,.08,4.25,.15,.09,6.6,neon=True)
 for j in range(7):
  z=22-j*7
  add('Notch','silver',s*9,.067,z,1.1,.08,.28)
  add('DeckSeam','ink',s*4.6,.099,z,5.05,.04,.13)
 for j in range(5):
  add('Ceiling','base',s*6.1,23.6,20-j*10,9.3,1.2,9.55)
  add('Louver','silver',s*4,22.94,19.8-j*10,3,.11,.34)
 add('Chair','ink',s*25,1,13,12,2,5,solid=True)
 add('Seat','silver',s*25,2.1,13,12.4,.5,4.8)
 add('Cushion','base',s*25,3.4,15,12,3,1,solid=True)
 color='sea' if s<0 else 'sun'
 x=s*19
 for r,y,h,tint in [(7.5,.34,.65,'ink'),(7.3,.75,.17,color),(7,.92,.3,'silver'),(6.2,1.1,.15,'panel')]:
  add('Projection',tint,x,y,-9,h,2*r,2*r,angle=pi/2,neon=tint==color,shape='Cylinder',solid=False)
 add('Plinth','ink',x,1.5,0,8,3,2,solid=True)
 label(add('Sign','ink',x,2.23,1.05,8.8,1.68,.21),'G   /   GARAGE' if s<0 else 'P   /   RACE')
 for u in [-1,1]:
  add('Foot','silver',x+u*4.1,1.16,.1,.55,2.25,2,-u*.24)
  add('Bar',color,x+u*4.15,2.23,1.2,.18,1.5,.12,neon=True)
 add('Lower',color,x,1.33,1.18,8.72,.11,.11,neon=True)
 for j in range(3):
  add('Chevron',color,x-1.05+j,0.11,5,.38,.1,1.9,yaw=s*.48,neon=True)
 lit(add('Glow',color,x,1.23,-9,.4,.15,.4,neon=True))
 panel=add('Console',color,x,3.12,0,8,.25,2.1,neon=True)
 key='Garage' if s<0 else 'Play'
 panel['Name']=key+'Console'
 panel['Children']=[dict(Name=key,ClassName='ProximityPrompt',Properties=dict(ActionText='열기',ObjectText='기체 선택   /   G' if s<0 else '개인 스피드전   /   P',MaxActivationDistance=10,RequiresLineOfSight=False,HoldDuration=0))]
add('Airlock','ink',0,7,26,18,14,2)
for s in [-1,1]:
 add('Door','silver',s*3.9,6.2,24.98,7.6,12.4,.3)
 add('Latch','base',s*4,7,24.65,6.5,1.5,.5)
 add('Light','sun',s*8,6,24.9,.3,11,.2,neon=True)
add('Brow','base',0,22,-26,76,5,4,solid=True)
add('Sill','panel',0,1.5,-26,76,3,4,solid=True)
add('Rim','sea',0,3.08,-24.3,73,.14,.24,neon=True)
label(add('FlightBanner','ink',0,20.75,-23.5,24,3.4,1),'A P E X    /    0 1')
for s in (-1,1):
 color='sea' if s<0 else 'sun'
 add('Lintel',color,s*17,20.8,-23.36,9,.22,.25,neon=True)
 for j in range(3):
  add('Flash',color,s*(13.3+1.14*j),20.8,-22.97,.46,2.14,.21,-.46,neon=True)
 add('Knee','base',s*28,16,-25,2,14,3,-s*.86)
 add('KneeLight',color,s*27.75,16,-23.42,.28,12,.23,-s*.86,neon=True)
 add('Baffle','silver',s*30,5.3,-25,10,1.4,3,s*.62)
 add('StepLight',color,s*22,2.5,-23.83,22,.13,.2,neon=True)

for s in (-1,1):
 for x in (17,33):
  add('Mullion','base',x*s,11,-26,1.8,24,2,-s*.24)
  add('Rim','silver',x*s,11,-24.94,.35,24,.1,-s*.24)
pane=add('Glass','glass',0,11,-27,74,24,.38,solid=True)
pane['Properties']['Transparency']=.9
pane['Properties']['CastShadow']=False
add('Backdrop','space',0,20,-250,1250,660,8)
for s in (-1,1):
 add('Backdrop','space',s*199,10,-136,10,650,240)
 add('Backdrop','space',0,127*s,-136,400,6,240)
for j in range(62):
 x,y=R.uniform(-138,138),R.uniform(-25,61)
 size=R.random()**3*1.08+.26
 add('Star','star' if j%4 else 'moon',x,y,-193,size,size,.15,neon=True)
disc('Corona','sun',27,0,-143,44,2,neon=True)
add('Planet','peach',27,0,-141,84,84,84,shape='Ball')
add('Satellite','moon',-39,28,-128,12,12,12,shape='Ball')
add('Twilight','blue',-84,3,-163,29,29,29,shape='Ball')
for j in range(42):
 a=j*2*pi/42
 x,z=68*cos(a),62*sin(a)
 add('Orbit','moon',27+x,1+x*.24+z*.112,-141+z,10.55,.69,3.05,angle=-sin(a)*.24+cos(a)*.112,yaw=-a-pi/2,neon=True)
arrival=add('Arrival','panel',0,.066,13,12,.13,6,solid=True)
arrival.update(Name='Arrival',ClassName='SpawnLocation')
arrival['Properties'].update(Neutral=True,Duration=0)
data='{"ClassName":"Model","Children":[\n'+',\n'.join(json.dumps(k,ensure_ascii=False,separators=(',',':')) for k in kids)+'\n]}\n'
out=Path('apex_s/editor/Cabin.model.json')
if '--check' in sys.argv:assert data==out.read_text()
else:out.write_text(data)
print('Cabin',len(kids))
