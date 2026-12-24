"""Exercise the actual rendering and audio modules without a Studio renderer."""
from pathlib import Path
from passage_fixture import literal,run

def source(name):
    return Path('overdrive/client' if name=='Mixer' else 'v015/client',name+'.luau').read_text()

# Texture-enabled and gradient fallbacks. A 256 x 24 texture is shared across all rays.
run(literal('scripts/camera_fx_fixture.py','pre').split('local function loadFx()')[0]+r"""
local ok,mask=true,nil
local service={CreateEditableImage=function(_,opts)
	if not ok then return nil end
	assert(opts.Size[1]==256 and opts.Size[2]==24)
	mask=Instance.new("EditableImage")
	function mask:WritePixelsBuffer(_,_,bytes)
		assert(buffer.len(bytes)==24576)
		local function alpha(x,y) return buffer.readu8(bytes,4*(y*256+x)+3) end
		assert(alpha(0,1)==0 and alpha(255,1)>200 and alpha(160,12)==255)
	end
	return mask
end}
local game={GetService=function(_,k)assert(k=="AssetService") return service end}
local Content={fromObject=function(i)return i end}
local function loadFx()
"""+source('SpeedFX')+r"""
end
for _,mode in ipairs({true,false}) do
	ok=mode
	made={}
	local fx=loadFx().new({})
	local layer=made[1]
	local cam={}
	assert(fx.attach(cam) and not fx.attach(cam))
	local n=#made
	local post=made[n]
	assert(post.ClassName=="BlurEffect")
	for _,size in ipairs({{1280,720},{390,844},{2560,720}}) do
    layer.AbsoluteSize={X=size[1],Y=size[2]}
    for _,state in ipairs({"Cruise","Draft","Pad","Launch","Boost","Wreck"}) do
		for frame=1,60 do
			fx.draw(1/60,1,1,true,true,false,state,.45,{air=frame>40})
			local rays=0
			for _,p in ipairs(made) do
				if p~=layer and not p.dead and p.Visible then
					rays+=1
					assert(p.ClassName==(if mode then "ImageLabel" else "Frame"))
					if mode then assert(p.ImageContent==mask) end
					assert(p.Size[1]>0 and p.Size[2]>0 and p.Rotation==p.Rotation)
                    local a=math.rad(p.Rotation)
                    local x,y=p.Position[1],p.Position[2]
                    assert(p.AnchorPoint[1]==.5 and p.AnchorPoint[2]==.5)
                    local vx,vy=math.cos(a)*p.Size[1]/2,math.sin(a)*p.Size[1]/2
                    local function edge(dx,dy) return math.max(math.abs((x+dx)/size[1]-.5),math.abs((y+dy)/size[2]-.5)) end
                    assert(edge(vx,vy)>.50 and edge(-vx,-vy)<.50 and edge(-vx,-vy)>.20)
				end
			end
			if state=="Wreck" then assert(not layer.Visible) else
				assert(rays==({Cruise=14,Draft=34,Pad=72,Launch=84,Boost=96})[state])
			end
			assert(#made==n)
		end
	end
 end
	fx.draw(.01,1,1,false,true,false,"Boost",0)
	assert(not post.Enabled and post.Size==0 and layer.Visible)
	fx.draw(.01,1,1,true,false,false,"Boost",0)
	assert(post.Enabled and not layer.Visible)
	fx.reset()
	assert(not post.Enabled and post.Size==0 and not layer.Visible)
	fx.attach({})
	assert(post.dead)
	fx.destroy()
	assert(layer.dead and (not mode or mask.dead))
end
print("PASS pooled 96-ray texture and fallback paths, independent toggles, camera disposal")
""")

