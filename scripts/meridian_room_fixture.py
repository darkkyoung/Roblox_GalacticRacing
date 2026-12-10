"""Exercise the actual Studio server handler graph with in-process Luau event adapters."""
from pathlib import Path
import subprocess,tempfile
root=Path(__file__).resolve().parents[1]
preamble=r'''
local clock=0;local actual=os;local os={clock=function() return clock end}
local function signal()
 local cb;return {Connect=function(_,fn) cb=fn end,fire=function(...) if cb then cb(...) end end}
end
local list={};local states,frames={},{};local remotes={}
local function player(id)local p={UserId=id};table.insert(list,p);return p end
local players={PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function()return list end}
local heartbeat=signal();local idx=0
local rs={GR_Phase1={},Foundry={}};function rs:WaitForChild(k)return self[k] end
local svc={RunService={IsStudio=function()return true end,Heartbeat=heartbeat},ReplicatedStorage=rs,Players=players,HttpService={GenerateGUID=function() idx+=1;return tostring(idx) end}}
local game={GetService=function(_,k)return svc[k] end};local workspace={GetServerTimeNow=function()return clock end}
local script={Parent={FindFirstChild=function()return true end,GetAttribute=function()return nil end}}
local Instance={new=function(kind)
 local v={OnServerEvent=signal()};function v:FireClient(p,d) if self.Name=="State" then states[p]=d else frames[p]=d end end
 if kind=="RemoteEvent" then table.insert(remotes,v) end;return v end}
'''
for lib,path in [('GR_Phase1','src/shared'),('Foundry','candidate/shared')]:
 for p in sorted((root/path).glob('*.luau')):
  preamble+=f'rs.{lib}.{p.stem}=require("../{path}/{p.stem}")\n'
for p in sorted((root/'expanse/shared').glob('*.luau')):
 preamble+=f'rs.Foundry.{"OpenSession" if p.stem=="Session" else p.stem}=require("../expanse/shared/{p.stem}")\n'
preamble+='local require=function(x)return x end\nlocal function boot()\n'
tail=r'''
end
boot()
local cmd,input=remotes[1].OnServerEvent,remotes[2].OnServerEvent
local function act(p,op,v) clock+=.11;cmd.fire(p,op,v) end
local ps={};for i=1,8 do local p=player(i);ps[i]=p;players.PlayerAdded.fire(p);act(p,"Hello");assert(states[p].stage=="Lobby");act(p,"Mode","TeamItem");act(p,"Join");end
local function ticks(n)for k=1,n do clock+=1/60;heartbeat.fire(1/60)end end
ticks(200);for _,p in ipairs(ps) do assert(states[p].stage=="Race" and #frames[p].poses==8 and frames[p].match==frames[ps[1]].match)end
local teams={0,0};for _,s in ipairs(frames[ps[1]].poses) do teams[s.team]+=1 end;assert(teams[1]==4 and teams[2]==4)
act(ps[2],"Join");assert(states[ps[2]].stage=="Race")
input.fire(ps[1],1,900);input.fire(ps[1],2,{x=120});ticks(6);assert(frames[ps[1]].ack==-1)
input.fire(ps[1],2,1);input.fire(ps[1],2,2);ticks(5);assert(frames[ps[1]].ack==2 and frames[ps[1]].body.vx~=0)
players.PlayerRemoving.fire(ps[8]);ticks(4);assert(#frames[ps[1]].poses==7)
local p=ps[8];players.PlayerAdded.fire(p);act(p,"Hello");act(p,"Course","Run");act(p,"Join");ticks(3)
assert(#frames[p].poses==1 and frames[p].match~=frames[ps[1]].match)
local Track=rs.Foundry.Sectors.prepare(rs.Foundry.Course.build(rs.GR_Phase1.Track,true));local seq=0
for i=1,12000 do local packet=frames[p];local s=packet.poses[1];if s.phase=="Finished" then break end
 if i%3==1 then seq+=1;input.fire(p,seq,rs.Foundry.League.pilot({car=packet.body,race={next=s.cp}},Track,true))end;ticks(1)
end
assert(frames[p].poses[1].phase=="Finished");local credits=frames[p].credits;assert(credits>0);ticks(120);assert(frames[p].credits==credits)
act(p,"Leave");assert(states[p].stage=="Lobby" and states[p].profile.credits==credits);players.PlayerRemoving.fire(p);players.PlayerAdded.fire(p);act(p,"Hello");assert(states[p].profile.credits==credits)
act(p,"Course","Run");act(p,"Join");ticks(240);assert(frames[p].ghost and #frames[p].poses==1)
act(p,"Leave");act(p,"Mode","Practice");act(p,"Join");ticks(6);assert(#frames[p].poses==2)
act(p,"Leave");act(p,"Mode","Survey");act(p,"Join");ticks(240);assert(frames[p].mode=="Survey" and #frames[p].poses==1 and frames[p].credits==credits);act(p,"Leave");assert(states[p].profile.credits==credits)

-- Select the new maps through actual handlers; same mode/grade but different venues never start together.
local p1,p2,p3=ps[5],ps[6],ps[7]
for _,k in ipairs({p1,p2,p3}) do act(k,"Leave");act(k,"Mode","Rank")end
act(p1,"Course","Metro");act(p2,"Course","Fjord");act(p3,"Course","Metro");act(p1,"Craft","Vector");act(p2,"Craft","Manta")
for _,k in ipairs({p1,p2,p3})do act(k,"Join") end
act(p1,"Start");ticks(12);assert(frames[p1].course=="Metro" and frames[p1].match==frames[p3].match and #frames[p1].poses==2 and frames[p1].cfg.class=="Iris" and states[p2].stage=="Queue")
act(p2,"Leave");act(p2,"Mode","Trial");act(p2,"Join");ticks(12);assert(frames[p2].course=="Fjord" and frames[p2].match~=frames[p1].match and frames[p2].cfg.class=="Tern")
print("PASS actual Director handlers under synthetic services: 8 join, 4:4, replay rejection, disconnect, concurrent solo sprint, ordered finish, single reward, reload, ghost retry, practice-only opponent")
'''
with tempfile.NamedTemporaryFile(dir=root/'scripts',suffix='.luau',mode='w') as f:
 f.write(preamble+(root/'expanse/server/Director.server.luau').read_text()+tail);f.flush();subprocess.run([root/'.tools/luau',f.name],cwd=root,check=True)
