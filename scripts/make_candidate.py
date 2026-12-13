"""Serialize an EDITABLE starter garage in the disposable project only."""
from pathlib import Path
import json,math
P=Path;child=[]
def block(name,pos,size,col,angle=0,cl='Part',mat='Metal'):
 c,s=math.cos(angle),math.sin(angle)
 child.append({'Name':name,'ClassName':cl,'Properties':{'Size':size,'CFrame':[*pos,c,0,s,0,1,0,-s,0,c],'Color':[v/255 for v in col],'Material':mat,'Anchored':True,'CanCollide':False,'CanTouch':False,'CanQuery':False}})
blue=[44,63,70];lamp=[64,239,210];gold=[233,150,65];white=[213,210,183]
block('Apron',[0,-2,0],[105,3,86],blue);block('Flight plinth',[-6,.25,0],[17,.7,16],[75,87,85])
for i in range(10):
 for d in [-1,1]:
  block(f'Bay{i}_{d}',[i*6-28,0,d*9],[3,.1,.3],gold,mat='Neon')
for i in range(5):
 x=i*12-27;block('Spine'+str(i),[x,6,-17],[1.25,14,2],blue);block('Beacon'+str(i),[x,11,-15.9],[.8,2,.3],lamp,mat='Neon')
block('Lintel',[-3,13,-17],[53,2.2,2],blue);block('Architectural light',[-3,11.8,-16.6],[48,.16,1],lamp,mat='Neon')
for d in [-1,1]:
 block('Wing'+str(d),[-6+d*2,3,8],[1,.6,4],white,.23*d,'WedgePart');block('Thruster'+str(d),[-6+d*1.6,3,9.5],[.6,.25,.3],lamp,mat='Neon')
block('Model study',[-6,3,7.8],[2.4,.85,6],blue,0,'WedgePart')
P('candidate/editor/Garage.model.json').write_text(json.dumps({'ClassName':'Model','Children':child},separators=(',',':')))
tree={'$className':'DataModel','Workspace':{'$className':'Workspace','FoundryGarage':{'$path':'candidate/editor/Garage.model.json'}},'ReplicatedStorage':{'GR_Phase1':{'$path':'src/shared'},'Foundry':{'$path':'candidate/shared'}},'ServerScriptService':{'Foundry':{'$path':'candidate/server','CandidateOnly':{'$className':'BoolValue','$properties':{'Value':True}}}},'StarterPlayer':{'StarterPlayerScripts':{'Foundry':{'$path':'candidate/client','CandidateOnly':{'$className':'BoolValue','$properties':{'Value':True}}}}},'Lighting':{'$className':'Lighting','$properties':{'Ambient':[.36,.39,.42],'OutdoorAmbient':[.47,.46,.44],'Brightness':2,'ClockTime':16.4,'FogEnd':2200,'FogStart':700,'FogColor':[.59,.48,.42]}}}
P('foundry.project.json').write_text(json.dumps({'name':'FILAMENT | Orbital Foundry | Studio Candidate','tree':tree},indent=2)+'\n')
