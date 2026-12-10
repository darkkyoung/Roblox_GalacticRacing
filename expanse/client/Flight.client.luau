if not game:GetService("RunService"):IsStudio() or not script.Parent:FindFirstChild("CandidateOnly") then
	return
end
local run = game:GetService("RunService")
local rs = game:GetService("ReplicatedStorage")
local uis = game:GetService("UserInputService")
local cas = game:GetService("ContextActionService")
local player = game:GetService("Players").LocalPlayer
local net = rs:WaitForChild("FoundryNet")
local cmd, input, news, frames = net.Command, net.Input, net.State, net.Frame
local common = rs:WaitForChild("GR_Phase1")
local lib = rs:WaitForChild("Foundry")
local C, K, D = require(common.Tune), require(common.Controls), require(common.Driving)
local A, T, F, P, N =
	require(lib.Art), require(lib.Course), require(lib.Fleet), require(lib.Presentation), require(lib.Predict)
local rules = require(lib.FlightRules)
F = rules.fleet(F)
K = rules.keys(K)
D = require(lib.Arcade)(D, require(lib.Contact), T)
local G = require(lib.Sectors)
local engine = require(script.Parent.Resonator)(run)
local fx = 1
local updateTiles = function(_x, _z) end
local worldReady = false
local view = require(script.Parent.MeshView)
local route =
	{ Loop = G.prepare(T.build(require(common.Track), false)), Run = G.prepare(T.build(require(common.Track), true)) }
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
local snap
local prediction = N.new()
local mask, seq = 0, 0
local cfg = C
local t = route.Loop
local Rig = require(script.Parent.ChaseRig)
local rig = Rig.new()
local clip, insertVisual = require(script.Parent.CameraClearance).new(
	T.surface,
	t.rocks,
	{ A.landmarks(t, T.surface), A.beacons(t, T.surface) }
)
local intensity, blurOn, linesOn = 3, true, true
local trailCache = {}
local epoch, playing
local camera = 1
local screen = Instance.new("ScreenGui")
screen.Name = "FoundryFlight"
screen.ResetOnSpawn = false
screen.Parent = player:WaitForChild("PlayerGui")
local optics = require(script.Parent.SpeedFX).new(screen)
local function resetOptics()
	Rig.reset(rig)
	optics.reset()
	for _, list in pairs(trailCache) do
		for _, tr in ipairs(list) do
			tr.Enabled = false
			tr:Clear()
		end
	end
end
script.Destroying:Connect(function()
	run:UnbindFromRenderStep("FoundryFlight")
	optics.destroy()
end)
local function ui(class, parent, x, y, w, h, txt)
	local v = Instance.new(class)
	v.Position = UDim2.fromScale(x, y)
	v.Size = UDim2.fromScale(w, h)
	v.BorderSizePixel = 0
	v.BackgroundColor3 = color(20, 33, 40)
	v.BackgroundTransparency = 0.08
	if class == "TextButton" or class == "TextLabel" then
		v.Text = txt or ""
		v.TextColor3 = color(221, 241, 227)
		v.Font = Enum.Font.GothamMedium
		v.TextScaled = true
		v.TextWrapped = true
		local cs = Instance.new("UITextSizeConstraint")
		cs.MinTextSize = 9
		cs.MaxTextSize = 20
		cs.Parent = v
	end
	v.Parent = parent
	return v
end
local function btn(parent, x, y, w, h, txt, fn)
	local b = ui("TextButton", parent, x, y, w, h, txt)
	b.Activated:Connect(fn)
	return b
end
local lobby = ui("Frame", screen, 0.06, 0.12, 0.48, 0.76)
local function title(parent, x, y, w, h, s)
	local z = ui("TextLabel", parent, x, y, w, h, s)
	z.BackgroundTransparency = 1
	return z
