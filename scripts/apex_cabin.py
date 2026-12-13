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
 for j in range(6):
  z=22-j*9
  add('Rib','base',s*35,11,z,2,23,1.6)
  add('Rib','silver',s*31,20,z,2,12,1.6,s*.79)
  add('CabinLight','snow',s*29.8,19.6,z,1.01,7,1.62,s*.79,neon=True)
  add('Vent','ink',s*35.8,10,z-4.3,.9,9,6.5)
  for l in range(4):
   add('Fin','panel',s*35.22,7+l*2,z-4.3,.32,1,6)
 for j in range(12):
  z=24.7-j*4.5
  add('Path','base',s*18.9,.016,z,33,.032,4.38)
  add('Guidance','sea' if s<0 else 'sun',s*9,.065,z,.16,.07,4.2,neon=True)
  add('Notch','silver',s*10,.067,z,.8,.08,.25)
  add('Threshold','panel',s*5,.058,z,5,.06,4.32)
 for j in range(10):
  add('Ceiling','base',s*6.1,23.6,23.6-j*5.2,9.3,1.2,4.9)
 add('Chair','ink',s*25,1,13,12,2,5,solid=True)
 add('Seat','silver',s*25,2.1,13,12.4,.5,4.8)
 add('Cushion','base',s*25,3.4,15,12,3,1,solid=True)
 color='sea' if s<0 else 'sun'
 x=s*19
 for r,y,h,tint in [(7.5,.34,.65,'ink'),(7.3,.75,.17,color),(7,.92,.3,'silver'),(6.2,1.1,.15,'panel')]:
  add('Projection',tint,x,y,-9,h,2*r,2*r,angle=pi/2,neon=tint==color,shape='Cylinder',solid=False)
 add('Plinth','ink',x,1.5,0,8,3,2,solid=True)
 for j in range(3):
  add('Stripe',color,x,2.2+j*.3,1.04,7.4,.08,.1,neon=True)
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
for s in (-1,1):
 for x in (14,32):
  add('Mullion','base',x*s,11,-26,1.8,24,2,-s*.24)
  add('Rim','silver',x*s,11,-24.94,.35,24,.1,-s*.24)
pane=add('Glass','glass',0,11,-27,74,24,.38,solid=True)
pane['Properties']['Transparency']=.9
pane['Properties']['CastShadow']=False
add('Backdrop','space',0,20,-250,1250,660,8)
for s in (-1,1):
 add('Backdrop','space',s*199,10,-136,10,650,240)
 add('Backdrop','space',0,127*s,-136,400,6,240)
for j in range(175):
 x,y=R.uniform(-180,180),R.uniform(-74,99)
 size=R.random()**4*.92+.17
 add('Star','star' if j%4 else 'moon',x,y,-193,size,size,.15,neon=True)
disc('Corona','sun',22,-9,-149,52,3,neon=True)
add('Planet','peach',22,-9,-145,100,100,100,shape='Ball')
add('Satellite','moon',-54,31,-148,17,17,17,shape='Ball')
for j in range(84):
 a=j*2*pi/84
 x,z=84*cos(a),84*sin(a)
 add('Orbit','moon',22+x,-9+x*.27,-145+z,6.7,.87,2.7,angle=-sin(a)*.27,yaw=a+pi/2,neon=True)
arrival=add('Arrival','panel',0,.066,13,12,.13,6,solid=True)
arrival.update(Name='Arrival',ClassName='SpawnLocation')
arrival['Properties'].update(Neutral=True,Duration=0)
data='{"ClassName":"Model","Children":[\n'+',\n'.join(json.dumps(k,ensure_ascii=False,separators=(',',':')) for k in kids)+'\n]}\n'
out=Path('apex/editor/Cabin.model.json')
if '--check' in sys.argv:assert data==out.read_text()
else:out.write_text(data)
print('Cabin',len(kids))
