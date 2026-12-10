"""Run the trial build's real requestWorld closure with a yielding mesh builder and counted roots."""
from pathlib import Path
import tempfile,subprocess
s=Path('expanse/client/Flight.client.luau').read_text()
assert 'last = s\n\trequestWorld(s.course)' in s
old=s[s.index('local desired, loaded, loading, retire'):s.index('news.OnClientEvent:Connect')]
mock="""
local visible=0;local builds=0;local workspace={};local task={};local thread
function task.spawn(f)thread=coroutine.create(f);assert(coroutine.resume(thread))end
local route={};for _,k in ipairs({"Loop","Run","Metro","Fjord"})do route[k]={key=k,geo={},rocks={},venue={theme=if k=="Run" or k=="Loop" then "Copper" else k}}end
local t,T,D,clip,updateTiles,worldReady;local function noop()end;local color=noop;local makeDrive=noop;local redrawMap=noop
local A={forVenue=function()return {landmarks=noop,beacons=noop}end}
local require=function()return {new=noop}end;local script={Parent={}}
local game={GetService=function()return {}end};local Instance={new=function()return {Destroy=function(s)if s.Parent then visible-=1;s.Parent=nil end end}end}
local view={world=function()builds+=1;coroutine.yield();return noop,noop end}
"""
tail="""
requestWorld("Loop");assert(builds==1 and not worldReady);assert(coroutine.resume(thread));visible+=1
requestWorld("Metro");assert(visible==1 and builds==2)
requestWorld("Fjord");assert(visible==1);assert(coroutine.resume(thread));assert(builds==3)
assert(coroutine.resume(thread));visible=1;requestWorld("Loop");assert(coroutine.resume(thread));visible=1
local n=builds;requestWorld("Run");assert(builds==n and worldReady)
print("BASELINE reproduced: lobby selection starts a full build; previous root remains visible through new async build; Loop/Run share rendered identity; no race departure required.")
"""
with tempfile.NamedTemporaryFile(suffix='.luau',mode='w')as f:
 f.write(mock+old+tail);f.flush();subprocess.run(['.tools/luau',f.name],check=True)
