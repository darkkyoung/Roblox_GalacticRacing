local run = game:GetService("RunService")
local players = game:GetService("Players")
local uis = game:GetService("UserInputService")
local rs = game:GetService("ReplicatedStorage")
local me = players.LocalPlayer
local lib = rs:WaitForChild("Apex")
local panel = Instance.new("ScreenGui")
panel.Name = "RedwashHUD"
panel.ResetOnSpawn = false
panel.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
panel.Parent = me:WaitForChild("PlayerGui")
local Market = require(lib:WaitForChild("Market"))
local L = game:GetService("Lighting")
local V = Vector3.new
local CF = CFrame
local C = require(lib:WaitForChild("Circuit"))
local K = require(lib:WaitForChild("Kit"))
local S = require(lib:WaitForChild("Shipyard"))
local P = require(lib:WaitForChild("Pilot"))(require(lib:WaitForChild("Tune")), require(lib:WaitForChild("Contact")))
local bus = lib:WaitForChild("Signal")
local function module(name)
	return require(script.Parent:WaitForChild(name))
end
local Hull, World, Rig, Console = module("HullView"), module("World"), module("ChaseRig"), module("Console")
-- Film effects fill the physical viewport. Keep the cockpit controls in their safe area.
local edgeScreen = Instance.new("ScreenGui")
edgeScreen.Name = "HybridEdges"
edgeScreen.IgnoreGuiInset = true
edgeScreen.ScreenInsets = Enum.ScreenInsets.None
edgeScreen.ClipToDeviceSafeArea = false
edgeScreen.DisplayOrder = -1
edgeScreen.ResetOnSpawn = false
edgeScreen.Parent = me:WaitForChild("PlayerGui")
local fx, flux, audio = module("SpeedFX").new(edgeScreen), module("Flux").new(), module("Mixer").new(run, rs)
local Ignition = require(lib:WaitForChild("Ignition"))
local Film = module("Film")
local backdrop = module("Backdrop").new(edgeScreen)
backdrop.show(true, false)
local function finish(model, skin)
	local spec = Market.index[skin]
	if not spec or spec.tab ~= 2 or not spec.item[4] then
		return
	end
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") and (part.Name == "enamel" or part.Name == "gold" or part.Name == "porcelain") then
			part.Color = Color3.fromRGB(table.unpack(spec.item[if part.Name == "gold" then 5 else 4]))
		end
	end
