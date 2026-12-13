"""Actual Director + Rooms + Avatars + driving code, deterministic clocks and Roblox service doubles."""
from passage_fixture import literal,run,Path
p=literal('scripts/meridian_room_fixture.py','preamble')
p=p.replace('function(_,fn) cb=fn end,fire','function(_,fn) cb=fn;return {Disconnect=function()cb=nil end} end,Once=function(_,fn)cb=fn end,fire')
start=p.index('local function player');end=p.index('local players=',start)
p=p[:start]+'''local delayed,deferred={},{};local task={defer=function(fn)table.insert(deferred,fn)end,delay=function(n,fn)table.insert(delayed,{clock+n,fn})end}
local function flush()while #deferred>0 do table.remove(deferred,1)()end;for i=#delayed,1,-1 do if clock>=delayed[i][1]then table.remove(delayed,i)[2]()end end end
local Enum={HumanoidDisplayDistanceType={Viewer="Viewer"}};local warn=print
local function player(id)
 local p={UserId=id,Name="pilot"..id,DisplayName="실제ID"..id,CharacterAdded=signal()};table.insert(list,p)
 function p:LoadCharacterAsync()
  if self.Character then self.Character:Destroy()end
  local h={Health=100,Died=signal()};local ch={FindFirstChildOfClass=function()return h end,WaitForChild=function()return h end,Destroy=function(c)c.dead=true end}
  self.Character=ch;self.CharacterAdded.fire(ch)
 end
 return p
end
''' +p[end:]
p+='\nworkspace.WaitForChild=function()return {WaitForChild=function()return "Arrival"end}end;script.Parent.LobbyCapacity={Value=32};script.Parent.Rooms=require("../deck/server/Rooms");script.Parent.Avatars=(function()\n'+Path('deck/server/Avatars.luau').read_text()+'\nend)()\n'
for lib,folder in [('GR_Phase1','src/shared'),('Foundry','candidate/shared'),('Foundry','expanse/shared'),('Foundry','zenith/shared'),('Foundry','plaza/shared')]:
 for f in sorted(Path(folder).glob('*.luau')):
  name='OpenSession' if f.stem=='Session' else f.stem
  p+=f'rs.{lib}.{name}=require("../{folder}/{f.stem}")\n'