end
title(lobby, 0.05, 0.035, 0.90, 0.07, "F I L A M E N T      /      C O P P E R   M E R I D I A N")
local head = title(lobby, 0.05, 0.107, 0.9, 0.12, "적동 자오선   /   비행 차고")
local opts = {
	Trial = "타임어택",
	Survey = "자유 탐사",
	Practice = "연습 · 페이스 기체",
	Speed = "개인 스피드",
	Team = "팀 스피드",
	Item = "개인 아이템",
	TeamItem = "팀 아이템",
	Rank = "동급 랭크",
}
local function cycle(list, key)
	return list[(table.find(list, key) or 0) % #list + 1]
end
local function send(op, arg)
	if op == "Join" and not worldReady then
		head.Text = "지형을 준비하고 있습니다…"
		return
	end
	cmd:FireServer(op, arg)
end
local mode = btn(lobby, 0.05, 0.27, 0.9, 0.09, "모드", function()
	if last then
		send("Mode", cycle({ "Trial", "Practice", "Speed", "Team", "Item", "TeamItem", "Rank", "Survey" }, last.mode))
	end
end)
local course = btn(lobby, 0.05, 0.38, 0.9, 0.09, "코스", function()
	if last then
		send("Course", cycle({ "Loop", "Run" }, last.course))
	end
end)
local craft = btn(lobby, 0.05, 0.49, 0.9, 0.09, "기체", function()
	if last then
		local list = if last.profile.owned.Tern then F.ids else { "Sable", "Iris" }
		send("Craft", cycle(list, last.craft))
	end
end)
local garage = ui("Frame", screen, 0.56, 0.12, 0.40, 0.76)
garage.Visible = false
local details = title(garage, 0.06, 0.03, 0.88, 0.27, "")
local part = 1
local selectPart
selectPart = btn(garage, 0.06, 0.32, 0.88, 0.09, "부품  /  drive", function()
	part = part % 6 + 1
	selectPart.Text = "부품  /  " .. F.parts[part]
end)
btn(garage, 0.06, 0.43, 0.88, 0.09, "선택 부품 강화  ·  60 CR", function()
	send("Shop", { "Part", part })
end)
btn(garage, 0.06, 0.54, 0.88, 0.09, "레벨 강화  ·  80 CR", function()
	send("Shop", { "Level" })
end)
btn(garage, 0.06, 0.65, 0.88, 0.10, "승급 65% · Lv3 · 실패해도 120 CR 소비", function()
	send("Shop", { "Promote" })
end)
btn(garage, 0.06, 0.77, 0.88, 0.09, "도장 변경", function()
	send("Shop", { "Skin" })
end)
btn(garage, 0.06, 0.88, 0.60, 0.07, "시즌 보상 · 75 XP", function()
	send("Shop", { "Season" })
end)
btn(garage, 0.69, 0.88, 0.25, 0.07, "닫기", function()
	garage.Visible = false
end)
btn(lobby, 0.05, 0.60, 0.9, 0.09, "정비 및 도장", function()
	garage.Visible = not garage.Visible
end)
local launch = btn(lobby, 0.05, 0.72, 0.9, 0.12, "출 격", function()
	send(if stage == "Queue" then "Start" else "Join")
end)
launch.BackgroundColor3 = color(138, 69, 41)
local hint = title(lobby, 0.05, 0.86, 0.9, 0.10, "")
local cancel = btn(lobby, 0.55, 0.14, 0.4, 0.09, "대기 취소", function()
	send("Leave")
end)
cancel.Visible = false
local hud = ui("Frame", screen, 0, 0, 1, 1)
hud.BackgroundTransparency = 1
hud.Visible = false
local timer = ui("TextLabel", hud, 0.25, 0.01, 0.5, 0.065, "")
local tach = ui("TextLabel", hud, 0.02, 0.76, 0.29, 0.12, "")
local notice = ui("TextLabel", hud, 0.32, 0.29, 0.36, 0.13, "")
local map = ui("Frame", hud, 0.825, 0.03, 0.155, 0.23)
local dots = {}
local tip = ui("TextLabel", hud, 0.80, 0.265, 0.19, 0.055, "")
local function mapxy(x, z)
	return (x + T.extentX) / (2 * T.extentX), (z + T.extentZ) / (2 * T.extentZ)
end
for _, lane in ipairs(t.mapPaths) do
	for j = 1, #lane.rows - 1, 2 do
		local p = lane.rows[j]
		local x, y = mapxy(p.x, p.z)
		local dot = ui("Frame", map, x, y, 0.018, 0.020)
		dot.BackgroundColor3 = if lane.cut then color(255, 180, 63) else color(111, 206, 198)
	end
end
local targetDot = ui("Frame", map, 0, 0, 0.039, 0.045)
targetDot.BackgroundColor3 = color(255, 251, 216)
local result = ui("Frame", hud, 0.28, 0.26, 0.44, 0.40)
local resultText = title(result, 0.06, 0.08, 0.88, 0.46, "")
local retry = false
btn(result, 0.05, 0.62, 0.43, 0.23, "다시 경기", function()
	retry = true
	send("Leave")
end)
btn(result, 0.52, 0.62, 0.43, 0.23, "차고 복귀", function()
	retry = false
	send("Leave")
end)
result.Visible = false
local trace = title(hud, 0.03, 0.10, 0.42, 0.13, "")
trace.Visible = false
local settings = ui("Frame", screen, 0.21, 0.14, 0.58, 0.69)
settings.Visible = false
local config = table.clone(K.defaults)
local binding = nil
local keysUI = {}
local function transmit()
	seq += 1
	input:FireServer(seq, mask)
	N.key(prediction, workspace:GetServerTimeNow(), mask)
end
local held = {}
local function clear()
	table.clear(held)
	mask = 0
	transmit()
end
local function toggle()
	settings.Visible = not settings.Visible
	binding = nil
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
			if binding or uis:GetFocusedTextBox() or stage ~= "Race" then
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
		settings,
		0.04 + ((i - 1) % 2) * 0.47,
		0.03 + math.floor((i - 1) / 2) * 0.084,
		0.44,
		0.076,
		a .. " : " .. config[a],
		function()
			binding = a
			keysUI[a].Text = "키 입력…"
		end
	)
