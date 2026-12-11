"""Build only the candidate's social hub; 1 stud units, persisted 12-component transforms."""
import json,math
from pathlib import Path
parts=[]
def slab(name,x,y,z,w,h,d,col,mat='Metal',turn=0,kind='Part',solid=True,children=None):
 a=math.radians(turn);c,s=math.cos(a),math.sin(a)
 p=dict(Anchored=True,CanCollide=solid,Size=[w,h,d],CFrame=[8400+x,y,z,c,0,s,0,1,0,-s,0,c],Color=[v/255 for v in col],Material=mat)
 if kind=='SpawnLocation':p.update(Neutral=True,Duration=0)
 o=dict(Name=name,ClassName=kind,Properties=p)
 if children:o['Children']=children
 parts.append(o)
metal=(47,65,83);dark=(28,39,52);mint=(75,226,209);amber=(255,172,64);pale=(192,209,213)
slab('Apron',0,-1,0,128,2,88,metal)
slab('Arrival',0,.10,21,20,.2,9,pale,'Metal',kind='SpawnLocation')
for side in (-1,1):
 slab('Walkway'+str(side),side*48,.06,0,20,.12,77,(65,86,101))
 slab('Parapet'+str(side),side*63.5,2,0,1,4,88,dark)
 for j in range(5):
  z=-36+j*18
  slab(f'Rib{side}_{j}',side*57,8,z,2.4,16,2.6,pale)
  slab(f'Beacon{side}_{j}',side*55.6,9,z,.38,7,1.2,mint,'Neon',solid=False)
 slab('Edge'+str(side),0,2,43.5*side,128,4,1,dark)
for j in range(5):
 slab(f'Crossbeam{j}',0,17,-36+j*18,116,1.6,2.7,metal)
for x in (-52,-28,28,52):slab('Skylight'+str(x),x,18.2,0,6,.45,82,(83,123,138),'Glass')
for i in range(12):
 for side in (-1,1):slab(f'Runway{side}_{i}',side*10,.12,33-i*6,1.1,.22,3.7,mint if i%3 else amber,'Neon',solid=False)
for name,x,tint,text in [('Garage',-32,amber,'02   /   기체 차고'),('Play',32,mint,'01   /   경기 출격')]:
 slab(name+'Pad',x,.28,-8,23,.56,17,dark)
 slab(name+'Console',x,2,-12,12,4,3,metal,children=[dict(ClassName='ProximityPrompt',Name=name,Properties=dict(ActionText='열기',ObjectText=text,MaxActivationDistance=12,RequiresLineOfSight=False,HoldDuration=0))])
 slab(name+'Top',x,4.25,-12,13,.5,3.6,tint,'Neon')
# Maintenance cradles and two unmanned static display hulls. No Humanoids or simulated lobby users.
for side in (-1,1):
 x,z=side*44,-28
 slab(f'Cradle{side}',x,.8,z,18,1.6,13,dark)
 slab(f'Keel{side}',x,3.4,z,5,2.4,11,metal)
 slab(f'Nose{side}',x,3.3,z+6,4.9,2.1,5.5,pale,turn=180,kind='WedgePart')
 slab(f'Canopy{side}',x,5,z-.4,3.8,1.8,5.8,(55,117,137),'Glass',kind='WedgePart')
 for wing in (-1,1):
  slab(f'Foil{side}_{wing}',x+wing*4.3,3.1,z-1,2.6,.8,8,pale,turn=wing*20,kind='WedgePart')
  slab(f'Pod{side}_{wing}',x+wing*4.8,3.4,z-3.8,2.5,1.9,4.2,metal)
  slab(f'Port{side}_{wing}',x+wing*4.8,3.5,z-6,1.9,1.1,.3,amber if side==-1 else mint,'Neon')
def sign(name,x,y,z,w,h,text):
 slab(name,x,y,z,w,h,.8,dark,children=[dict(Name='Display',ClassName='SurfaceGui',Properties={'Face':'Back','CanvasSize':[900,220]},Children=[dict(Name='Type',ClassName='TextLabel',Properties={'Size':{'UDim2':[[1,0],[1,0]]},'Text':text,'TextScaled':True,'Font':'GothamBold','TextColor3':[.81,.97,.98],'BackgroundTransparency':1})])])
sign('Concourse',0,10,-40,49,5,'F I L A M E N T    /    FLIGHT DECK')
sign('LeftBay',-32,7,-17,17,3,'02  /  차고');sign('RightBay',32,7,-17,17,3,'01  /  출격')
Path('deck/editor/FlightDeck.model.json').write_text(json.dumps({'ClassName':'Model','Children':parts},ensure_ascii=False,indent=1)+'\n')
