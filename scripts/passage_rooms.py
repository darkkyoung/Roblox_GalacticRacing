from passage_fixture import *
path='scripts/meridian_room_fixture.py'
p=literal(path,'preamble')
for lib,folder in [('GR_Phase1','src/shared'),('Foundry','candidate/shared'),('Foundry','expanse/shared')]:
 for f in sorted(Path(folder).glob('*.luau')):
  name='OpenSession' if folder=='expanse/shared' and f.stem=='Session' else f.stem
  p+=f'rs.{lib}.{name}=require("../{folder}/{f.stem}")\n'
p+='rs.Foundry.Routes=require("../passage/shared/Routes")\nlocal require=function(x)return x end\nlocal function boot()\n'
tail=literal(path,'tail').replace('local function act(p,op,v) clock+=.11;cmd.fire(p,op,v) end','''local auto=false
local function act(p,op,v) clock+=.11;cmd.fire(p,op,v)
 if auto and (op=="Join" or op=="Start") then for _,x in ipairs(list)do local s=states[x];if s and s.stage=="Loading" then cmd.fire(x,"Ready",s.match)end end;heartbeat.fire(1/60) end end''')
tail=tail.replace('ticks(200);','''for i,p in ipairs(ps) do assert(states[p].stage=="Loading");cmd.fire(p,"Ready",if i==8 then "obsolete" else states[p].match)end
 ticks(240);for _,p in ipairs(ps)do assert(states[p].stage=="Loading" and not frames[p])end
 cmd.fire(ps[8],"Ready",states[ps[8]].match);auto=true;ticks(200);''',1)
tail=tail.replace('rs.Foundry.Sectors.prepare(rs.Foundry.Course.build(rs.GR_Phase1.Track,true))','rs.Foundry.Routes.build(rs.Foundry.Series.track(rs.Foundry.Course,rs.GR_Phase1.Track,rs.Foundry.Sectors,"Run"),rs.GR_Phase1.Track)')
tail+='''
auto=false;local four={}
for i=1,4 do local a=player(i+10);four[i]=a;players.PlayerAdded.fire(a);act(a,"Hello");act(a,"Mode","Team");act(a,"Join")end
act(four[1],"Start");local obsolete=states[four[1]].match;assert(states[four[4]].stage=="Loading")
act(four[4],"Leave");ticks(2);for _,a in ipairs(four)do assert(states[a].stage=="Lobby");act(a,"Join")end
act(four[1],"Start");for _,a in ipairs(four)do act(a,"Ready",obsolete)end
clock+=121;ticks(2);for _,a in ipairs(four)do assert(states[a].stage=="Lobby");act(a,"Join")end
act(four[1],"Start");for i,a in ipairs(four)do assert(states[a].stage=="Loading");if i<4 then act(a,"Ready",states[a].match)end end
ticks(180);assert(not frames[four[1]]);act(four[4],"Ready",states[four[4]].match);ticks(200)
for _,a in ipairs(four)do assert(states[a].stage=="Race" and #frames[a].poses==4)end
print("PASS 2/4/8 roster barriers; stale readiness ignored, timeout/departure abort, retry; real Director/clock and route integration, service doubles")
'''
run(p+Path('passage/server/Director.server.luau').read_text()+tail)
