if not game:GetService("RunService"):IsStudio() or not script.Parent:FindFirstChild("CandidateOnly") then
	return
end
local run = game:GetService("RunService")
local rs = game:GetService("ReplicatedStorage")
local uis = game:GetService("UserInputService")
local cas = game:GetService("ContextActionService")
local player = game:GetService("Players").LocalPlayer
local net = rs:WaitForChild("FoundryNet")
local cmd, input, news, frames =
	net:WaitForChild("Command"), net:WaitForChild("Input"), net:WaitForChild("State"), net:WaitForChild("Frame")
local common = rs:WaitForChild("GR_Phase1")
local lib = rs:WaitForChild("Foundry")
local C, K, D = require(common.Tune), require(common.Controls), require(common.Driving)
local A, T, F, P, N =
	require(lib.Art), require(lib.Course), require(lib.Fleet), require(lib.Presentation), require(lib.Predict)
local rules = require(lib.FlightRules)
local series = require(lib.Series)
F = series.fleet(rules.fleet(F))
K = rules.keys(K)
local baseD = D
local makeDrive = require(lib.Arcade)
local contact = require(lib.Contact)
D = makeDrive(baseD, contact, T)
local G = require(lib.Sectors)
local mixer = require(script.Parent.Mixer).new(run, rs)
local routes = require(lib.Routes)
local road = require(lib.RoadArt)
local fx = 1
local updateTiles = function(_x, _z) end
local worldReady = false
local view = require(script.Parent.MeshView)
local charts = require(lib.Preview)
local baseT = T
local V = Vector3.new
local function color(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local stage = "Loading"
local group
local last
local me
local buffers = {}
local bodies = {}
local templates = {}
local shipyard = require(lib.Shipyard)
local hulls = require(script.Parent.HullView)
local showroom = hulls.showroom(templates, shipyard.ids)
local snap
local prediction = N.new()
local mask, seq = 0, 0
local cfg = C
local t
local Rig = require(script.Parent.ChaseRig)
local rig = Rig.new()
local clip
local flux = require(script.Parent.Flux).new()
local intensity, blurOn, linesOn = 3, true, true
local trailCache = {}
local epoch, playing
local camera = 1
local screen = player:WaitForChild("PlayerGui"):WaitForChild("FlightDeckHUD")
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local optics = require(script.Parent.SpeedFX).new(screen)
local sceneRoot
local obscured = {}
local function restoreSight()
	for p, value in pairs(obscured) do
		if p.Parent then
			p.LocalTransparencyModifier = value
		end
	end
	table.clear(obscured)
end
local function revealHull(cam, q)
	restoreSight()
	if not sceneRoot or not rig.blocked then
		return
	end
	local ux, uz = -math.sin(q.yaw) * 2, math.cos(q.yaw) * 2
	local samples =
		{ V(q.x, q.y, q.z), V(q.x + ux, q.y, q.z + uz), V(q.x - ux, q.y, q.z - uz), V(rig.tx, rig.ty, rig.tz) }
	for _, p in ipairs(cam:GetPartsObscuringTarget(samples, {})) do
		if p:IsDescendantOf(sceneRoot) and p.Name ~= "paving" and p.Name ~= "shortcut" then
			obscured[p] = p.LocalTransparencyModifier
			p.LocalTransparencyModifier = math.max(0.88, obscured[p])
		end
	end
end
local function resetOptics()
	restoreSight()
	Rig.reset(rig)
	optics.reset()
	flux.reset()
	for _, list in pairs(trailCache) do
		for _, tr in ipairs(list) do
			tr.Enabled = false
			tr:Clear()
		end
	end
end
script.Destroying:Connect(function()
	restoreSight()
	run:UnbindFromRenderStep("FoundryFlight")
	optics.destroy()
	flux.destroy()
end)
local ink, mint, amber, white, red =
	color(11, 21, 36), color(76, 242, 208), color(255, 191, 110), color(240, 247, 255), color(255, 132, 128)
local function round(panel, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 8)
	c.Parent = panel
	return panel
end
local function ui(class, parent, x, y, w, h, txt, maxSize)
	local v = Instance.new(class)
	v.Position = UDim2.fromScale(x, y)
	v.Size = UDim2.fromScale(w, h)
	v.BorderSizePixel = 0
	v.BackgroundColor3 = ink
	v.BackgroundTransparency = 0.08
	if class == "TextButton" or class == "TextLabel" then
		v.Text = txt or ""
		v.TextColor3 = white
		v.Font = Enum.Font.GothamMedium
		v.TextScaled = true
		v.TextWrapped = true
		local cs = Instance.new("UITextSizeConstraint")
		cs.MinTextSize = 9
		cs.MaxTextSize = maxSize or 19
		cs.Parent = v
	end
	v.Parent = parent
	return v
end
local function btn(parent, x, y, w, h, txt, fn, quiet)
	local b = ui("TextButton", parent, x, y, w, h, txt)
	local rounding = Instance.new("UICorner")
	rounding.CornerRadius = UDim.new(0, 6)
	rounding.Parent = b
	b.BackgroundColor3 = color(38, 58, 75)
	b.Activated:Connect(function()
		if not quiet then
			mixer.cue("UI")
		end
		fn()
	end)
	return b
end
local concourse
local clearPodium
local function title(parent, x, y, w, h, s, size)
	local z = ui("TextLabel", parent, x, y, w, h, s, size)
	z.BackgroundTransparency = 1
	return z
end
local loadRoster = ""
local function send(op, arg)
	local ctx = if op == "Ready"
		then last and last.ticket
		elseif stage == "Race" or stage == "Loading" then last and last.match
		else last and last.version
	if op == "Leave" and stage == "Queue" and last then
		arg = { id = last.roomId, rev = last.revision }
	end
	cmd:FireServer(op, arg, ctx)
end
local hud = ui("Frame", screen, 0, 0, 1, 1)
hud.BackgroundTransparency = 1
hud.Visible = false
-- Keep the horizon clear. Navigation sits above the car and telemetry stays on the edges.
local instruments = ui("Frame", hud, 0, 0, 1, 1)
instruments.Visible = false
instruments.BackgroundTransparency = 1
local timer = round(ui("TextLabel", instruments, 0.297, 0.022, 0.406, 0.058, "", 22))
timer.Font = Enum.Font.GothamBold
local function meter(parent, x, y, w, h, shade)
	local bg = round(ui("Frame", parent, x, y, w, h), 3)
	bg.BackgroundColor3 = color(51, 72, 92)
	local fill = round(ui("Frame", bg, 0, 0, 0, 1), 3)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = shade
	return fill
end
local progress = meter(instruments, 0.302, 0.083, 0.396, 0.006, mint)
local guidance = round(ui("TextLabel", instruments, 0.317, 0.102, 0.366, 0.046, "", 17))
guidance.Font = Enum.Font.GothamBold
guidance.Visible = false
local stack = round(ui("Frame", instruments, 0.018, if uis.TouchEnabled then 0.666 else 0.766, 0.23, 0.19), 11)
stack.BackgroundTransparency = 0.16
local tach = title(stack, 0.043, 0.055, 0.38, 0.43, "", 50)
tach.Font = Enum.Font.GothamBold
local unit = title(stack, 0.45, 0.066, 0.50, 0.164, "", 16)
local skill = title(stack, 0.45, 0.248, 0.50, 0.175, "", 15)
skill.TextColor3 = mint
local pulseText = title(stack, 0.046, 0.50, 0.37, 0.19, "", 15)
local heatText = title(stack, 0.046, 0.737, 0.37, 0.19, "", 15)
local charge = meter(stack, 0.44, 0.563, 0.502, 0.061, mint)
local heat = meter(stack, 0.44, 0.80, 0.502, 0.061, amber)
local notice = round(ui("TextLabel", instruments, 0.44, 0.255, 0.12, 0.115, "", 64), 18)
notice.Font = Enum.Font.GothamBold
notice.TextColor3 = mint
local mapArea = ui("Frame", instruments, 0.790, 0.022, 0.193, 0.221)
mapArea.BackgroundTransparency = 1
local map = round(ui("Frame", mapArea, 1, 0, 1, 1))
map.AnchorPoint = Vector2.new(1, 0)
map.BackgroundTransparency = 0.22
local mapAspect = T.extentX / T.extentZ
local dots = {}
local tip = round(ui("TextLabel", instruments, 0.790, 0.251, 0.193, 0.055, "", 16))
local function sizeInstruments()
	local w, h = math.max(1, screen.AbsoluteSize.X), math.max(1, screen.AbsoluteSize.Y)
	local compact = w / h < 1
	local chartWidth = math.min(290, if compact then w * 0.24 else w * 0.193, h * 0.24 * mapAspect)
	local chartHeight = chartWidth / mapAspect
	mapArea.Position = UDim2.new(0.983, -chartWidth, 0.119, 0)
	mapArea.Size = UDim2.fromOffset(chartWidth, chartHeight)
	tip.Position = UDim2.new(0.983, -chartWidth, 0.119, chartHeight + 5)
	tip.Size = UDim2.fromOffset(chartWidth, math.clamp(h * 0.055, 24, 43))
	stack.AnchorPoint = Vector2.new(0, 1)
	stack.Position = UDim2.fromScale(0.018, if uis.TouchEnabled then 0.848 else 0.958)
	stack.Size = UDim2.fromOffset(math.min(298, if compact then w * 0.43 else w * 0.257), math.min(152, h * 0.203))
	timer.AnchorPoint = Vector2.new(0.5, 0)
	timer.Position = UDim2.fromScale(if compact then 0.438 else 0.5, 0.022)
	timer.Size = UDim2.fromScale(if compact then 0.55 else 0.406, 0.058)
	guidance.Position = UDim2.fromScale(if compact then 0.17 else 0.317, 0.102)
	guidance.Size = UDim2.fromScale(if compact then 0.54 else 0.366, 0.046)
	notice.Position = UDim2.fromScale(if compact then 0.39 else 0.44, 0.255)
	notice.Size = UDim2.fromScale(if compact then 0.22 else 0.12, 0.115)
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeInstruments)
sizeInstruments()
local function mapxy(x, z)
	return (x + T.extentX) / (2 * T.extentX), (z + T.extentZ) / (2 * T.extentZ)
