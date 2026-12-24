"""Exercise the real Director against in-memory Studio and persistence service adapters."""
from passage_fixture import Path, run

run(r'''
local function event()
 local cb
 return {Connect=function(_,f) cb=f end, send=function(...) return cb(...) end}
end
local function boot(localStudio)
 local records, sent = {}, {}
 local ids,calls=0,0
 local outage=false
 local data={UpdateAsync=function(_,k,fn)
  calls+=1
  if outage then error("test unavailable") end
  local nextRecord=fn(records[k])
  if nextRecord then records[k]=nextRecord end
  return nextRecord
 end}
 local bus={OnServerEvent=event(),FireClient=function(_,p,kind,code,payload)
   sent[kind]={p,code,payload}
 end}
 local players={PlayerAdded=event(),PlayerRemoving=event(),GetPlayers=function()return {}end}
 local rs={Heartbeat=event(),IsStudio=function()return localStudio end}
 local lib={Circuit=require("../v023/shared/Circuit"),Pilot=require("../v021/shared/Pilot"),
  Market=require("../v021/shared/Market"),Contact=require("../overdrive/shared/Contact"),
  Ignition=require("../overdrive/shared/Ignition"),Tune=require("../src/shared/Tune"),Signal=bus}
 local services={Players=players,RunService=rs,ReplicatedStorage={WaitForChild=function() return lib end},
 HttpService={GenerateGUID=function() ids+=1 return tostring(ids) end},
 DataStoreService={GetDataStore=function(_,key) assert(key=="RedwashProfiles_023" and not localStudio) return data end}}
 local script={Parent={Heat=require("../v021/server/Heat"),Wake=require("../overdrive/server/Wake")}}
 local game={GameId=11,GetService=function(_,s)return assert(services[s])end,BindToClose=function(self,f)self.close=f end}
 local task={spawn=function(f,...)f(...)end,wait=function()end}
 local function require(x)return x end
 local function warn()end
 local function director()
'''+Path("v023/server/Director.server.luau").read_text()+r'''
 end
 director()
 assert(players.CharacterAutoLoads==false)
 local user={UserId=40,DisplayName="Pilot"}
 local function send(...)bus.OnServerEvent.send(user,...)end
 local function info()
  send("Profile")
  return sent.Profile[3]
 end
 players.PlayerAdded.send(user)
 assert(info().data.cr==12500 and info().localOnly==localStudio)
 send("Join",1,"Sable",{1,3},true)
 send("Join",4,"Vector",{1,3},true)
 assert(not sent.Queue)
 send("Buy","Iris")
 send("Buy","Iris")
 send("Equip","Iris")
 send("Upgrade","Iris",0)
 assert(info().data.cr==7700)
 send("Join",4,"Iris",{1,3},true)
 assert(sent.Queue[3].route==4)
 send("Buy","Aurora")
 assert(info().data.cr==7700)
 send("Leave",sent.Queue[2])
 assert(sent.Lobby)
 players.PlayerRemoving.send(user)
 if localStudio then
  assert(calls==0 and next(records)==nil)
  return
 end
 local key="pilot/40"
 assert(records[key].data.cr==7700)
 players.PlayerAdded.send(user)
 assert(info().data.craft=="Iris" and info().data.levels.Iris==1)
 send("Buy","Aurora")
 outage=true
 rs.Heartbeat.send(46)
 assert(records[key].data.cr==7700)
 outage=false
 rs.Heartbeat.send(46)
 assert(records[key].data.cr==6500)
 records[key].writer="new session"
 send("Buy","Ember")
 rs.Heartbeat.send(46)
 assert(info().localOnly and records[key].data.cr==6500)
 players.PlayerRemoving.send(user)
 outage=true
 players.PlayerAdded.send(user)
 assert(info().localOnly)
 outage=false
 game.close()
 assert(records[key].data.cr==6500)
end
boot(true)
boot(false)
print("PASS Director Studio isolation, route and ownership admission, trade lock, reconnect, retry, stale writer, outage fallback")
''')