p+='rs.Foundry.Routes=require("../plaza/shared/Routes")\nlocal require=function(x)return x end\nlocal function boot()\n'
run(p+Path('zenith/server/Director.server.luau').read_text()+r'''
end;boot()
local cmd,input=remotes[1].OnServerEvent,remotes[2].OnServerEvent
local function ticks(n)for i=1,n do clock+=1/60;heartbeat.fire(1/60);flush()end end
local function op(p,k,v,ctx)clock+=.12;cmd.fire(p,k,v,ctx or (states[p] and states[p].version));flush()end
local function room(p,k,value)local s=states[p];op(p,k,{id=s.roomId,rev=s.revision,value=value})end
local function leave(p)if states[p].stage=="Queue"then room(p,"Leave")else op(p,"Leave",nil,states[p].match)end;assert(states[p].stage=="Lobby" and p.Character)end
local function loaded(p)local s=states[p];op(p,"Ready",s.match,s.ticket)end
local function add(i)local p=player(i);players.PlayerAdded.fire(p);op(p,"Hello");assert(p.Character and p.RespawnLocation=="Arrival" and p.Character:WaitForChild("Humanoid").DisplayName==p.DisplayName);return p end
local function disconnect(p)table.remove(list,table.find(list,p));players.PlayerRemoving.fire(p);flush()end
local ps={};for i=1,10 do ps[i]=add(i)end
local a,b,c,d=table.unpack(ps)
local h=a.Character:WaitForChild("Humanoid");local prev=a.Character;h.Health=0;h.Died.fire();clock+=2.1;flush();flush();assert(a.Character~=prev and prev.dead)
local bchar=b.Character
op(a,"Craft","invented");op(a,"Craft","Tern");assert(states[a].craft=="Sable")
op(a,"Mode","Team");op(a,"Private");local id,code=states[a].roomId,states[a].code;assert(id and code and #states[b].cards==0)
op(b,"Enter",{id=id,rev=states[a].revision});assert(states[b].stage=="Lobby");op(b,"Code",code)
op(c,"Code",code);op(d,"Code",code);assert(states[d].room==4)
local stale={id=id,rev=states[a].revision,value=true};room(a,"Check",true);op(a,"Check",stale);assert(states[a].roster[1].ready)
room(b,"Start");assert(states[b].stage=="Queue");room(a,"Start");assert(states[a].stage=="Queue")
room(a,"Check",false);assert(not states[b].roster[1].ready);leave(a);assert(states[b].host and states[b].room==3)
for _,q in ipairs({b,c,d})do room(q,"Check",true)end;room(b,"Start");assert(states[b].stage=="Queue")
op(a,"Code",code);room(a,"Check",true);room(b,"Start");local match=states[a].match
assert(match and not a.Character and not b.Character and bchar.dead and ps[10].Character);assert(states[a].stage=="Loading")
op(a,"Ready",match,-1);assert(states[a].loaded==0);for _,q in ipairs({a,b,c})do loaded(q)end
ticks(200);assert(not frames[a] and states[d].loaded==3);leave(d);ticks(1);assert(states[a].stage=="Lobby" and a.Character)
print("PASS real avatar lifecycle under fake Character service: shared spawn/name, death retry, loading isolates only entrants, abort/return. Private code, stale version, readiness toggle, odd roster, host transfer.")
local function make(n,mode,k,offset)
 local group={};for i=1,n do group[i]=ps[i+(offset or 0)];op(group[i],"Mode",mode);op(group[i],"Course",k);op(group[i],"Quick")end
 for _,q in ipairs(group)do room(q,"Check",true)end
 if n<8 then room(group[1],"Start")end
 local m=states[group[1]].match;assert(m);for _,q in ipairs(group)do assert(states[q].stage=="Loading" and states[q].match==m);loaded(q)end;ticks(185)
 for _,q in ipairs(group)do assert(states[q].stage=="Race" and #frames[q].poses==n and frames[q].match==m)end
 return group,m
end
for _,scenario in ipairs({{2,"Speed"},{3,"Item"},{4,"Team"},{6,"TeamItem"},{8,"Team"},{8,"TeamItem"}})do
 local n,mode=table.unpack(scenario);local group,m=make(n,mode,"Metro")
 local r=frames[group[1]];local teams={0,0};for _,q in ipairs(r.board)do assert(not q.bot and q.name:find("실제ID"));if q.team then teams[q.team]+=1 end end
 assert(teams[1]==teams[2]);if mode:find("Team")then assert(teams[1]==n/2)end
 local ack=r.ack;input.fire(group[1],ack+2,1,"other");ticks(3);assert(frames[group[1]].ack==ack);input.fire(group[1],ack+1,1,m);ticks(3);assert(frames[group[1]].ack==ack+1)
 for seq=1,100 do input.fire(group[1],ack+1+seq,1,m)end;ticks(6);assert(frames[group[1]].ack<ack+101)
 for _,q in ipairs(group)do leave(q)end;ticks(2)
end
for _,other in ipairs({"Fjord","Loop"})do
 local g1,m1=make(2,"Speed","Fjord");local g2,m2=make(2,"Speed",other,2)
 assert(m1~=m2 and frames[g1[1]].poses[1].id~=frames[g2[1]].poses[1].id)
 op(g2[1],"Leave",nil,m1);assert(states[g2[1]].stage=="Race")
 for _,q in ipairs({a,b,c,d})do leave(q)end;ticks(2)
end
print("PASS 2/3/4/6/8 human rosters, team and team-item balance, no fillers, same/different track match IDs, scoped input/leave, rate limit")
-- Solo hard timeout, successful recovery across the full authoritative race, podium and receipt.
op(a,"Mode","Trial");op(a,"Course","Loop");op(a,"Course","Run");assert(states[a].course=="Loop");op(a,"Quick");local old=states[a].match
clock+=121;ticks(1);assert(states[a].stage=="Lobby" and a.Character)
local before=states[a].profile.credits;op(a,"Quick");op(a,"Ready",old,states[a].ticket);assert(states[a].loaded==0);loaded(a);ticks(4)
local t=rs.Foundry.Routes.build(rs.Foundry.Series.track(rs.Foundry.Course,rs.GR_Phase1.Track,rs.Foundry.Sectors,"Loop"),rs.GR_Phase1.Track)
local seq=frames[a].ack+1
for i=1,14000 do local f=frames[a];local body=f.poses[1];if body.phase=="Finished"then break end
 if i%3==1 then seq+=1;input.fire(a,seq,rs.Foundry.League.pilot({car=f.body,race={next=body.cp}},t,true),f.match)end;ticks(1)
end
local f=frames[a];assert(f.poses[1].laps==1 and f.poses[1].n==12 and f.poses[1].resets==0);assert(f.final and f.board[1].status=="Finished" and f.board[1].finish>0 and f.best==f.board[1].finish and f.reward==f.credits-before and f.reward>0)
ticks(90);assert(frames[a].credits==f.credits);ticks(1100);assert(states[a].stage=="Lobby" and a.Character and states[a].profile.credits==f.credits)
op(a,"Quick");loaded(a);ticks(240);assert(frames[a].ghost and frames[a].match~=f.match);leave(a)
op(a,"Mode","Speed");op(a,"Quick");disconnect(a);assert(#states[b].cards==0)
a=add(1);assert(states[a].profile.credits==f.credits);op(a,"Mode","Practice");op(a,"Quick");loaded(a);ticks(4);assert(#frames[a].board==2);leave(a)
local v=states[a].version;local skin=states[a].profile.skin;op(a,"Shop",{"Skin"},v);op(a,"Shop",{"Skin"},v);assert(states[a].profile.skin==skin%3+1)
-- A real timeout race, no client outcome injection.
op(a,"Mode","Speed");op(a,"Quick");op(b,"Mode","Speed");op(b,"Course",states[a].course);op(b,"Quick");room(a,"Check",true);room(b,"Check",true);room(a,"Start");loaded(a);loaded(b);ticks(4)
disconnect(b);ticks(60*280);assert(frames[a].final and frames[a].reward==0 and frames[a].board[1].status=="DNF" and #frames[a].poses==1)
print("PASS full Plaza trial, credited exactly once, PB/ghost, podium, timed common-lobby return, requeue, profile restoration, disconnect/DNF and receipt replay")
''')
