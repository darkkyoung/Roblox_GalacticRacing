"""Render the actual Luau engine DSP at fixed 170 stud/s; only the output device is doubled."""
import tempfile,subprocess,wave,struct,sys,math,hashlib
from pathlib import Path
pre="""
local cb;local blocks={}
local writer={Space=function()return 800 end,Write=function(_,t)
 local b=t[1];local hex={};for i=0,799 do local v=buffer.readf32(b,i*4);assert(math.abs(v)<.5)
 table.insert(hex,string.format("%04x",math.floor(v*32767)%65536)) end;print(table.concat(hex))
end}
local Instance={new=function(k) if k=="AudioStreamWriter" then return writer else return {Destroy=function()end}end end}
local game={GetService=function()return {} end};local warn=error
local run={Heartbeat={Connect=function(_,f)cb=f;return {Disconnect=function()end}end}}
local function module()
"""
tail="""
end
local engine=module()(run)
for _,m in ipairs({"Cruise","Pulse","Burn"})do
 engine(170,m,1,true);for i=1,90 do cb(1/60)end
end
"""
with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir='scripts') as f:
 f.write(pre+Path('expanse/client/Resonator.luau').read_text()+tail);f.flush();rows=subprocess.check_output(['.tools/luau',f.name],text=True).splitlines()
assert len(rows)==270
blocks=[]
for r in rows:
 assert len(r)==3200
 blocks.append(struct.pack('<800H',*struct.unpack('>800H',bytes.fromhex(r))))
pcm=b''.join(blocks)
for i,name in enumerate(['cruise','pulse','sustain']):
 samples=struct.unpack('<72000h',pcm[i*144000:(i+1)*144000]);rms=math.sqrt(sum(s*s for s in samples)/len(samples))/32768
 assert .025<rms<.18
 print(name, '48kHz PCM RMS',round(rms,5))
if '--write' in sys.argv:
 with wave.open('production/Engine-Audition.wav','wb') as w:w.setparams((1,2,48000,0,'NONE',''));w.writeframes(pcm)
else:
 with wave.open('production/Engine-Audition.wav','rb') as w:assert w.getframerate()==48000 and w.readframes(w.getnframes())==pcm