run(literal('scripts/tour_scene_fixture.py','pre').split('local n={}')[0]+r"""
local function seq(...)return {...}end
local NumberSequence={new=seq}
local NumberSequenceKeypoint=NumberSequence
local ColorSequence=NumberSequence
local workspace={}
local made={}
local Instance={new=function(k)
	local o={kind=k,Destroy=function(s)s.dead=true end,Clear=function(s)s.cleared=true end}
	table.insert(made,o)
	return o
end}
local function load()
"""+source("Flux")+r"""
end
local S=require("../airframes/shared/Shipyard")
local f=load().new()
local roots={}
for _,name in ipairs(S.ids) do
	local m={PrimaryPart={}}
	local socket=S.sockets[name]
	table.insert(roots,m)
	f.mount(m,socket)
	local function length()
		local count,span=0,0
		for _,o in ipairs(made) do
			if o.kind=="Beam" and o.Name=="IonEnvelope" and o.Parent==m.PrimaryPart then
				local p=o.Attachment0.Position
				assert(o.Enabled and p.Y==-.12 and math.abs(p.X)==socket[1] and p.Z==socket[2])
				local hits=0
				for _,pt in ipairs(S.ship(name).v) do
					if math.abs(pt[3]-p.Z)<.00001 and math.abs(pt[1]-p.X)<.41 and math.abs(pt[2]-p.Y)<.41 then hits+=1 end
				end
				assert(hits>=4,name)
				count+=1
				span+=o.Attachment1.Position.Z-p.Z
			end
		end
		assert(count==2)
		return span/2
	end
	f.jet(m,.20,"None",false)
	local base=length()
	f.jet(m,1,"Boost",false)
	local ratio=length()/base
	assert(ratio>6 and ratio<8)
end
local n=#made
local q={x=0,z=0,speed=170,vx=170,vz=0,air=false}
local function road(x,z)return x*.1+z*.2 end
local function count(kind)
	local total=0
	for _,o in ipairs(made) do if o.Name==kind and o.Transparency<1 then total+=1 end end
	return total
end
for _,kind in ipairs({"Land","Wreck","Scrape","Return"}) do
	f.burst(v(0,2,0),kind)
	f.ground(1/60,q,1,road,"Copper",false)
	assert(count("Pulse")>=6)
	for i=1,90 do f.ground(1/60,q,1,road,"Copper",false) end
	assert(count("Pulse")==0 and count("Shockfront")==0 and count("GroundFlow")>=10)
end
q.air=true
f.ground(1/60,q,1,road,"Copper",false)
assert(count("GroundFlow")==0)
assert(#made==n)
f.reset()
for _,o in ipairs(made) do if o.kind=="Beam" or o.kind=="Trail" then assert(not o.Enabled) end end
f.releaseAll()
f.destroy()
assert(made[1].dead)
print("PASS six hull sockets, dual jets 6–8x length, trail + ground + four bursts, fixed pools")
""")

run(r"""
local bank={}
local folder={Destroy=function(s)s.dead=true end}
local Instance={new=function(k)
 if k=="Folder"then return folder elseif k=="EqualizerSoundEffect"then return {HighGain=0} end
 assert(k=="Sound")
 local s={Playing=false,IsLoaded=true,PlaybackLoudness=0,Stop=function(v)v.Playing=false end,Play=function(v)v.Playing=true end}
 table.insert(bank,s)
 return s
end}
local game={GetService=function(_,name)assert(name=="SoundService");return {}end}
local warn=function()end
local function mixer()
"""+source('Mixer')+r"""
end
local tick
local con={Disconnect=function(s)s.dead=true end}
local run={Heartbeat={Connect=function(_,f)assert(not tick);tick=f;return con end}}
local rs={FindFirstChild=function()return nil end}
local m=mixer().new(run,rs)
local s={}
for _,v in ipairs(bank)do s[v.Name]=v end
m.drive(0,"Cruise",false,false,"Metro",false,0,0,96)
for i=1,20 do tick(.06)end
assert(s.Turbine.Playing and s.Engine.PlaybackSpeed>1)
m.drive(170,"Cruise",true,false,"Metro")
for i=1,20 do tick(.06)end
local cruise=s.Slipstream.Volume
m.drive(170,"Draft",true,false,"Metro",false,0,1)
for i=1,20 do tick(.06)end
assert(s.Slipstream.Volume>cruise*1.5)
for _,name in ipairs({"Boost","Pad","Launch"})do
 m.drive(240,name,true,false,"Metro")
 m.cue("Boost")
 tick(.06)
 assert(s.Boost.Playing and s.Thump.Volume>0 and s.Burn.Playing and s.Burn.Volume>0)
end
m.drive(0,"Wreck",true,false,"Metro")
for i=1,30 do tick(.06)end
assert(not s.Burn.Playing and not s.Engine.Playing)
for _,name in ipairs({"Wreck","Scrape","Land","Return","Bad"}) do m.cue(name);tick(.03);assert(s[name].Volume>0)end
m.mute()
tick(.1)
for _,v in ipairs(bank)do assert(v.Volume==0)end
m.defaults()
m.drive(0,"Cruise",false,false,"Garage")
for i=1,30 do tick(.06)end
assert(not s.Metro.Playing and not s.Turbine.Playing)
s.Engine.IsLoaded=false
tick(8.5)
assert(s.Engine.SoundId=="rbxasset://sounds/action_falling.mp3")
m.destroy()
assert(con.dead and folder.dead)
print("PASS mixer signals, one clock, countdown, draft, launch/pad/manual, impact, mute, built-in fallback")
""")
