local run = game:GetService("RunService")
local players = game:GetService("Players")
local uis = game:GetService("UserInputService")
local rs = game:GetService("ReplicatedStorage")
local me = players.LocalPlayer
local lib = rs:WaitForChild("Apex")
local panel = me:WaitForChild("PlayerGui"):WaitForChild("FlightDeckHUD")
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
local hangar = module("Hangar").new(workspace:WaitForChild("FlightDeck"))
local key = Enum.KeyCode
local layout = {
	gas = key.W,
	brake = key.S,
	left = key.A,
	right = key.D,
	drift = key.LeftShift,
	boost = key.LeftControl,
	reset = key.R,
}
local o = {
	input = uis,
	screen = panel,
	audio = audio,
	P = P,
	S = S,
	C = C,
	id = me.UserId,
	phase = "Lobby",
	route = 1,
	craft = "Sable",
	choice = "Sable",
	templates = {},
	cam = 1,
	lines = true,
	shake = true,
	blur = true,
	default = layout,
	bind = table.clone(layout),
	order = { "gas", "brake", "left", "right", "drift", "boost", "reset" },
	names = {
		gas = "가속",
		brake = "감속 · 후진",
		left = "좌회전",
		right = "우회전",
		drift = "드리프트",
		boost = "부스터",
		reset = "복귀",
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
	loading.Text = ("v0.16    /    기체 준비    %d  ·  6     %s"):format(i, id)
	local m, mode = Hull.build(id, S.ship(id))
	o.templates[id] = m
	print("[Galactic Racing v0.16]", id, mode)
end
loading:Destroy()
local display = Instance.new("Folder")
display.Name = "ApexStand"
display.Parent = workspace
local function refresh()
	display:ClearAllChildren()
	local on = o.phase == "Lobby" or o.phase == "Queue"
	hangar.show(on)
	if not on then
		return
	end
	local order = { o.craft }
	for _, id in ipairs(S.ids) do
		if id ~= o.craft then
			table.insert(order, id)
		end
	end
	for j, stand in ipairs(hangar.stands) do
		local m = o.templates[order[j]]:Clone()
		m:ScaleTo(stand.scale)
		m:PivotTo(CF.new(stand.x, stand.y, stand.z) * CF.Angles(0, stand.yaw, 0))
		m.Parent = display
	end
end
o.display = refresh
local camera = workspace.CurrentCamera
local saved = { L.ClockTime, L.FogStart, L.FogEnd, L.FogColor, L.OutdoorAmbient }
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
	L.ClockTime, L.FogStart, L.FogEnd, L.FogColor, L.OutdoorAmbient = table.unpack(saved)
	audio.drive(0, "Cruise", false, false, "Garage")
	camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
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
o.join = function()
	if o.phase ~= "Lobby" then
		return
	end
	bus:FireServer("Join", o.route, o.craft)
end
o.solo = run:IsStudio() and #players:GetPlayers() == 1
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
		o.solo = run:IsStudio() and #players:GetPlayers() == 1
		o.toggle("Play")
	elseif k == key.K then
		o.toggle("Settings")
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
		if held[o.bind[k]] or (o.bind[k] == layout[k] and alias and held[alias]) then
			mask += masks[k]
		end
	end
	return mask
end
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, player)
	if player and player ~= me then
		return
	end
	if o.phase == "Lobby" and (prompt.Name == "Play" or prompt.Name == "Garage") then
		o.toggle(prompt.Name)
	end
end)
local function build(code, data)
	clear()
	o.phase = "Load"
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CF.lookAt(V(16000, 9, 22), V(16000, 9, -12))
	camera.Focus = CF.new(16000, 9, -12)
	ui.show(nil)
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
	print("[Galactic Racing v0.16]", t.spec.theme, result)
	L.ClockTime = ({ 16.1, 18.4, 11.5 })[t.id]
	L.FogStart = if result == "Native" then 380 else 550
	L.FogEnd = if result == "Native" then 740 else 2700
	local col = K.palette(t.id).sky
	L.FogColor = Color3.fromRGB(math.floor(col / 65536), math.floor(col / 256) % 256, col % 256)
	L.OutdoorAmbient = if t.id == 2 then Color3.fromRGB(128, 154, 193) else Color3.fromRGB(160, 161, 178)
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
	if kind == "Queue" then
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
			if data ~= "" then
				warn("[Galactic Racing v0.16]", data)
			end
		end
	end
end)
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
	if not m then
		m = o.templates[q.craft]:Clone()
		m.Name = "Pilot_" .. q.id
		actors[q.id] = m
		flux.mount(m, S.sockets[q.craft])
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
	if q.shield > 0 and not e.halo then
		local halo = Instance.new("Highlight")
		halo.DepthMode = Enum.HighlightDepthMode.Occluded
		halo.FillColor = Color3.fromRGB(57, 208, 244)
		halo.OutlineColor = Color3.fromRGB(165, 255, 255)
		halo.Parent = m
		e.halo = halo
	end
	if e.halo then
		if q.shield <= 0 then
			e.halo:Destroy()
			e.halo = nil
		else
			e.halo.FillTransparency = 0.7 + 0.15 * math.sin(q.age * 16)
			e.halo.OutlineTransparency = math.max(0, 1 - q.shield * 3)
		end
	end
	local p = V(x, y, z)
	m:PivotTo(CF.lookAt(p, p + V(math.cos(yaw), 0, math.sin(yaw))) * CF.Angles(pitch, 0, bank))
	flux.jet(m, if q.boost > 0 then 1 else q.speed / 850, q.kind, quality or distance > 165 ^ 2)
end

local function render(dt)
	if not latest or not sim or o.phase ~= "Frame" then
		return
	end
	camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	loadAvg += (math.min(dt, 0.09) - loadAvg) * math.min(1, dt * 1.25)
	if loadAvg > 1 / 34 then
		quality = true
	elseif loadAvg < 1 / 46 then
		quality = false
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
	fx.attach(camera)
	fx.draw(dt, rig.blur, rig.lines, o.blur, o.lines, quality, rig.state, q.turn, q)
	flux.ground(dt, q, rig.lines, surface, route.spec.theme, quality)
	local d = q.d % route.length
	audio.drive(
		q.speed,
		rig.state,
		racing and not q.finish,
		route.zone(d) == "Tunnel" or route.zone(d) == "Carrier",
		route.spec.theme,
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
	display:Destroy()
	hangar.destroy()
	audio.destroy()
	fx.destroy()
	edgeScreen:Destroy()
	flux.destroy()
	for _, m in pairs(o.templates) do
		m:Destroy()
	end
end)