end
local fxButton, levelButton, blurButton, lineButton
fxButton = btn(settings, 0.05, 0.635, 0.43, 0.078, "카메라 / 표준", function()
	fx = if fx == 1 then 0.35 else 1
	fxButton.Text = if fx == 1 then "카메라 / 표준" else "카메라 / 편안하게"
end)
levelButton = btn(settings, 0.52, 0.635, 0.43, 0.078, "속도 효과 / 표준", function()
	intensity = if intensity == 1 then 3 else intensity - 1
	levelButton.Text = "속도 효과 / " .. ({ "끔", "약하게", "표준" })[intensity]
end)
blurButton = btn(settings, 0.05, 0.73, 0.43, 0.071, "흐림 / 켬", function()
	blurOn = not blurOn
	blurButton.Text = if blurOn then "흐림 / 켬" else "흐림 / 끔"
end)
lineButton = btn(settings, 0.52, 0.73, 0.43, 0.071, "주변 속도선 / 켬", function()
	linesOn = not linesOn
	lineButton.Text = if linesOn then "주변 속도선 / 켬" else "주변 속도선 / 끔"
end)
btn(settings, 0.05, 0.83, 0.42, 0.12, "차고로 이탈", function()
	settings.Visible = false
	send("Leave")
end)
btn(settings, 0.53, 0.83, 0.42, 0.12, "닫기", toggle)
uis.InputBegan:Connect(function(io, gp)
	if binding and io.UserInputType == Enum.UserInputType.Keyboard then
		if io.KeyCode ~= Enum.KeyCode.X and K.bind(config, binding, io.KeyCode.Name) then
			keysUI[binding].Text = binding .. " : " .. config[binding]
			binding = nil
			bind()
		end
	elseif not gp and not settings.Visible and stage == "Race" and io.KeyCode == Enum.KeyCode.X then
		send("Item")
	end
end)
btn(hud, 0.01, 0.015, 0.105, 0.055, "설정 K", toggle)
local use = btn(hud, 0.73, 0.84, 0.24, 0.08, "아이템 X", function()
	send("Item")
end)
local function touch(a, x, y, label)
	local b = ui("TextButton", hud, x, y, 0.105, 0.095, label)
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
		{ "Boost", 0.535, 0.87, "니트로" },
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
		templates[id] = view.mesh(id, A.ship(id), A.colors, nil)
	end
	return templates[id]
