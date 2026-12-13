"""Original additive synthesis; no downloaded samples, IDs, speech or music."""
import math,struct,wave
from pathlib import Path
for name,seconds,f0,f1 in [('Launch',.42,245,880),('Gate',.15,510,780),('Finish',.68,392,784),('Boost',.55,165,410)]:
 rate=22050;phase=0;out=bytearray()
 for i in range(int(rate*seconds)):
  t=i/rate;u=t/seconds;freq=f0*(f1/f0)**u;phase+=2*math.pi*freq/rate
  env=min(1,t/.015)*min(1,(seconds-t)/.07)*math.exp(-1.5*u)
  v=env*(math.sin(phase)+.2*math.sin(2*phase)+.06*math.sin(3*phase));out+=struct.pack('<h',int(11500*v))
 with wave.open(str(Path('art')/(name+'.wav')),'wb') as w:w.setparams((1,2,rate,0,'NONE','not compressed'));w.writeframes(out)
