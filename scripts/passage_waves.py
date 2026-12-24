"""Original, editable 24 kHz PCM score and racing stems. No samples, IDs, or network."""
import math as m,random,struct,wave,zipfile,io
from pathlib import Path
src={'Engine':(2,110,165),'Burn':(2,73,88),'Copper':(3,43,51),'Metro':(3,60,120),'Fjord':(3,82,96),'Music':(6,220,220),'Gate':(.22,450,720),'Test':(.45,440,660),'Count':(.25,330,330),'UI':(.12,660,880),'Boost':(.52,82,400),'Launch':(.55,110,520),'Impact':(.44,100,42),'Land':(.23,83,46),'Finish':(.82,330,880)}
dst=Path('passage/audio');dst.mkdir(exist_ok=True,parents=True)
with zipfile.ZipFile(dst/'Passage-Stems.zip','w',zipfile.ZIP_DEFLATED) as z:
 for name,(dur,a,b) in src.items():
  rng=random.Random(110);n=round(24000*dur);p=0;wind=0;data=bytearray()
  for i in range(n):
   t=i/24000;u=i/n;f=a+(b-a)*(u if dur<1 else .5-.5*m.cos(2*m.pi*u))
   if name=='Music':f=220*2**([0,4,7,11,2,5,9,7][int(u*8)%8]/12)
   p+=2*m.pi*f/24000;wind=.89*wind+.11*rng.uniform(-1,1)
   x=.55*m.sin(p)+.23*m.sin(2*p)+.12*m.sin(3*p)
   if name in ('Fjord','Copper','Metro','Impact','Land','Burn'):x=.23*x+wind*(1.1 if name=='Metro' else 2.1)
   env=min(1,t/.028,(dur-t)/.055)*(m.exp(-2*u) if dur<1 else .85)
   data+=struct.pack('<h',int(max(-.95,min(.95,x*env)) * 23000))
  buf=io.BytesIO()
  with wave.open(buf,'wb')as w:w.setparams((1,2,24000,0,'NONE',''));w.writeframes(data)
  zi=zipfile.ZipInfo(name+'.wav');zi.compress_type=zipfile.ZIP_DEFLATED;z.writestr(zi,buf.getvalue())