end
local nozzles = { Sable = { 1.95, 3.62 }, Iris = { 0.96, 4.52 }, Tern = { 2.7, 3.16 } }
local function body(id, craftId, skin, trail)
	if not bodies[id] then
		local m = template(craftId):Clone()
		m.Name = "Pilot_" .. id
		for _, p in ipairs(m:GetChildren()) do
			if p:IsA("BasePart") then
				if id == "ghost" then
					p.Transparency = math.max(p.Transparency, 0.65)
				elseif p.Name == "gold" and skin == 2 then
					p.Color = color(89, 225, 203)
				elseif p.Name == "gold" and skin == 3 then
					p.Color = color(220, 116, 194)
				end
			end
		end
		if id ~= "display" and id ~= "ghost" then
			trailCache[m] = {}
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
	resetOptics()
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
news.OnClientEvent:Connect(function(s)
	last = s
	stage = s.stage
	lobby.Visible = stage ~= "Race"
	hud.Visible = not lobby.Visible
	settings.Visible = false
	garage.Visible = garage.Visible and stage == "Lobby"
	if stage ~= "Race" then
		clean()
	end
	mode.Text = "방식    /    " .. opts[s.mode]
	course.Text = "항로    /    " .. (if s.course == "Loop" then "대횡단 · 2랩" else "염원 관문 · 편도")
	craft.Text = "기체    /    " .. F.craft[s.craft].title
	head.Text = if stage == "Queue"
		then "출격 대기   " .. s.room .. " / 8"
		else "적동 자오선   /   비행 차고"
	cancel.Visible = stage == "Queue"
	launch.Text = if stage == "Queue" then (if s.host then "방장 출발" else "방장 대기") else "출 격"
	hint.Text = s.notice
		or (
			if s.mode == "Trial"
					or s.mode == "Practice"
					or s.mode == "Survey"
				then "WASD/방향키 · Ctrl 펄스 · Space 고열추진 · F 기체능력"
				else "개인 2–8인 · 팀전 4/6/8인 · AI 충원 없음"
		)
	details.Text = string.format(
		"%s   ·   Lv.%d   ·   %d CR\nXP %d   /   부품 %s",
		F.grades[s.profile.grade],
		s.profile.level,
		s.profile.credits,
		s.profile.xp,
		table.concat(s.profile.parts, " / ")
	)
	if retry and stage == "Lobby" then
		retry = false
		task.delay(0.18, function()
			if stage == "Lobby" then
				send("Join")
			end
		end)
	end
end)
-- Optional owner-imported original cue kit. No fabricated asset IDs.
local audio = rs:FindFirstChild("FoundryCues")
local prevCue
local function cue(name)
	local sound = audio and audio:FindFirstChild(name)
	if sound and sound:IsA("Sound") then
		game:GetService("SoundService"):PlayLocalSound(sound)
	end