end
local key = Enum.KeyCode
local layout = {
	gas = key.W,
	brake = key.S,
	left = key.A,
	right = key.D,
	drift = key.LeftShift,
	boost = key.LeftControl,
	reset = key.R,
	slotQ = key.Q,
	slotE = key.E,
}
local o = {
	input = uis,
	Film = Film,
	Market = Market,
	profile = Market.new(),
	finish = finish,
	backdrop = backdrop,
	localOnly = true,
	loaded = false,
	quality = 1,
	kit = { 1, 3 },
	stock = table.create(#P.items, 3),
	edit = 1,
	screen = panel,
	audio = audio,
	P = P,
	S = S,
	C = C,
	id = me.UserId,
	phase = "Lobby",
	route = 4,
	craft = "Sable",
	choice = "Sable",
	templates = {},
	distant = {},
	geometry = {},
	cam = 1,
	lines = true,
	shake = true,
	blur = true,
	default = layout,
	bind = table.clone(layout),
	order = { "gas", "brake", "left", "right", "drift", "boost", "reset", "slotQ", "slotE" },
	names = {
		gas = "가속",
		brake = "감속 · 후진",
		left = "좌회전",
		right = "우회전",
		drift = "드리프트",
		boost = "부스터",
		reset = "복귀",
		slotQ = "장비 1",
		slotE = "장비 2",
	},
}
local loading = Instance.new("TextLabel")
loading.AnchorPoint = Vector2.new(0.5, 0.5)
loading.Position = UDim2.fromScale(0.5, 0.78)
loading.Size = UDim2.fromOffset(396, 50)
loading.BackgroundColor3 = Color3.fromRGB(11, 23, 39)
loading.TextColor3 = Color3.fromRGB(97, 246, 224)
loading.TextSize = 17
loading.Parent = panel
for i, id in ipairs(S.ids) do
	loading.Text = ("v0.23    /    기체 준비    %d  ·  6     %s"):format(i, id)
	local data = S.ship(id)
	o.geometry[id] = { v = data.v }
	local m, mode = Hull.build(id, data)
	o.templates[id] = m
	if mode == "Native" then
		o.distant[id] = Hull.distant(id, S.distant(id))
	end
	print("[Galactic Racing v0.23]", id, mode)
end
loading:Destroy()
local function refresh()
	backdrop.show(o.phase == "Lobby" or o.phase == "Queue" or o.phase == "Load", false)
end
local camera = workspace.CurrentCamera
camera.CameraType = Enum.CameraType.Scriptable
camera.CFrame = CF.lookAt(V(0, 6, 16), V(0, 4, 0))
camera.Focus = CF.new(0, 4, 0)
local saved = { L.ClockTime, L.FogStart, L.FogEnd, L.FogColor, L.OutdoorAmbient, L.Ambient, L.Brightness }
local Canyon = module("Canyon")
local canyon
local gradeFX = {}
local function clearGrade()
	for _, effect in ipairs(gradeFX) do
		effect:Destroy()
	end
	table.clear(gradeFX)
end
local function redwashGrade()
	clearGrade()
	-- Owned client effects, not global assets. Clean them up with the race.
	local color = Instance.new("ColorCorrectionEffect")
	color.Name = "RedwashGrade"
	color.TintColor = Color3.fromRGB(255, 247, 236)
	color.Contrast = 0.06
	color.Saturation = 0.02
	color.Brightness = -0.017
	color.Parent = L
	table.insert(gradeFX, color)
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "RedwashBloom"
	bloom.Intensity = 0.014
	bloom.Size = 11
	bloom.Threshold = 1.85
	bloom.Parent = L
	table.insert(gradeFX, bloom)
	local rays = Instance.new("SunRaysEffect")
	rays.Name = "DesertRays"
	rays.Intensity = 0.012
	rays.Spread = 0.83
	rays.Parent = L
	table.insert(gradeFX, rays)
	local haze = Instance.new("Atmosphere")
	haze.Name = "RedwashDust"
	haze.Color = Color3.fromRGB(234, 189, 148)
	haze.Decay = Color3.fromRGB(159, 112, 90)
	haze.Haze = 2.12
	haze.Glare = 0.045
	haze.Density = 0.346
	haze.Offset = 0.06
	haze.Parent = L
	table.insert(gradeFX, haze)
	local ok, grade = pcall(function()
		local g = Instance.new("ColorGradingEffect")
		g.TonemapperPreset = Enum.TonemapperPreset.Default
		g.Parent = L
		return g
	end)
	if ok then
		table.insert(gradeFX, grade)
	end
end
local serial, route, world, latest, sim, rig, localRow, position
local actors, held, others = {}, {}, {}
local accum, since, lastMask, sendAge, serverTick, offset, angle = 0, 0, 0, 0, 0, V(0, 0, 0), 0
local ui
local obscured = {}
local effects = {}
local quality, loadAvg = false, 1 / 60
local masks = { gas = 1, brake = 2, left = 4, right = 8, drift = 16, boost = 32, reset = 64 }
local function clear()
	table.clear(obscured)
	table.clear(effects)
	flux.reset()
	for _, m in pairs(actors) do
		m:Destroy()
	end
	if canyon then
		canyon.destroy()
		canyon = nil
	end
	if world then
		world:Destroy()
	end
	world, route, latest, sim, localRow = nil, nil, nil, nil, nil
	table.clear(held)
	table.clear(others)
	table.clear(actors)
	fx.reset()
	flux.reset()
	flux.releaseAll()
	clearGrade()
	L.ClockTime, L.FogStart, L.FogEnd, L.FogColor, L.OutdoorAmbient, L.Ambient, L.Brightness = table.unpack(saved, 1, 7)
	audio.drive(0, "Cruise", false, false, "Garage")
	camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 70
	if me.Character then
		camera.CameraSubject = me.Character:FindFirstChildOfClass("Humanoid")
	end
end
o.leave = function()
	if serial then
		bus:FireServer("Leave", serial)
	end
end
o.supply = function()
	if o.phase == "Lobby" then
		bus:FireServer("Supply", 0)
	end
end
o.join = function()
	if o.phase ~= "Lobby" then
		return
	end
	if o.stock[o.kit[1]] == 0 or o.stock[o.kit[2]] == 0 then
		ui.show("Gear")
		return
	end
	if not o.loaded or o.pending then
		return
	end
	bus:FireServer("Join", 4, o.craft, table.clone(o.kit), o.solo)
end
o.solo = #players:GetPlayers() == 1
o.trade = function(op, id, rank)
	if o.loaded and not o.pending and o.phase == "Lobby" then
		o.pending = true
		bus:FireServer(op, id, rank)
	end
end
ui = Console.new(o)
refresh()
local function keyboard(io, processed)
	if io.UserInputType ~= Enum.UserInputType.Keyboard or uis:GetFocusedTextBox() then
		return
	end
	local k = io.KeyCode
	if ui.key(k) then
		return
	end
	if processed and o.phase ~= "Frame" then
		return
	end
	if k == key.G then
		o.toggle("Garage")
	elseif k == key.P then
		o.toggle("Play")
	elseif k == key.K then
		o.toggle("Settings")
	elseif o.phase == "Frame" and (k == o.bind.slotQ or k == o.bind.slotE) then
		if not processed and not ui.active() and latest and latest.phase == "Race" and not held[k] then
			bus:FireServer("Use", serial, if k == o.bind.slotQ then "Q" else "E")
		end
		held[k] = true
	elseif o.phase == "Result" and k == key.Return then
		o.leave()
	else
		held[k] = true
	end
end
uis.InputBegan:Connect(keyboard)
uis.InputEnded:Connect(function(io)
	held[io.KeyCode] = nil
end)
uis.WindowFocusReleased:Connect(function()
	table.clear(held)
end)
local arrows = { gas = key.Up, brake = key.Down, left = key.Left, right = key.Right }
local function readMask()
	if ui.active() or uis:GetFocusedTextBox() then
		table.clear(held)
		return 0
	end
	local mask = 0
	for _, k in ipairs(o.order) do
		local alias = arrows[k]
		if alias then
			for _, other in pairs(o.bind) do
				if other == alias then
					alias = nil
					break
				end
			end
		end
		if masks[k] and (held[o.bind[k]] or (o.bind[k] == layout[k] and alias and held[alias])) then
			mask += masks[k]
		end
	end
	return mask
end
local function build(code, data)
	clear()
	o.phase = "Load"
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CF.lookAt(V(0, 6, 16), V(0, 4, 0))
	camera.Focus = CF.new(0, 4, 0)
	ui.show(nil)
	Film.releasePortraits()
	refresh()
	local t = C.get(data.route)
	route = t
	ui.setup(t)
	ui.status(t.spec.name .. "    /    서킷 준비", "전원 로딩이 끝나면 출발합니다")
	local folder = Instance.new("Folder")
	world = folder
	folder.Name = "ApexRoute"
	local function alive()
		return world == folder and serial == code and o.phase == "Load"
	end
	local ok, result = pcall(World.build, t, K, folder, alive, function(n)
		if alive() then
			ui.status(t.spec.name .. "    /    서킷 준비", "모델 조립 중     " .. n)
		end
	end)
	if not alive() then
		return
	end
	if not ok then
		warn(result)
		o.leave()
		return
	end
	folder.Parent = workspace
	print("[Galactic Racing v0.23]", t.spec.theme, result)
	L.ClockTime = 16.55
	L.FogStart = if result == "Native" then 380 else 420
	L.FogEnd = if result == "Native" then 740 else 2170
	local col = K.palette(t.id).sky
	L.FogColor = Color3.fromRGB(math.floor(col / 65536), math.floor(col / 256) % 256, col % 256)
	L.OutdoorAmbient = if t.id == 2 then Color3.fromRGB(128, 154, 193) else Color3.fromRGB(160, 161, 178)
	if t.id == 4 then
		L.Ambient = Color3.fromRGB(84, 76, 84)
		L.OutdoorAmbient = Color3.fromRGB(154, 139, 133)
		L.Brightness = 1.75
		redwashGrade()
		local fxOK, scenery = pcall(Canyon.new, world, t, S, Hull, finish)
		if fxOK then
			canyon = scenery
		else
			warn("[v0.23] Canyon detail unavailable", scenery)
		end
	end
	local q = t.sample(-14)
	camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CF.lookAt(V(q.x - q.dx * 46, q.y + 22, q.z - q.dz * 46), V(q.x, q.y + 5, q.z))
	rig = Rig.new()
	lastMask, sendAge, accum, offset, angle, serverTick = 0, 1, 0, V(0, 0, 0), 0, 0
	ui.status(t.spec.name .. "    /    준비 완료", "다른 플레이어 대기 중")
	bus:FireServer("Ready", code)
end
local function receive(data)
	if not world then
		return
	end
	if o.phase ~= "Frame" then
		o.phase = "Frame"
		backdrop.show(false, false)
		ui.show(nil)
	end
	local first = not latest or latest.phase ~= data.phase
	if first and data.phase == "Race" then
		audio.cue("Launch")
		accum = 0
	elseif data.phase == "Count" and (first or math.ceil(latest.time) ~= math.ceil(data.time)) then
		audio.cue("Count")
	end
	since = 0
	local keep = {}
	for j, q in ipairs(data.list) do
		keep[q.id] = true
		if q.id == me.UserId then
			localRow = q
			position = j
			if first and data.phase == "Race" and q.start == "Bad" then
				audio.cue("Bad")
			end
			local old = sim
			sim = P.copy(q)
			-- Reconcile to the server, then predict the unacknowledged frames and damp small corrections.
			if not first and data.phase == "Race" and old and old.epoch == q.epoch and not q.finish then
				local lead = math.clamp(serverTick - data.tick, 0, 7)
				for _ = 1, lead do
					P.step(route, sim, lastMask)
				end
				serverTick = data.tick + lead
				local diff = V(old.x - sim.x, old.y - sim.y, old.z - sim.z)
				if diff.Magnitude < 20 then
					offset += diff
					angle += math.atan2(math.sin(old.yaw - sim.yaw), math.cos(old.yaw - sim.yaw))
				else
					offset = V(0, 0, 0)
					angle = 0
				end
			else
				serverTick = data.tick
				offset = V(0, 0, 0)
				angle = 0
				if first or (old and old.epoch ~= q.epoch) then
					Rig.reset(rig)
				end
			end
		else
			local a = others[q.id]
			others[q.id] = { from = if a and a.to.epoch == q.epoch then a.to else q, to = q }
		end
	end
	for id in pairs(others) do
		if not keep[id] then
			others[id] = nil
			effects[id] = nil
		end
	end
	for id, m in pairs(actors) do
		if not keep[id] then
			flux.release(m)
			m:Destroy()
			actors[id] = nil
			effects[id] = nil
			others[id] = nil
		end
	end
	latest = data
end
bus.OnClientEvent:Connect(function(kind, code, data)
	if kind == "Profile" then
		o.pending = false
		o.loaded = true
		o.profile = data.data
		o.craft = o.profile.craft
		o.localOnly = data.localOnly
		if o.phase == "Lobby" then
			ui.sync(data.message)
		end
	elseif kind == "Inventory" then
		o.stock = data
		ui.refreshStock()
	elseif kind == "Queue" then
		serial = code
		o.phase = "Queue"
		ui.show(nil)
		ui.status(
			C.routes[data.route].name .. "    /    " .. data.size .. "명 참가",
			if data.time
				then "출격까지 " .. math.ceil(data.time) .. "초"
				else "같은 서킷을 선택할 플레이어를 기다리는 중"
		)
	elseif serial == code then
		if kind == "Load" then
			task.spawn(build, code, data)
		elseif kind == "Frame" then
			receive(data)
		elseif kind == "Result" then
			o.phase = "Result"
			o.results = data.list
			o.reward, o.record = data.reward or 0, data.record
			audio.drive(0, "Cruise", false, false, "Garage")
			audio.cue("Finish")
			fx.reset()
			flux.reset()
			ui.show("Result")
		elseif kind == "Lobby" then
			serial = nil
			o.phase = "Lobby"
			clear()
			refresh()
			ui.show(nil)
			if o.retry then
				o.retry = false
				o.join()
			end
			if data ~= "" then
				ui.sync(data)
				warn("[Galactic Racing v0.23]", data)
			end
		end
	end
end)
bus:FireServer("Profile")
local function actor(q, x, y, z, yaw, pitch, bank)
	local m = actors[q.id]
	local mine = q.id == o.id
	local distance = if mine then 0 else (x - sim.x) ^ 2 + (z - sim.z) ^ 2
	local e = effects[q.id]
	if not e then
		e = { epoch = q.epoch, lastSound = -1, age = -1, crashed = false }
		effects[q.id] = e
	end
	local function burst(event)
		if distance < 210 ^ 2 then
			flux.burst(V(x, y, z), event)
		end
		if mine then
			audio.cue(event)
		end
	end
	-- Edge-trigger visuals after interpolation. Repeated snapshots do not replay the blast.
	if q.wreck > 0 then
		if not e.crashed then
			burst("Wreck")
		end
		e.crashed = true
	elseif e.epoch ~= q.epoch or e.crashed then
		if q.shield > 0 then
			burst("Return")
		end
		e.epoch = q.epoch
	end
	if q.wreck == 0 then
		e.crashed = false
	end
	if q.wreck > 0 or distance > 750 ^ 2 then
		if m and m.Parent then
			flux.jet(m, 0, "None", true)
			m.Parent = nil
		end
		return
	end
	if mine then
		if q.boost > 0 and q.kind ~= e.kind and q.age > e.lastSound + 0.16 then
			audio.cue("Boost")
			e.lastSound = q.age
		end
		if q.land > 0 and not e.landed then
			burst("Land")
		end
		if q.collision and not e.touch and q.impact > 10 and q.age > e.age + 0.25 then
			burst("Scrape")
			e.age = q.age
		end
		e.kind, e.touch, e.landed = q.kind, q.collision, q.land > 0
	end
	-- Only Native benefits from a second LOD. Hysteresis avoids rebuilding at the boundary.
	local small = not mine and o.distant[q.craft] ~= nil and distance > (if e.small then 172 ^ 2 else 218 ^ 2)
	if m and e.small ~= small then
		flux.release(m)
		m:Destroy()
		m = nil
		e.halo, e.bubble, e.tint = nil, nil, nil
	end
	if not m then
		e.small = small
		local template = if small then o.distant[q.craft] else o.templates[q.craft]
		m = template:Clone()
		m.Name = "Pilot_" .. q.id
		actors[q.id] = m
		finish(m, q.skin)
		local trail = Market.index[q.trail]
		flux.mount(m, S.sockets[q.craft], trail and trail.item[4])
		m.Parent = world
		if q.id ~= o.id then
			local tag = Instance.new("BillboardGui")
			tag.Size = UDim2.fromOffset(144, 24)
			tag.StudsOffset = V(0, 3, 0)
			tag.MaxDistance = 160
			local text = Instance.new("TextLabel")
			text.Size = UDim2.fromScale(1, 1)
			text.Text = q.name
			text.TextSize = 15
			text.BackgroundTransparency = 0.4
			text.BackgroundColor3 = Color3.fromRGB(10, 18, 31)
			text.TextColor3 = Color3.fromRGB(223, 255, 255)
			text.Parent = tag
			tag.Parent = m.PrimaryPart
		end
	end
	if not m.Parent then
		m.Parent = world
	end
	local effect = if q.phase > 0
		then 5
		elseif q.blink > 0 then 2
		elseif q.blocked > 0 then 6
		elseif q.guard > 0 or q.shield > 0 then 1
		elseif q.anchor > 0 then 4
		elseif q.pulse > 0 then 3
		else 0
	if effect ~= e.tint then
		if e.halo then
			e.halo:Destroy()
			e.halo = nil
		end
		if e.bubble then
			e.bubble:Destroy()
			e.bubble = nil
		end
		if effect > 0 then
			local hue = ({
				Color3.fromRGB(48, 213, 255),
				Color3.fromRGB(218, 197, 255),
				Color3.fromRGB(255, 123, 59),
				Color3.fromRGB(106, 255, 163),
				Color3.fromRGB(185, 100, 255),
				Color3.fromRGB(255, 255, 255),
			})[effect]
			local halo = Instance.new("Highlight")
			halo.DepthMode = Enum.HighlightDepthMode.Occluded
			halo.FillColor = hue
			halo.OutlineColor = hue
			halo.Parent = m
			e.halo = halo
			if effect == 1 or effect == 6 then
				local bubble = Instance.new("Part")
				bubble.Name = "ShieldShell"
				bubble.Anchored = true
				bubble.CanCollide = false
				bubble.CanTouch = false
				bubble.CanQuery = false
				bubble.CastShadow = false
				bubble.Shape = Enum.PartType.Ball
				bubble.Material = Enum.Material.Neon
				bubble.Color = hue
				bubble.Size = V(9, 6, 13.4)
				bubble.Transparency = 0.86
				bubble.CFrame = m:GetPivot()
				bubble.Parent = m
				e.bubble = bubble
			end
		end
		if effect == 5 or e.tint == 5 then
			for _, child in ipairs(m:GetDescendants()) do
				if child:IsA("BasePart") then
					child.LocalTransparencyModifier = if effect == 5 then 0.57 else 0
				end
			end
		end
		e.tint = effect
	end
	if e.halo then
		e.halo.FillTransparency = 0.68 + 0.15 * math.sin(q.age * 14)
	end
	if e.bubble then
		e.bubble.Transparency = if effect == 6
			then 0.98 - 0.36 * q.blocked / 0.55
			else 0.87 + 0.05 * math.cos(q.age * 9)
	end
	if mine then
		if (q.usedQ and not e.usedQ) or (q.usedE and not e.usedE) then
			audio.cue(if q.blink > 0 then "Warp" else "Gear")
		end
		if q.blocked > 0 and not e.block then
			audio.cue("Guard")
		end
		e.usedQ, e.usedE, e.block = q.usedQ, q.usedE, q.blocked > 0
	end
	local p = V(x, y, z)
	local transform = CF.lookAt(p, p + V(math.cos(yaw), 0, math.sin(yaw))) * CF.Angles(pitch, 0, bank)
	m:PivotTo(transform)
	if canyon then
		canyon.actor(q, transform, mine)
	end
	if e.bubble then
		e.bubble.CFrame = transform
	end
	flux.jet(m, if q.boost > 0 then 1 else q.speed / 850, q.kind, quality or distance > 165 ^ 2)
end

local profileWait = 0
local function render(dt)
	if o.phase == "Lobby" then
		if not o.loaded or o.pending then
			profileWait += dt
			if profileWait >= 4 then
				profileWait = 0
				bus:FireServer("Profile")
			end
		else
			profileWait = 0
		end
		ui.animate(dt)
	end
	if not latest or not sim or o.phase ~= "Frame" then
		return
	end
	camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	loadAvg += (math.min(dt, 0.09) - loadAvg) * math.min(1, dt * 1.25)
	if o.quality == 2 then
		quality = true
	elseif o.quality == 3 then
		quality = false
	elseif loadAvg > 1 / 34 then
		quality = true
	elseif loadAvg < 1 / 46 then
		quality = false
	end
	for i = 2, 3 do
		if gradeFX[i] and gradeFX[i].Enabled == quality then
			gradeFX[i].Enabled = not quality
		end
	end
	local bits = readMask()
	since += dt
	sendAge += dt
	if sendAge > 0.083 or (bits ~= lastMask and sendAge >= 0.018) then
		lastMask = bits
		sendAge = 0
		bus:FireServer("Keys", serial, bits)
	end
	local racing = latest.phase == "Race"
	if racing and not localRow.finish then
		accum += math.min(dt, 0.16)
		while accum >= P.dt do
			P.step(route, sim, bits)
			serverTick += 1
			accum -= P.dt
		end
	end
	local q = table.clone(sim)
	if not racing then
		local lead = math.floor(math.min(since, 0.05, latest.time) / P.dt)
		for _ = 1, lead do
			Ignition.rev(q, bits)
		end
	end
	offset *= math.exp(-dt * 13)
	angle *= math.exp(-dt * 13)
	local ahead = if racing and not sim.finish then accum else 0
	q.x += offset.X + q.vx * ahead
	q.z += offset.Z + q.vz * ahead
	q.y += offset.Y + (if q.air then q.vy else q.speed * math.sin(q.pitch)) * ahead
	q.yaw += angle
	World.focus(world, q.x, q.z, q.age + ahead)
	if racing and not q.finish and q.wreck == 0 and not q.bridge then
		for _, m in ipairs(route.movers) do
			local dist = (m.d - q.d) % route.length
			local nextEvent = q.d + dist
			if dist < math.max(75, q.speed * 0.88) and (not effects.warning or nextEvent > effects.warning + 0.1) then
				effects.warning = nextEvent
				audio.cue("Alert" .. m.style)
			end
		end
		for _, l in ipairs(route.lanes) do
			local n = (l.from - q.d) % route.length
			if n < 190 and (not effects.door or q.d + n > effects.door + 0.1) then
				effects.door = q.d + n
				audio.cue(
					if l.kind == "Gate" and not route.shutter(q.age + n / math.max(1, q.speed)) then "Lock" else "Gate"
				)
			end
		end
	end
	actor(q, q.x, q.y, q.z, q.yaw, q.pitch, q.bank)
	for _, pair in pairs(others) do
		local a, b = pair.from, pair.to
		local f = math.clamp(since / math.max(P.dt, b.age - a.age), 0, 1)
		local function lerp(k)
			return a[k] + f * (b[k] - a[k])
		end
		actor(
			b,
			lerp("x"),
			lerp("y"),
			lerp("z"),
			a.yaw + f * math.atan2(math.sin(b.yaw - a.yaw), math.cos(b.yaw - a.yaw)),
			lerp("pitch"),
			lerp("bank")
		)
	end
	local function surface(x, z)
		if q.rail > 0 and route.id == 4 then
			return q.y - 2.4
		end
		if q.bridge then
			return nil
		end
		local p = route.project(q.t, x, z)
		local d = route.dist(p.t)
		if math.abs(p.side) > route.half(d) then
			return nil
		end
		for _, j in ipairs(route.jumps) do
			local u = (d - j.d) % route.length
			if u < j.length and math.abs(p.side - j.side) <= j.width * 0.5 then
				return nil
			end
		end
		return route.height(d, p.side)
	end
	local cfg = P.config[q.craft]
	local class = if q.craft == "Iris" or q.craft == "Sable" then q.craft else "Tern"
	Rig.step(
		rig,
		dt,
		q,
		cfg.top,
		class,
		racing,
		o.cam,
		false,
		3,
		camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1),
		function()
			return 1
		end,
		o.shake,
		surface
	)
	camera.CFrame = CF.lookAt(V(rig.x, rig.y, rig.z), V(rig.tx, rig.ty, rig.tz))
	camera.FieldOfView = rig.fov
	camera.Focus = CF.new(q.x, q.y, q.z)
	for _, p in ipairs(obscured) do
		if p.Parent then
			p.LocalTransparencyModifier = 0
		end
	end
	table.clear(obscured)
	if not q.bridge then
		local section = route.project(q.t, q.x, q.z)
		-- Narrow circuits would otherwise trigger a camera query on every straight.
		local armSide = (rig.z - q.z) * section.dx - (rig.x - q.x) * section.dz
		local margin = 2 + math.abs(section.curve) * rig.arm * rig.arm * 0.6
		local nearPost = false
		for _, post in ipairs(route.posts) do
			if math.abs((q.d - post.d + route.length / 2) % route.length - route.length / 2) < rig.arm + 9 then
				nearPost = true
				break
			end
		end
		if not nearPost then
			for _, moving in ipairs(route.movers) do
				if math.abs((q.d - moving.d + route.length / 2) % route.length - route.length / 2) < rig.arm + 9 then
					nearPost = true
					break
				end
			end
		end
		for _, l in ipairs(route.lanes) do
			local d = q.d % route.length
			if d >= l.from - 25 and d < l.to then
				nearPost = true
				break
			end
		end
		if
			nearPost
			or math.max(math.abs(section.side), math.abs(section.side + armSide)) + margin > route.half(q.d)
		then
			local blocks = camera:GetPartsObscuringTarget(
				{ V(q.x, q.y, q.z), V(q.x, q.y + 1.4, q.z) },
				{ actors[q.id] }
			)
			for _, p in ipairs(blocks) do
				if p:IsDescendantOf(world) and p.CanQuery then
					p.LocalTransparencyModifier = 0.82
					table.insert(obscured, p)
				end
			end
		end
	end
	if canyon then
		canyon.draw(dt, q, camera, quality, gradeFX[2])
	end
	fx.attach(camera)
	fx.draw(dt, rig.blur, rig.lines, o.blur, o.lines, quality, rig.state, q.turn, q)
	flux.ground(dt, q, rig.lines, surface, (if route.id == 4 then "Copper" else route.spec.theme), quality, o.lines)
	local d = q.d % route.length
	audio.drive(
		q.speed,
		rig.state,
		racing and not q.finish,
		route.zone(d) == "Tunnel" or route.zone(d) == "Carrier",
		(if route.id == 4 then "Copper" else route.spec.theme),
		q.air,
		q.vy,
		q.draft,
		if racing then 0 else q.power
	)
	ui.paint(route, q, latest.list, position, if racing then nil else math.max(0.001, latest.time - since))
end
run:BindToRenderStep("ApexFlight", Enum.RenderPriority.Camera.Value + 1, render)
script.Destroying:Connect(function()
	run:UnbindFromRenderStep("ApexFlight")
	if serial then
		o.leave()
	end
	clear()
	backdrop.destroy()
	panel:Destroy()
	audio.destroy()
	fx.destroy()
	edgeScreen:Destroy()
	flux.destroy()
	for _, m in pairs(o.templates) do
		m:Destroy()
	end
end)
