from passage_fixture import *
run(r'''
local bank={};local folder={Destroy=function(s)s.dead=true end}
local Instance={new=function(k)
 if k=="Folder"then return folder elseif k=="EqualizerSoundEffect"then return {HighGain=0} end;assert(k=="Sound")
 local s={Playing=false,IsLoaded=true,PlaybackLoudness=0,Stop=function(v)v.Playing=false end,Play=function(v)v.Playing=true end};table.insert(bank,s);return s end}
local game={GetService=function(_,name)assert(name=="SoundService");return {}end};local warn=function()end
local function mixer()
'''+Path('zenith/client/Mixer.luau').read_text()+r'''
end
local tick;local con={Disconnect=function(s)s.dead=true end}
local run={Heartbeat={Connect=function(_,f)assert(not tick);tick=f;return con end}}
local rs={FindFirstChild=function()return {FindFirstChild=function(_,k)
 if k=="Engine" then return {IsA=function()return true end,SoundId="rbxassetid://7"}end end}end}
local m=mixer().new(run,rs);local s={};for _,v in ipairs(bank)do s[v.Name]=v end
assert(#bank==17 and s.Engine.SoundId=="rbxassetid://7");s.Engine.IsLoaded=false;tick(.1);tick(8.01)
assert(s.Engine.SoundId=="rbxasset://sounds/action_falling.ogg")
tick(8.01);assert(s.Engine.SoundId=="rbxasset://sounds/action_falling.mp3");s.Engine.IsLoaded=true
m.drive(190,"Burn",true,false,"Copper");m.cue("Test");tick(.1);assert(s.Engine.Playing and s.Copper.Volume>0 and s.Burn.Volume>0 and s.Test.Volume>0)
for _,k in ipairs({"Master","Engine","SFX","Ambience","Music"})do m.adjust(k,999);assert(m.levels[k]==100)end
tick(.1);assert(s.Music.Playing);m.adjust("SFX",-999);m.cue("Test");tick(.1)
assert(s.Test.Volume==0 and s.Burn.Volume==0 and s.Engine.Volume>0 and s.Copper.Volume>0 and s.Music.Volume>0)
m.adjust("Engine",-999);tick(.1);assert(s.Engine.Volume==0 and s.Copper.Volume>0)
m.adjust("Master",-999);tick(.1);for _,v in ipairs(bank)do assert(v.Volume==0)end
m.defaults();m.mute();tick(.1);for _,v in ipairs(bank)do assert(v.Volume==0)end
m.mute();m.drive(200,"Cruise",true,false,"Metro");for i=1,30 do tick(.06)end
assert(not s.Copper.Playing and s.Metro.Playing and not s.Burn.Playing);local old=s.Metro.Volume
m.drive(100,"Cruise",true,true,"Metro");for i=1,30 do tick(.06)end;assert(s.Metro.Volume<old*.6)
m.drive(175,"Cruise",true,false,"Metro");for i=1,24 do tick(.07)end
local flight=s.Slipstream.Volume;local thrust=s.Turbine.PlaybackSpeed
m.drive(175,"Pulse",true,false,"Metro");for i=1,14 do tick(.06)end
assert(s.Turbine.PlaybackSpeed>thrust+.22)
m.drive(175,"Cruise",true,false,"Metro",true,-117)
for i=1,15 do tick(.06)end
assert(s.Slipstream.Volume>flight*2 and s.Slipstream.Playing)
m.drive(0,"Cruise",false,false,"Garage");for i=1,30 do tick(.06)end;assert(not s.Metro.Playing and not s.Slipstream.Playing and not s.Turbine.Playing)
s.Test.IsLoaded=false;m.cue("Test");tick(9);assert(string.find(m.status(),"누락 1"));m.destroy();assert(con.dead and folder.dead)
print("PASS actual Sound mixer with device doubles: 17 voices/one clock, custom load timeout/builtin/legacy, gains, mute, 0/100, venue crossfade, covered route, garage, diagnostics and teardown (not audible output)")
''')