end
frames.OnClientEvent:Connect(function(packet)
	if stage ~= "Race" then
		return
	end
	if group ~= packet.match then
		clean()
		group = packet.match
		t = route[packet.course]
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
		elseif me.cp ~= prevCue.cp then
			cue("Gate")
		end
	end
	prevCue = { match = packet.match, phase = me.phase, boost = me.boost, cp = me.cp }
	timer.Text = string.format(
		"%02d:%05.2f     •     LAP  %d/%d     •     POS  %d/%d",
		me.clock // 60,
		me.clock % 60,
		me.lap,
		me.laps,
		me.rank,
		#packet.poses
	)
	tach.Text = string.format(
		"%03d   stud/s    ·    %s\n펄스 %d%%    열 %d%%    F %s",
		me.speed,
		if me.cool > 0 then "냉각" elseif me.boost ~= "None" then me.boost elseif me.drift then "SLIDE" else "CRUISE",
		math.floor(me.charge * 100),
		math.floor(me.heat * 100),
		if me.skillCd > 0 then string.format("%.1fs", me.skillCd) else "준비"
	)
	notice.Visible = me.phase == "Countdown" or me.phase == "Racing" and me.clock < 0.7
	notice.Text = if me.phase == "Countdown" then tostring(math.ceil(me.count)) else "GO"
	result.Visible = me.phase == "Finished" or me.phase == "DNF"
	resultText.Text = string.format(
		"%s    %d위\n%.2f s   ·   %d CR%s",
		me.phase,
		me.rank,
		me.clock,
		packet.credits,
		if me.team then string.format("   팀 %d:%d", packet.scores[1], packet.scores[2]) else ""
	)
	use.Visible = packet.mode == "Item" or packet.mode == "TeamItem"
	use.Text = me.item or "다음 게이트"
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
		timer.Text = string.format("자유 탐사   •   %02d:%05.2f", me.clock // 60, me.clock % 60)
	end
	tip.Text = if packet.mode == "Survey" and not hazard
		then "자유 탐사 · K 차고"
		elseif me.away > 0 then "경로 이탈 · R 복귀"
		elseif hazard then "▲ 전방 암주"
		elseif e.cut and me.branch == 0 then "분기  청록 / 황금"
		else e.name
end)
local function mark(id, x, z, own)
	if not dots[id] then
		dots[id] = ui("Frame", map, 0, 0, 0.045, 0.045)
		dots[id].BackgroundColor3 = if own then color(255, 175, 66) else color(76, 255, 219)
	end
	local a, b = mapxy(x, z)
	dots[id].Position = UDim2.fromScale(a, b)
end
local time = 0
local garageCraft
local nextLog = 0
local lastVy = 0
-- Load before joining or receiving race packets. No render callback performs mesh generation.
for _, id in ipairs(F.ids) do
	template(id)
end
task.spawn(function()
	updateTiles = view.world(route.Loop, A, T, workspace, insertVisual)
	worldReady = true
	send("Hello")
end)
task.spawn(function()
	while not last do
		task.wait(2)
		if worldReady and not last then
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
	cam.CameraType = Enum.CameraType.Scriptable
	local now = workspace:GetServerTimeNow()
	if stage ~= "Race" or not me or not snap then
		engine(0, false, fx, false)
		local id = if last then last.craft else "Sable"
		if garageCraft ~= id or not bodies.display then
			if bodies.display then
				bodies.display:Destroy()
				bodies.display = nil
			end
			garageCraft = id
		end
		pose(body("display", id, if last then last.profile.skin else 1), 4090, 5, 0, now * 0.21, 0, 0)
		cam.CFrame = CFrame.lookAt(V(4108, 10, 22), V(4085, 4, -2))
		cam.FieldOfView = 52
		return
	end
	if bodies.display then
		bodies.display:Destroy()
		bodies.display = nil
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
			local gx, gz = T.grade(q.x, q.z)
			q.pitch = math.atan(gx * math.cos(q.yaw) + gz * math.sin(q.yaw))
			q.roll = q.bank or 0
			q.speed = math.sqrt(q.vx ^ 2 + q.vz ^ 2)
		else
			q = P.at(buffers[s.id], now)
		end
		if q then
			local m = body(s.id, s.model, s.skin, s.trail)
			pose(m, q.x, q.y, q.z, q.yaw, q.pitch, q.roll * fx)
			local active = s.phase == "Racing" and not settings.Visible and not result.Visible
			local power = if active and intensity > 1
				then (if s.boost == "Burn"
					then 1
					elseif s.boost == "Boost" then 0.79
					else 0.23 * math.clamp(q.speed / (cfg.top or 170), 0, 1) ^ 2) * (if intensity == 2 then 0.4 else 1)
				else 0
			mark(s.id, q.x, q.z, s.id == me.id)
			if s.id == me.id then
				if epoch ~= s.epoch or playing ~= active then
					resetOptics()
					epoch = s.epoch
					playing = active
				end
				updateTiles(q.x, q.z)
				engine(q.speed, s.boost ~= "None", fx, true)
				Rig.step(
					rig,
					dt,
					q,
					cfg.top,
					s.model,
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
				optics.draw(dt, rig.blur, rig.lines, blurOn, linesOn, intensity == 2)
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
							if blurOn then rig.blur else 0,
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