end
local laneDots = {}
local function redrawMap()
	for _, d in ipairs(laneDots) do
		d:Destroy()
	end
	table.clear(laneDots)
	for _, lane in ipairs(t.mapPaths) do
		-- Bound minimap cost independently of terrain tessellation.
		local stride = math.max(1, math.ceil((#lane.rows - 1) / 18))
		for j = 1, #lane.rows - 1, stride do
			local p, q = lane.rows[j], lane.rows[math.min(#lane.rows, j + stride)]
			local x, y = mapxy(p.x, p.z)
			local x2, y2 = mapxy(q.x, q.z)
			local dx, dy = x2 - x, (y2 - y) / mapAspect
			local line = ui("Frame", map, (x + x2) / 2, (y + y2) / 2, 0, 0)
			line.AnchorPoint = Vector2.new(0.5, 0.5)
			line.Size = UDim2.new(math.sqrt(dx * dx + dy * dy), 1, 0, if lane.cut then 2 else 3)
			line.Rotation = math.deg(math.atan2(dy, dx))
			line.BackgroundColor3 = if lane.cut then amber else color(85, 186, 173)
			line.ZIndex = if lane.cut then 2 else 1
			table.insert(laneDots, line)
		end
	end
end
local targetDot = ui("Frame", map, 0, 0, 0, 0)
targetDot.AnchorPoint = Vector2.new(0.5, 0.5)
targetDot.Size = UDim2.fromOffset(7, 7)
targetDot.BackgroundColor3 = amber
targetDot.Rotation = 45
targetDot.ZIndex = 3
local pointer = round(ui("Frame", map, 0, 0, 0, 0), 2)
pointer.AnchorPoint = Vector2.new(0, 0.5)
pointer.Size = UDim2.fromOffset(9, 3)
pointer.BackgroundColor3 = white
pointer.ZIndex = 5
local result = round(ui("Frame", hud, 0.14, 0.17, 0.72, 0.66), 14)
result.ZIndex = 5
result.BackgroundTransparency = 0.025
local badge = title(result, 0.04, 0.04, 0.92, 0.074, "", 19)
badge.TextColor3 = mint
badge.Font = Enum.Font.GothamBold
local resultText = title(result, 0.04, 0.125, 0.92, 0.147, "", 36)
resultText.Font = Enum.Font.GothamBold
local receipt = title(result, 0.04, 0.276, 0.92, 0.073, "", 18)
receipt.TextColor3 = amber
local footer = title(result, 0.05, 0.72, 0.90, 0.085, "", 16)
local retry = false
local rematch = btn(result, 0.05, 0.83, 0.44, 0.12, "다시 경기", function()
	retry = true
	send("Leave")
end)
rematch.BackgroundColor3 = mint
rematch.TextColor3 = ink
rematch.Font = Enum.Font.GothamBold
btn(result, 0.51, 0.83, 0.44, 0.12, "정거장 복귀", function()
	retry = false
	send("Leave")
end)
result.Visible = false
local trace = title(instruments, 0.03, 0.10, 0.42, 0.13, "")
trace.Visible = false
local settings = round(ui("Frame", screen, 0.14, 0.09, 0.72, 0.82), 12)
settings.ZIndex = 6
settings.Active = true
settings.BackgroundTransparency = 0.015
settings.Visible = false
local config = table.clone(K.defaults)
local binding = nil
local keysUI = {}
local home = ui("Frame", settings, 0, 0, 1, 1)
local keyboard = ui("Frame", settings, 0, 0, 1, 1)
local audioPanel = ui("Frame", settings, 0, 0, 1, 1)
local dragVolume
local function section(panel)
	dragVolume = nil
	for _, p in ipairs({ home, keyboard, audioPanel }) do
		p.Visible = p == panel
		p.BackgroundTransparency = 1
	end
end
section(home)
local function sectionTitle(parent, name)
	local caption = title(parent, 0.04, 0.032, 0.92, 0.078, name, 26)
	caption.Font = Enum.Font.GothamBold
	caption.TextColor3 = mint
end
sectionTitle(home, "설정")
sectionTitle(keyboard, "키 조작")
sectionTitle(audioPanel, "음악 및 소리")

local function transmit()
	seq += 1
	if stage ~= "Race" or not last then
		return
	end
	input:FireServer(seq, mask, last.match)
	N.key(prediction, workspace:GetServerTimeNow(), mask)
end
local held = {}
local function clear()
	table.clear(held)
	mask = 0
	transmit()
end
local keyNames = {
	Gas = "가속",
	Brake = "제동",
	Left = "좌회전",
	Right = "우회전",
	Drift = "슬립",
	Boost = "펄스",
	Reset = "복귀",
	Restart = "다시 경기",
	Camera = "시점",
	Settings = "설정",
	Trace = "계측",
	Burn = "지속 추진",
	Skill = "기체 능력",
}
local function keyLabel(a)
	return keyNames[a] .. "   /   " .. config[a]
end
local function cancelBinding()
	if binding then
		keysUI[binding].Text = keyLabel(binding)
	end
	binding = nil
end
local function toggle()
	section(home)
	settings.Visible = not settings.Visible
	if concourse then
		concourse.modal()
	end
	cancelBinding()
	resetOptics()
	clear()
end
local bits = { Gas = 1, Brake = 2, Left = 4, Right = 8, Drift = 16, Boost = 32, Reset = 64, Burn = 256, Skill = 512 }
local function action(a, down)
	if stage ~= "Race" or settings.Visible then
		return
	end
	if bits[a] then
		local b = if down then bit32.bor(mask, bits[a]) else bit32.band(mask, bit32.bnot(bits[a]))
		if b ~= mask then
			mask = b
			transmit()
		end
	elseif down then
		if a == "Camera" then
			camera = camera % 3 + 1
		elseif a == "Trace" then
			trace.Visible = not trace.Visible
		elseif a == "Restart" and result.Visible then
			retry = true
			send("Leave")
		end
	end
end
local extra = {
	Gas = { "W", "ButtonR2" },
	Brake = { "S", "ButtonL2" },
	Left = { "A", "DPadLeft" },
	Right = { "D", "DPadRight" },
	Boost = { "ButtonX" },
	Drift = { "ButtonL1" },
	Skill = { "ButtonY" },
	Burn = { "ButtonR1" },
}
local function bind()
	table.clear(held)
	for _, a in ipairs(K.order) do
		local inputs = { Enum.KeyCode[config[a]] }
		for _, k in ipairs(extra[a] or {}) do
			if k ~= config[a] then
				table.insert(inputs, Enum.KeyCode[k])
			end
		end
		cas:UnbindAction("GR" .. a)
		cas:BindActionAtPriority("GR" .. a, function(_, st, io)
			if
				binding
				or uis:GetFocusedTextBox()
				or (stage ~= "Race" and not (a == "Settings" and (stage == "Lobby" or stage == "Queue")))
			then
				return Enum.ContextActionResult.Pass
			end
			local down = st == Enum.UserInputState.Begin
			if down or st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel then
				held[a] = held[a] or {}
				held[a][io.KeyCode] = if down then true else nil
				if a == "Settings" and down then
					toggle()
				else
					action(a, next(held[a]) ~= nil)
				end
			end
			return Enum.ContextActionResult.Sink
		end, false, 4100, table.unpack(inputs))
	end
end
for i, a in ipairs(K.order) do
	keysUI[a] = btn(
		keyboard,
		0.04 + ((i - 1) % 2) * 0.47,
		0.14 + math.floor((i - 1) / 2) * 0.084,
		0.44,
		0.076,
		keyLabel(a),
		function()
			cancelBinding()
			binding = a
			keysUI[a].Text = "키 입력…"
		end
	)
end
btn(keyboard, 0.04, 0.75, 0.44, 0.09, "기본 키 복원", function()
	cancelBinding()
	config = table.clone(K.defaults)
	for _, a in ipairs(K.order) do
		keysUI[a].Text = keyLabel(a)
	end
	bind()
end)
btn(keyboard, 0.51, 0.75, 0.44, 0.09, "뒤로", function()
	cancelBinding()
	section(home)
end)
title(keyboard, 0.05, 0.86, 0.9, 0.091, "항목을 누른 후 새 키를 입력하세요    ·    Esc 취소", 15)
btn(home, 0.05, 0.17, 0.43, 0.115, "음악 및 소리", function()
	section(audioPanel)
end)
btn(home, 0.52, 0.17, 0.43, 0.115, "키 조작", function()
	section(keyboard)
end)
title(home, 0.05, 0.322, 0.9, 0.062, "화면 효과", 16).TextColor3 = amber
local fxButton, levelButton, blurButton, lineButton
fxButton = btn(home, 0.05, 0.415, 0.43, 0.104, "카메라 / 표준", function()
	fx = if fx == 1 then 0.35 else 1
	fxButton.Text = if fx == 1 then "카메라 / 표준" else "카메라 / 편안하게"
end)
levelButton = btn(home, 0.52, 0.415, 0.43, 0.104, "속도 효과 / 표준", function()
	intensity = if intensity == 1 then 3 else intensity - 1
	levelButton.Text = "속도 효과 / " .. ({ "끔", "약하게", "표준" })[intensity]
end)
blurButton = btn(home, 0.05, 0.55, 0.43, 0.104, "흐림 / 켬", function()
	blurOn = not blurOn
	blurButton.Text = if blurOn then "흐림 / 켬" else "흐림 / 끔"
end)
lineButton = btn(home, 0.52, 0.55, 0.43, 0.104, "주변 속도선 / 켬", function()
	linesOn = not linesOn
	lineButton.Text = if linesOn then "주변 속도선 / 켬" else "주변 속도선 / 끔"
end)
local function audioButton(x, y, w, h, text, fn)
	local v = btn(audioPanel, x, y, w, h, text, fn, true)
	v.ZIndex = 6
	return v
end
local names =
	{ Master = "전체", Engine = "엔진", SFX = "추진·효과음", Ambience = "환경음", Music = "배경 음악" }
local volumes = {}
local function slideVolume(io)
	local d = dragVolume
	if not d or not settings.Visible or not audioPanel.Visible then
		return
	end
	local ratio = math.clamp((io.Position.X - d.bar.AbsolutePosition.X) / math.max(d.bar.AbsoluteSize.X, 1), 0, 1)
	local delta = math.round(100 * ratio) - mixer.levels[d.key]
	if delta ~= 0 then
		mixer.adjust(d.key, delta)
	end
end
for i, k in ipairs({ "Master", "Engine", "SFX", "Ambience", "Music" }) do
	local y = 0.14 + (i - 1) * 0.093
	local label = title(audioPanel, 0.05, y, 0.21, 0.075, names[k], 18)
	label.TextXAlignment = Enum.TextXAlignment.Left
	local bar = audioButton(0.27, y, 0.56, 0.075, "", function() end)
	bar.Name = k .. "Slider"
	bar.AutoButtonColor = false
	local fill = meter(bar, 0, 0.41, 1, 0.18, mint)
	local thumb = round(ui("Frame", bar, 0, 0.14, 0.026, 0.72), 4)
	thumb.AnchorPoint = Vector2.new(0.5, 0)
	thumb.BackgroundColor3 = white
	thumb.BackgroundTransparency = 0
	local count = title(audioPanel, 0.845, y, 0.115, 0.075, "", 18)
	volumes[k] = { label = count, fill = fill, thumb = thumb }
	bar.InputBegan:Connect(function(io)
		local touch = io.UserInputType == Enum.UserInputType.Touch
		if not dragVolume and (touch or io.UserInputType == Enum.UserInputType.MouseButton1) then
			dragVolume = { bar = bar, key = k, touch = if touch then io else nil }
			slideVolume(io)
		elseif io.KeyCode == Enum.KeyCode.DPadLeft or io.KeyCode == Enum.KeyCode.DPadRight then
			mixer.adjust(k, if io.KeyCode == Enum.KeyCode.DPadLeft then -5 else 5)
		end
	end)
end
uis.InputChanged:Connect(function(io)
	local d = dragVolume
	if d and (io == d.touch or (not d.touch and io.UserInputType == Enum.UserInputType.MouseMovement)) then
		slideVolume(io)
	end
end)
uis.InputEnded:Connect(function(io)
	local d = dragVolume
	if d and (io == d.touch or (not d.touch and io.UserInputType == Enum.UserInputType.MouseButton1)) then
		dragVolume = nil
	end
end)
uis.WindowFocusReleased:Connect(function()
	dragVolume = nil
end)
local mute = audioButton(0.05, 0.627, 0.43, 0.09, "음소거", mixer.mute)
audioButton(0.52, 0.627, 0.43, 0.09, "기본값", mixer.defaults)
audioButton(0.05, 0.742, 0.43, 0.09, "테스트 소리", function()
	mixer.cue("Test")
end)
audioButton(0.52, 0.742, 0.43, 0.09, "뒤로", function()
	section(home)
end)
local diag = title(audioPanel, 0.05, 0.857, 0.90, 0.11, "", 14)
local leaveButton = btn(home, 0.05, 0.824, 0.43, 0.109, "정거장 복귀", function()
	cancelBinding()
	settings.Visible = false
	if concourse then
		concourse.modal()
	end
	send("Leave")
end)
local done = btn(home, 0.52, 0.824, 0.43, 0.109, "완료", toggle)
done.BackgroundColor3 = mint
done.TextColor3 = ink
done.Font = Enum.Font.GothamBold
uis.InputBegan:Connect(function(io, gp)
	if binding and io.UserInputType == Enum.UserInputType.Keyboard then
		if io.KeyCode == Enum.KeyCode.Escape then
			cancelBinding()
		elseif
			io.KeyCode ~= Enum.KeyCode.X
			and io.KeyCode ~= Enum.KeyCode.G
			and io.KeyCode ~= Enum.KeyCode.P
			and K.bind(config, binding, io.KeyCode.Name)
		then
			keysUI[binding].Text = keyLabel(binding)
			binding = nil
			bind()
		else
			keysUI[binding].Text = "예약 또는 중복 키 · 다시 입력"
		end
	elseif not gp and not settings.Visible and stage == "Race" and io.KeyCode == Enum.KeyCode.X then
		send("Item")
	end
end)
local settingsKey = btn(instruments, 0.019, 0.022, 0.105, 0.055, "설정 K", toggle)
local use = btn(instruments, 0.73, 0.84, 0.24, 0.08, "아이템 X", function()
	send("Item")
end)
local function touch(a, x, y, label)
	local b = round(ui("TextButton", instruments, x, y, 0.105, 0.095, label))
	local held
	b.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.Touch and not held then
			held = io
			action(a, true)
		end
	end)
	uis.InputEnded:Connect(function(io)
		if io == held then
			held = nil
			action(a, false)
		end
	end)
end
if uis.TouchEnabled then
	for _, k in ipairs({
		{ "Left", 0.02, 0.89, "◀" },
		{ "Right", 0.135, 0.89, "▶" },
		{ "Gas", 0.88, 0.87, "가속" },
		{ "Brake", 0.765, 0.87, "제동" },
		{ "Drift", 0.65, 0.87, "슬립" },
		{ "Boost", 0.535, 0.87, "펄스" },
		{ "Reset", 0.42, 0.87, "복구" },
		{ "Burn", 0.88, 0.755, "추진" },
		{ "Skill", 0.765, 0.755, "능력" },
	}) do
		touch(table.unpack(k))
	end
	use.Position = UDim2.fromScale(0.50, 0.74)
end
uis.WindowFocusReleased:Connect(clear)
bind()
local function template(id)
	if not templates[id] then
		local model, renderer = hulls.build(id, shipyard.ship(id))
		templates[id] = model
		print("[Airframes]", id, renderer)
	end
	return templates[id]
end
-- Cache the full fleet before opening any client listeners. A slow material
-- upload cannot put a yielding constructor in a render or garage callback.
do
	local startup = round(ui("Frame", screen, 0.30, 0.77, 0.40, 0.111), 10)
	local caption = title(startup, 0.05, 0.09, 0.9, 0.60, "", 18)
	local fill = meter(startup, 0.06, 0.766, 0.88, 0.065, mint)
	for i, id in ipairs(F.ids) do
		caption.Text = ("기체 준비    %02d / %02d    ·    %s"):format(i, #F.ids, id)
		fill.Size = UDim2.fromScale((i - 1) / #F.ids, 1)
		template(id)
	end
	startup:Destroy()
end
local nozzles = shipyard.sockets
local function body(id, craftId, skin, trail)
	if not bodies[id] then
		local m = template(craftId):Clone()
		m.Name = "Pilot_" .. id
		hulls.finish(m, skin, id == "ghost")
		if id ~= "ghost" then
			trailCache[m] = {}
			flux.mount(m, nozzles[craftId])
			for _, side in ipairs({ -1, 1 }) do
				local tr = Instance.new("Trail")
				for j = 0, 1 do
					local a = Instance.new("Attachment")
					a.Position = V(side * nozzles[craftId][1], -0.12 + (j - 0.5) * 0.43, nozzles[craftId][2])
					a.Parent = m.PrimaryPart
					if j == 0 then
						tr.Attachment0 = a
					else
						tr.Attachment1 = a
					end
				end
				tr.Color = ColorSequence.new(
					if trail == "Amber" then color(255, 192, 66) else color(99, 255, 215),
					color(44, 107, 200)
				)
				tr.Lifetime = 0.17
				tr.Enabled = false
				tr.LightEmission = 0.82
				tr.FaceCamera = true
				table.insert(trailCache[m], tr)
				tr.Name = "Wake"
				tr.Parent = m.PrimaryPart
			end
		end
		m.Parent = workspace
		bodies[id] = m
	end
	return bodies[id]
end
local function clean()
	if clearPodium then
		clearPodium()
	end
	result.Visible = false
	instruments.Visible = false
	resetOptics()
	flux.releaseAll()
	table.clear(trailCache)
	epoch = nil
	playing = nil
	table.clear(held)
	for _, m in pairs(bodies) do
		m:Destroy()
	end
	for _, d in pairs(dots) do
		d:Destroy()
	end
	table.clear(dots)
	table.clear(bodies)
	table.clear(buffers)
	snap = nil
	me = nil
	group = nil
	prediction = N.new()
	mask = 0
end
local function pose(m, x, y, z, yaw, pitch, roll)
	local pos = V(x, y, z)
	m:PivotTo(CFrame.lookAt(pos, pos + V(math.cos(yaw), 0, math.sin(yaw))) * CFrame.Angles(pitch, 0, roll))
end
local function step(s, b)
	D.step(s, K.decode(b), cfg, C.step, t.ground, t.sweep, function(v)
		return 0
	end)
end
local light = game:GetService("Lighting")
-- Per-client atmosphere is scoped to the active SceneLease.
local atmosphere = {
	Copper = { 1260, 4150, color(219, 167, 122), 16.5, color(100, 84, 86), color(145, 125, 104) },
	Metro = { 940, 3700, color(63, 88, 142), 18.25, color(78, 89, 118), color(106, 126, 158) },
	Fjord = { 750, 3000, color(176, 211, 232), 9.20, color(86, 105, 132), color(143, 167, 189) },
}
local original = { light.FogStart, light.FogEnd, light.FogColor, light.ClockTime, light.Ambient, light.OutdoorAmbient }
local function applySky(preset)
	light.FogStart, light.FogEnd, light.FogColor, light.ClockTime, light.Ambient, light.OutdoorAmbient =
		table.unpack(preset)
end
local leases = require(script.Parent.SceneLease).new({
	spawn = task.spawn,
	workspace = workspace,
	root = function()
		print("[GR_SCENE] stage start", "active roots 0", "Lua KB", gcinfo())
		local f = Instance.new("Folder")
		f.Name = "GR_ActiveRoute"
		return f
	end,
	retired = function(job)
		restoreSight()
		sceneRoot = nil
		for _, v in ipairs(laneDots) do
			v:Destroy()
		end
		table.clear(laneDots)
		t = nil
		T = baseT
		D = baseD
		clip = nil
		worldReady = false
		updateTiles = function() end
		applySky(original)
		print("[GR_SCENE] retired", job.n, job.key, job.match, "active roots 0", "Lua KB", gcinfo())
	end,
	build = function(job)
		local track =
			routes.build(series.track(require(lib.Course), require(common.Track), G, job.key), require(common.Track))
		local geo = track.geo
		local art = A.forVenue(track.venue.theme)
		art.colors = road.palette(art, track.venue.theme)
		local limit, insert =
			require(script.Parent.CameraClearance).new(geo.surface, track.rocks, { art.landmarks(track, geo.surface) })
		local scene = view.world(track, art, geo, job.root, insert, job, road)
		scene.track = track
		scene.clip = routes.clearance(track, limit)
		return scene
	end,
	publish = function(job, scene)
		sceneRoot = job.root
		t = scene.track
		T = t.geo
		D = routes.drive(makeDrive(baseD, contact, T), t)
		clip = scene.clip
		updateTiles = scene.update
		group = job.match
		redrawMap()
		worldReady = true
		job.status = "준비 완료 · 동료 대기"
		applySky(atmosphere[t.venue.theme])
		print(
			"[GR_SCENE] ready",
			job.n,
			job.key,
			job.match,
			"instances",
			#job.root:GetDescendants(),
			"Lua KB",
			gcinfo()
		)
		send("Ready", job.match)
	end,
	failed = function(job, err)
		warn("[GR_SCENE] failed", job.n, job.key, err)
		send("Leave")
	end,
})
script.Destroying:Connect(function()
	leases.close()
	mixer.destroy()
	showroom.destroy()
	for _, m in pairs(templates) do
		m:Destroy()
	end
end)
local cancelledMatch
local loadPanel = round(ui("Frame", screen, 0.16, 0.31, 0.68, 0.38), 12)
loadPanel.BackgroundTransparency = 0.025
local loadTitle = title(loadPanel, 0.04, 0.062, 0.92, 0.167, "", 25)
loadTitle.TextColor3 = mint
loadTitle.Font = Enum.Font.GothamBold
local loadProgress = meter(loadPanel, 0.07, 0.263, 0.86, 0.021, mint)
loadPanel.Visible = false
local loadText = title(loadPanel, 0.04, 0.30, 0.92, 0.34, "항로 준비")
btn(loadPanel, 0.24, 0.70, 0.52, 0.20, "취소 · 정거장 복귀", function()
	cancelledMatch = last and last.match
	leases.close()
	send("Leave")
end)
local broadcast = require(script.Parent.Broadcast).new(player.PlayerGui, charts)
concourse = require(script.Parent.Concourse).new({
	broadcast = broadcast,
	vertices = function(id)
		return shipyard.ship(id).v
	end,
	screen = screen,
	send = send,
	series = series,
	charts = charts,
	player = player,
	base = C,
	fleet = F,
	template = function(id)
		return templates[id]
	end,
	settings = toggle,
	click = function()
		mixer.cue("UI")
	end,
	key = function(name)
		return config[name]
	end,
	modal = function()
		return settings.Visible
	end,
})
news.OnClientEvent:Connect(function(s)
	local changed = stage ~= s.stage
	last = s
	stage = s.stage
	if stage == "Loading" then
		if changed then
			clean()
		end
		if s.match ~= cancelledMatch then
			leases.open(s.course, s.match)
		end
	elseif stage ~= "Race" then
		cancelledMatch = nil
		leases.close()
		t = nil
		T = baseT
		D = baseD

		mixer.scene("Garage")
	end
	loadPanel.Visible = stage == "Loading"
	if loadPanel.Visible then
		local names = {}
		for _, w in ipairs(s.roster) do
			table.insert(names, (if w.ready then "✓ " else "· ") .. w.name)
		end
		loadRoster = table.concat(names, "  ")
	else
		loadRoster = ""
	end
	leaveButton.Visible = stage == "Race" or stage == "Queue"
	done.Position = UDim2.fromScale(if leaveButton.Visible then 0.52 else 0.05, 0.824)
	done.Size = UDim2.fromScale(if leaveButton.Visible then 0.43 else 0.9, 0.109)
	if changed then
		cancelBinding()
		section(home)
		settings.Visible = false
	end
	hud.Visible = stage == "Race"
	if changed and stage ~= "Race" and stage ~= "Loading" then
		clean()
	end
	concourse.sync(s)
	if retry and stage == "Lobby" then
		retry = false
		task.delay(0.18, function()
			if stage == "Lobby" then
				send("Quick")
			end
		end)
	end
end)
local standings = round(ui("TextLabel", instruments, 0.018, 0.239, 0.195, 0.303, "", 16))
standings.BackgroundTransparency = 0.29
standings.Visible = false
standings.TextXAlignment = Enum.TextXAlignment.Left
local podium = ui("Frame", result, 0.05, 0.38, 0.90, 0.32)
podium.BackgroundTransparency = 1
local podiumKey
clearPodium = function()
	podiumKey = nil
	podium:ClearAllChildren()
end
local function podiumUpdate(packet)
	local key = packet.match
	local a = {}
	for _, r in ipairs(packet.board) do
		if not r.bot and r.status == "Finished" and #a < 3 then
			table.insert(a, r)
			key ..= ":" .. r.id
		end
	end
	if key == podiumKey then
		return
	end
	podiumKey = key
	podium:ClearAllChildren()
	if #a == 0 then
		title(
			podium,
			0.06,
			0.12,
			0.88,
			0.76,
			"본선은 청록색입니다.\n다음 도전에서는 지름길 대신 본선을 따라가 보세요.",
			20
		)
	end
	for i, r in ipairs(a) do
		local x = 0.5 - #a / 6 + (i - 1) / 3 + 0.006
		local v = Instance.new("ViewportFrame")
		v.Size = UDim2.fromScale(0.32, 0.65)
		v.Position = UDim2.fromScale(x, 0)
		round(v)
		v.BorderSizePixel = 0
		v.BackgroundColor3 = if i == 1 then color(53, 67, 78) else color(30, 45, 65)
		v.Ambient = color(175, 181, 189)
		v.Parent = podium
		local m = templates[r.craft] and templates[r.craft]:Clone()
		if m then
			for _, state in ipairs(packet.poses) do
				if state.id == r.id then
					hulls.finish(m, state.skin, false)
					break
				end
			end
		end
		if m then
			m:PivotTo(CFrame.new())
			m.Parent = v
		end
		local c = Instance.new("Camera")
		c.FieldOfView = 32
		local function frameWinner()
			local size = v.AbsoluteSize
			if size.X < 1 or size.Y < 1 then
				return
			end
			local x, y, z, tx, ty, tz =
				require(script.Parent.Concourse).fit(shipyard.ship(r.craft).v, -0.56, 0.44, size.X / size.Y)
			c.CFrame = CFrame.lookAt(V(x, y, z), V(tx, ty, tz))
		end
		v:GetPropertyChangedSignal("AbsoluteSize"):Connect(frameWinner)
		frameWinner()
		c.Parent = v
		v.CurrentCamera = c
		title(podium, x, 0.68, 0.32, 0.29, r.rank .. "위   " .. r.name, 16).TextColor3 = if i == 1
			then amber
			else white
	end
end
local function clockText(seconds)
	local ticks = math.floor(math.max(seconds, 0) * 100)
	return string.format("%02d:%02d.%02d", ticks // 6000, (ticks // 100) % 60, ticks % 100)
end
local function shortcutMessage(e)
	local a, b = e.main.rows[1], e.cut.witness[1]
	local main = e.main.witness[1]
	local side = if a.dx * (b.z - main.z) - a.dz * (b.x - main.x) > 0 then "오른쪽" else "왼쪽"
	return "분기    /    " .. side .. " 금색 지름길 주의"
end
local boosts = { Burn = "지속 추진", Boost = "펄스", Exit = "슬립 가속", Ability = "기체 능력" }
local prevCue
local function cue(name)
	mixer.cue(name)
end
frames.OnClientEvent:Connect(function(packet)
	if stage ~= "Race" or not worldReady or group ~= packet.match or not last or last.course ~= packet.course then
		return
	end
	cfg = packet.cfg
	local seen = {}
	for _, s in ipairs(packet.poses) do
		seen[s.id] = true
		buffers[s.id] = buffers[s.id] or P.new()
		P.push(buffers[s.id], s)
		if s.id == packet.id then
			me = s
			N.accept(prediction, packet.body, s, workspace:GetServerTimeNow(), mask, step)
		end
	end
	for id in pairs(buffers) do
		if not seen[id] then
			buffers[id] = nil
			if bodies[id] then
				flux.release(bodies[id])
				trailCache[bodies[id]] = nil
				bodies[id]:Destroy()
				bodies[id] = nil
			end
			if dots[id] then
				dots[id]:Destroy()
				dots[id] = nil
			end
		end
	end
	snap = packet
	if not me then
		return
	end
	if prevCue and prevCue.match == packet.match then
		if prevCue.phase == "Countdown" and me.phase == "Racing" then
			cue("Launch")
		elseif me.phase == "Finished" and prevCue.phase ~= "Finished" then
			cue("Finish")
		elseif me.boost ~= "None" and prevCue.boost == "None" then
			cue("Boost")
		elseif me.hits > prevCue.hits then
			cue("Impact")
		elseif prevCue.air and not me.air then
			cue("Land")
		elseif me.phase == "Countdown" and math.ceil(me.count) ~= prevCue.count then
			cue("Count")
		elseif me.cp ~= prevCue.cp then
			cue("Gate")
		end
	end
	prevCue = {
		match = packet.match,
		phase = me.phase,
		boost = me.boost,
		cp = me.cp,
		hits = me.hits,
		air = me.air,
		count = math.ceil(me.count),
	}
	local multi = #packet.board > 1
	timer.Text = string.format(
		"%s     /     %s     /     구간 %02d · %02d",
		if multi then ("%d위 · %d대"):format(me.rank, #packet.board) else series.venues[packet.course].title,
		clockText(me.clock),
		me.cp,
		me.n
	)
	if me.laps > 1 then
		timer.Text ..= ("   %d/%d랩"):format(me.lap, me.laps)
	end
	progress.Parent.Visible = packet.mode ~= "Survey"
	progress.Size = UDim2.fromScale(math.clamp(me.progress / math.max(1, me.n * me.laps), 0, 1), 1)
	settingsKey.Text = "설정 " .. config.Settings
	tach.Text = ("%03d"):format(math.floor(me.speed + 0.5))
	local state = if me.cool > 0
		then "냉각"
		elseif me.thrustActive then "지속 추진"
		elseif me.boost ~= "None" then boosts[me.boost] or me.boost
		elseif me.drift then "슬립"
		else "순항"
	tach.TextColor3 = if me.cool > 0
		then red
		elseif me.thrustActive then amber
		elseif me.boost ~= "None" then mint
		else white
	unit.Text = "stud/s   " .. state
	skill.Text = config.Skill
		.. "  "
		.. (if me.skillCd > 0 then string.format("%.1fs", me.skillCd) else "능력 준비")
	pulseText.Text = "펄스 " .. math.floor(me.charge * 100) .. "%"
	heatText.Text = "열 " .. math.floor(me.heat * 100) .. "%"
	charge.Size = UDim2.fromScale(math.clamp(me.charge, 0, 1), 1)
	heat.Size = UDim2.fromScale(math.clamp(me.heat, 0, 1), 1)
	heat.BackgroundColor3 = if me.cool > 0 or me.heat > 0.81 then red else amber
	notice.Visible = me.phase == "Countdown" or me.phase == "Racing" and me.clock < 0.7
	notice.Text = if me.phase == "Countdown" then tostring(math.ceil(me.count)) else "GO"
	result.Visible = me.phase == "Finished" or me.phase == "DNF"
	instruments.Visible = not result.Visible
	badge.Text = series.venues[packet.course].code .. "    /    " .. series.venues[packet.course].title
	local rows = {}
	local lead
	for _, r in ipairs(packet.board) do
		if r.status == "Finished" and not lead then
			lead = r.finish
		end
		table.insert(
			rows,
			string.format(
				"   %d   %s%s  %s",
				r.rank,
				if r.team then (if r.team == 1 then "◆ " else "◇ ") else "",
				r.name,
				if r.status == "DNF"
					then "DNF"
					elseif r.rank == 1 and r.status == "Finished" then clockText(r.finish)
					elseif r.finish and r.status == "Finished" then string.format("+%.2f", r.finish - lead)
					else ""
			)
		)
	end
	standings.Text = (if me.team then ("청록 %d : %d 황금\n"):format(packet.scores[1], packet.scores[2]) else "")
		.. table.concat(rows, "\n")
	standings.Size =
		UDim2.new(0.195, 0, 0, math.min(screen.AbsoluteSize.Y * 0.31, 18 + 22 * (#rows + (if me.team then 1 else 0))))
	standings.Visible = not result.Visible and #rows > 1
	if result.Visible then
		podiumUpdate(packet)
		badge.Text = series.venues[packet.course].title .. "     /     " .. me.model
		resultText.Text = if me.phase == "Finished"
			then (if multi then me.rank .. "위" else "완주") .. "     " .. clockText(me.finish)
			else "시간 초과    /    DNF"
		receipt.Text = ("+%d CR    ·    잔액 %d CR"):format(packet.reward, packet.credits)
		if me.team then
			receipt.Text ..= string.format(
				"     %s    청록 %d : %d 황금",
				if packet.final then "최종" else "진행",
				packet.scores[1],
				packet.scores[2]
			)
		elseif packet.best then
			receipt.Text ..= "     /     개인 최고 " .. clockText(packet.best)
		end
		footer.Text = if packet.returnIn
			then ("정거장 자동 복귀까지 %d초"):format(packet.returnIn)
			else "다른 참가자가 주행 중입니다."
		rematch.Text = if multi and packet.mode ~= "Practice" then "다시 매칭" else "다시 경기"
		return
	end
	use.Visible = packet.mode == "Item" or packet.mode == "TeamItem"
	use.Text = (if me.shield then "보호 중    " else "")
		.. (
			if me.item
				then "X   /   " .. (if me.item == "Shield"
					then "보호막"
					elseif me.item == "Pulse" then "감속 펄스"
					else me.item)
				else "다음 게이트에서 획득"
		)
	local e = t.sectors[me.cp]
	local lane = if me.branch == 2 then e.cut else e.main
	local g = lane.witness[math.min(4, me.witness + 1)]
	local x, y = mapxy(g.x, g.z)
	targetDot.Visible = packet.mode ~= "Survey"
	targetDot.Position = UDim2.fromScale(x, y)
	local hazard = false
	for _, r in ipairs(t.rocks) do
		local dx, dz = r.x - me.x, r.z - me.z
		local proj = dx * math.cos(me.yaw) + dz * math.sin(me.yaw)
		if
			proj > 0
			and proj < me.speed * 0.92 + r.r
			and math.abs(dx * math.sin(me.yaw) - dz * math.cos(me.yaw)) < r.r + 7
		then
			hazard = true
			break
		end
	end
	if packet.mode == "Survey" then
		timer.Text = "자유 탐사     /     " .. clockText(me.clock)
	end
	local nav = t.nav(me.x, me.z, me.yaw):gsub("·  R", "·  " .. config.Reset)
	local survey = packet.mode == "Survey"
	tip.Text = if survey
		then "자유 탐사   /   " .. config.Settings .. " 복귀 메뉴"
		else e.name .. "   /   " .. nav
	local alert, shade = nil, amber
	local nextSector = t.sectors[me.cp + 1]
	if me.phase == "Countdown" then
		alert = series.venues[packet.course].title .. "    /    " .. series.venues[packet.course].difficulty
		shade = mint
	elseif not survey and (me.away > 0 or nav:find("이탈") or nav:find("복귀")) then
		alert = "항로 이탈    /    " .. config.Reset .. " 복귀"
		shade = red
	elseif not survey and nav:find("역주행") then
		alert = "역주행    /    " .. config.Reset .. " 복귀"
		shade = red
	elseif hazard then
		alert = "전방 장애물"
		shade = red
	elseif not survey then
		if t.venue.dives[me.cp] and (me.air or me.fraction < 0.44) then
			local dive = t.dives[me.cp]
			local remaining = (dive.x - me.x) * dive.dx + (dive.z - me.z) * dive.dz
			alert = if me.air or remaining <= 0
				then "다이빙    /    착지 준비"
				else ("전방 낙차    /    %d stud 앞"):format(math.ceil(remaining / 10) * 10)
		elseif e.cut and me.branch == 0 then
			alert = shortcutMessage(e)
		elseif me.branch == 2 and me.fraction >= 0.76 then
			alert = "본선 합류    /    좌우 확인"
		elseif nextSector and nextSector.cut and lane.len * (1 - me.fraction) < math.max(160, me.speed * 2.1) then
			alert = shortcutMessage(nextSector)
		elseif cfg.timeout and cfg.timeout - me.clock < 20 then
			alert = ("제한 시간까지 %d초"):format(math.ceil(cfg.timeout - me.clock))
			shade = red
		elseif me.clock < 5 then
			alert = "W  가속     " .. config.Boost .. "  펄스     " .. config.Burn .. "  추진"
			shade = mint
		end
	end
	guidance.Visible = alert ~= nil
	if alert then
		guidance.Text = alert
		guidance.TextColor3 = shade
	end
end)
local function mark(id, x, z, own, yaw, team)
	if not dots[id] then
		dots[id] = ui("Frame", map, 0, 0, 0.045, 0.045)
		dots[id].AnchorPoint = Vector2.new(0.5, 0.5)
		dots[id].Size = UDim2.fromOffset(if own then 10 else 7, if own then 10 else 7)
		dots[id].ZIndex = if own then 5 else 4
		dots[id].BackgroundColor3 = if own then white elseif team and team == me.team then mint else red
		round(dots[id])
	end
	local a, b = mapxy(x, z)
	dots[id].Position = UDim2.fromScale(a, b)
	if own then
		pointer.Position = UDim2.new(a, 9 * math.cos(yaw) - 4.5, b, 9 * math.sin(yaw))
		pointer.Rotation = math.deg(yaw)
	end
end
local time = 0
local socialCamera = false
local nextLog = 0
local lastVy = 0
send("Hello")
task.spawn(function()
	while not last do
		task.wait(2)
		if not last then
			send("Hello")
		end
	end
end)
run:BindToRenderStep("FoundryFlight", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local cam = workspace.CurrentCamera
	if optics.attach(cam) then
		resetOptics()
	end
	if not cam then
		return
	end
	local now = workspace:GetServerTimeNow()
	broadcast.update(now, stage == "Lobby" or stage == "Queue")
	showroom.sync(stage, last and last.craft, last and last.profile and last.profile.skin, now)
	if settings.Visible and audioPanel.Visible then
		for k, control in pairs(volumes) do
			local v = mixer.levels[k]
			control.label.Text = v .. "%"
			control.fill.Size = UDim2.fromScale(v / 100, 1)
			control.thumb.Position = UDim2.fromScale(v / 100, 0.14)
		end
		mute.Text = if mixer.muted() then "음소거 해제" else "음소거"
		diag.Text = mixer.status()
	end
	if stage == "Lobby" or stage == "Queue" or not last then
		mixer.drive(0, "Cruise", false, false, "Garage")
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if cam.CameraType ~= Enum.CameraType.Custom then
			cam.CameraType = Enum.CameraType.Custom
		end
		if hum and cam.CameraSubject ~= hum then
			cam.CameraSubject = hum
		end
		if not socialCamera then
			socialCamera = true
			cam.FieldOfView = 70
		end
		return
	end
	socialCamera = false
	cam.CameraType = Enum.CameraType.Scriptable
	if stage ~= "Race" or not me or not snap or not worldReady then
		mixer.drive(0, "Cruise", false, false, "Garage")
		local j = leases.current()
		local venue = series.venues[last.course]
		loadTitle.Text = venue.title .. "     /     " .. venue.difficulty
		loadProgress.Size = UDim2.fromScale(math.clamp((last.loaded or 0) / math.max(1, #(last.roster or {})), 0, 1), 1)
		loadText.Text = (if j then j.status else "준비")
			.. "  |  "
			.. (last.loaded or 0)
			.. "/"
			.. #(last.roster or {})
			.. " 로드\n"
			.. loadRoster
		return
	end
	time += dt
	if time > 0.20 then
		time = 0
		transmit()
	end
	for _, s in ipairs(snap.poses) do
		local q
		if s.id == me.id then
			q = N.pose(prediction, now, step)
			q.pitch = routes.pitch(t, q)
			q.roll = q.bank or 0
			q.speed = math.sqrt(q.vx ^ 2 + q.vz ^ 2)
		else
			q = P.at(buffers[s.id], now)
		end
		if q then
			local m = body(s.id, s.model, s.skin, s.trail)
			if s.id ~= me.id and not m.PrimaryPart:FindFirstChild("Callsign") then
				local g = Instance.new("BillboardGui")
				g.Name = "Callsign"
				g.Size = UDim2.fromOffset(112, 23)
				g.StudsOffset = V(0, 3, 0)
				g.MaxDistance = 175
				g.Parent = m.PrimaryPart
				local l = title(g, 0, 0, 1, 1, s.name)
				l.TextColor3 = if s.team == 2 then color(255, 197, 118) else color(150, 237, 224)
			end
			pose(m, q.x, q.y, q.z, q.yaw, q.pitch, q.roll * fx)
			local active = s.phase == "Racing" and not settings.Visible and not result.Visible
			local power = if active and intensity > 1
				then (if s.boost == "Burn"
					then 1
					elseif s.boost == "Boost" then 0.79
					else 0.23 * math.clamp(q.speed / (cfg.top or 170), 0, 1) ^ 2) * (if intensity == 2 then 0.4 else 1)
				else 0
			mark(s.id, q.x, q.z, s.id == me.id, q.yaw, s.team)
			if s.id == me.id then
				if epoch ~= s.epoch or playing ~= active then
					resetOptics()
					epoch = s.epoch
					playing = active
				end
				updateTiles(q.x, q.z)

				local _, covered = t.nav(q.x, q.z, q.yaw)
				mixer.drive(
					q.speed,
					Rig.state(q, cfg.class, s.phase == "Racing"),
					s.phase == "Racing",
					covered,
					t.venue.theme,
					q.ground == false,
					q.vy
				)
				Rig.step(
					rig,
					dt,
					q,
					cfg.top,
					cfg.class,
					active,
					camera,
					fx ~= 1,
					intensity,
					cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y),
					clip
				)
				local mid = V(rig.x, rig.y, rig.z)
				local focus = V(rig.tx, rig.ty, rig.tz)
				cam.CFrame = CFrame.lookAt(mid, focus)
				cam.Focus = CFrame.new(focus)
				cam.FieldOfView = rig.fov
				revealHull(cam, q)
				local turn = math.sin(q.yaw - rig.yaw)
				optics.draw(dt, rig.blur * 0.22, rig.lines, blurOn, linesOn, intensity == 2, rig.state, turn)
				flux.ground(dt, q, rig.lines, T.surface, t.venue.theme, intensity == 2)
				power = rig.lines
				if trace.Visible and now >= nextLog then
					nextLog = now + 0.1
					print(
						string.format(
							"GR_CAMERA,%s,%s,%.5f,%.2f,%.3f,%.3f,%.3f,%.3f,%s",
							s.model,
							rig.state,
							dt,
							q.speed,
							rig.distance,
							rig.arm,
							rig.fov,
							if blurOn then rig.blur * 0.22 else 0,
							tostring(rig.blocked)
						)
					)
					local gx, gz = T.grade(q.x, q.z)
					local n = V(-gx, 1, -gz).Unit
					local look = cam.CFrame.LookVector
					print(
						string.format(
							"GR_RENDER,%.6f,%.6f,%.6f,%.4f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%s,%.4f,%.4f,%.4f,%.2f,%.2f,%.2f,%.3f,%.3f,%.3f",
							now,
							s.stamp,
							dt,
							prediction.error or 0,
							q.x,
							q.y,
							q.z,
							q.vx,
							q.vy,
							q.vz,
							q.yaw,
							(q.vy - lastVy) / math.max(0.001, dt),
							tostring(s.hits),
							n.X,
							n.Y,
							n.Z,
							mid.X,
							mid.Y,
							mid.Z,
							look.X,
							look.Y,
							look.Z
						)
					)
				end
				lastVy = q.vy
				if trace.Visible then
					trace.Text = string.format(
						"frame %.1f ms   sample age %.0f ms\ncorrection %.2f stud  ·  contact %d\nxyz %.1f %.1f %.1f   yaw %.2f",
						dt * 1000,
						(now - s.stamp) * 1000,
						prediction.error or 0,
						s.hits,
						q.x,
						q.y,
						q.z,
						q.yaw
					)
				end
			end
			flux.jet(m, power, s.thrustActive, intensity == 2)
			for _, tr in ipairs(trailCache[m] or {}) do
				tr.Enabled = power > 0.045
				tr.Lifetime = 0.08 + 0.26 * power
			end
		end
	end
	local g = snap.ghost
	if g then
		pose(body("ghost", last.craft, 1), g[1], g[2], g[3], g[4], 0, 0)
	elseif bodies.ghost then
		bodies.ghost:Destroy()
		bodies.ghost = nil
	end
end)
