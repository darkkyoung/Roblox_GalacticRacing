local Deck = {}
local V = Vector3.new
local rgb = Color3.fromRGB
local ink, slate, white, mint, orange, muted =
	rgb(9, 18, 34), rgb(34, 52, 75), rgb(246, 252, 255), rgb(73, 236, 255), rgb(255, 171, 70), rgb(176, 201, 224)
local green, red = rgb(109, 255, 174), rgb(255, 100, 91)
local left, right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local function rect(root, x, y, w, h, c, kind)
	local p = Instance.new(kind or "Frame")
	p.BackgroundColor3 = c or ink
	p.BorderSizePixel = 0
	p.Position = UDim2.fromOffset(x, y)
	p.Size = UDim2.fromOffset(w, h)
	p.Parent = root
	return p
end
local function round(p, r)
	local ui = Instance.new("UICorner")
	ui.CornerRadius = UDim.new(0, r or 6)
	ui.Parent = p
	return p
end
local function text(root, x, y, w, h, msg, size, c, align)
	local p = rect(root, x, y, w, h, nil, "TextLabel")
	p.BackgroundTransparency = 1
	p.TextColor3 = c or white
	p.Text = msg
	p.Font = if size >= 18 then Enum.Font.GothamBold else Enum.Font.GothamMedium
	p.TextSize = size
	p.TextXAlignment = align or Enum.TextXAlignment.Center
	return p
end
local function pin(p, x, y, a, b)
	p.AnchorPoint = Vector2.new(x, y)
	p.Position = UDim2.new(x, a, y, b)
	return p
end
local function tint(p, a, b, angle)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(a, b)
	g.Rotation = angle or 0
	g.Parent = p
	return p
end
local function shell(root, x, y, w, h)
	local p = round(rect(root, x, y, w, h, white))
	p.BackgroundTransparency = 0.16
	return tint(p, rgb(22, 40, 61), rgb(4, 12, 26), 35)
end
local function border(p, color, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = 1.5
	s.Transparency = transparency or 0.35
	s.Parent = p
	return s
end
local names = {
	LeftControl = "Ctrl",
	RightControl = "R Ctrl",
	LeftShift = "Shift",
	RightShift = "R Shift",
	LeftAlt = "Alt",
	RightAlt = "R Alt",
	Return = "Enter",
}
local function keyName(k)
	return names[k.Name] or k.Name
end
local function clock(n)
	n = math.floor(n * 1000) / 1000
	return ("%02d:%06.3f"):format(math.floor(n / 60), n % 60)
end
function Deck.fit(points, yaw, pitch, aspect)
	local cx, sz, up, flat = math.cos(yaw), math.sin(yaw), math.sin(pitch), math.cos(pitch)
	local h = math.tan(math.rad(16)) * 0.84
	local w = h * aspect
	local l, r, b, t, depth = -math.huge, -math.huge, -math.huge, -math.huge, -math.huge
	for _, p in ipairs(points) do
		local along = p[1] * cx + p[3] * sz
		local x, y, z = p[1] * sz - p[3] * cx, p[2] * flat - along * up, along * flat + p[2] * up
		l, r = math.max(l, z - x / w), math.max(r, z + x / w)
		b, t = math.max(b, z - y / h), math.max(t, z + y / h)
		depth = math.max(depth, z)
	end
	local d = math.max((l + r) / 2, (b + t) / 2, depth + 1)
	local dx, dy = (r - l) * w / 2, (t - b) * h / 2
	local x, y, z = sz * dx - cx * up * dy, flat * dy, -cx * dx - sz * up * dy
	return x + cx * flat * d, y + up * d, z + sz * flat * d, x, y, z
end
local function map(root, t, x, y, w, h, color)
	local points = {}
	local lo, hi, l, r = math.huge, -math.huge, math.huge, -math.huge
	for i = 0, 120 do
		local q = t.sample(t.length * i / 120)
		lo = math.min(lo, q.x)
		hi = math.max(hi, q.x)
		l = math.min(l, q.z)
		r = math.max(r, q.z)
		table.insert(points, q)
	end
	local scale = math.min(w / (hi - lo), h / (r - l))
	local function xy(q)
		return x + w / 2 + scale * (q.x - (hi + lo) / 2), y + h / 2 + scale * (q.z - (l + r) / 2)
	end
	for i = 1, 120 do
		local a, b = xy(points[i])
		local c, d = xy(points[i + 1])
		local p = rect(root, 0, 0, math.sqrt((a - c) ^ 2 + (b - d) ^ 2) + 2, 3, if i <= 3 then white else color)
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.Position = UDim2.fromOffset((a + c) / 2, (b + d) / 2)
		p.Rotation = math.deg(math.atan2(d - b, c - a))
	end
	if t.branch then
		local last = t.branch.point(0)
		for i = 1, 19 do
			local now = t.branch.point(t.branch.span * i / 19)
			local a, b = xy(last)
			local c, d = xy(now)
			local line = rect(root, 0, 0, math.max(1, math.sqrt((c - a) ^ 2 + (d - b) ^ 2) * 0.88), 2, orange)
			line.AnchorPoint = Vector2.new(0.5, 0.5)
			line.Position = UDim2.fromOffset((a + c) / 2, (b + d) / 2)
			line.Rotation = math.deg(math.atan2(d - b, c - a))
			last = now
		end
	end
	for _, lane in ipairs(t.lanes) do
		if lane.point then
			for i = 0, 10 do
				local a, b = xy(lane.point(i / 10))
				rect(root, a - 1, b - 1, 2.5, 2.5, if lane.kind == "Gate" then green else mint)
			end
		end
		if lane.kind ~= "Hidden" then
			local sx, sy = xy(t.sample(lane.from))
			local blip = rect(root, sx - 3, sy - 3, 6, 6, if lane.kind == "Gate" then green else rgb(47, 161, 255))
			blip.Rotation = 45
		end
	end
	-- Shortcuts are amber, normal jumps white. The map is static during a race.
	for _, j in ipairs(t.jumps or {}) do
		local sx, sy = xy(t.sample(j.d))
		local mark = rect(root, sx - 3, sy - 3, 6, 6, if j.shortcut then orange else white)
		mark.Rotation = 45
	end
	local a, b = xy(points[1])
	round(rect(root, a - 4, b - 4, 8, 8, white), 5)
	return xy
end
function Deck.new(o)
	local screen, uis, mixer = o.screen, o.input, o.audio
	local function canvas()
		local p = rect(screen, 0, 0, 1280, 680)
		p.BackgroundTransparency = 1
		pin(p, 0.5, 0.5, 0, 0)
		local u = Instance.new("UIScale")
		u.Parent = p
		local function fit()
			local scale = math.min(
				screen.AbsoluteSize.X / 842,
				screen.AbsoluteSize.Y / 680,
				math.max(1, screen.AbsoluteSize.X / 1280)
			)
			u.Scale = math.max(0.25, scale)
		end
		fit()
		screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		return p
	end
	local stage = canvas()
	local function btn(root, x, y, w, h, label, hot, fn)
		local p = round(rect(root, x, y, w, h, if hot then mint else slate, "TextButton"))
		p.TextColor3 = if hot then ink else white
		p.TextSize = 16
		p.Text = label
		p.Font = Enum.Font.GothamBold
		p.Activated:Connect(function()
			mixer.cue("UI")
			fn()
		end)
		return p
	end
	local base = round(rect(stage, 349, 588, 582, 66))
	local title = shell(screen, 0, 0, 306, 62)
	local titleScale = Instance.new("UIScale")
	titleScale.Parent = title
	local function fitTitle()
		local w = screen.AbsoluteSize.X
		titleScale.Scale = math.clamp(w / 1280, 0.70, 1.4)
		pin(title, 0, 0, math.min(22, w * 0.025), 14)
	end
	fitTitle()
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitTitle)
	rect(title, 0, 6, 3, 50, mint)
	text(title, 17, 4, 283, 30, "GALACTIC RACING     /     v0.20", 15, mint, Enum.TextXAlignment.Left)
	local identity = text(title, 17, 32, 255, 22, "", 14, muted, Enum.TextXAlignment.Left)
	local status = round(rect(stage, 329, 542, 622, 62))
	local msg = text(status, 10, 4, 601, 24, "", 16, orange)
	local detail = text(status, 10, 30, 602, 25, "", 14, muted)
	local cancel = btn(stage, 536, 611, 208, 43, "참가 취소", false, o.leave)
	local panel = round(rect(stage, 238, 65, 804, 540))
	local hud = rect(screen, 0, 0, 0, 0)
	hud.Name = "RaceHUD"
	hud.BackgroundTransparency = 1
	hud.Size = UDim2.fromScale(1, 1)
	hud.Visible = false
	-- Keep the pilot's view open. Scaling the edge anchors independently avoids
	-- pinching the instruments into the center on ultrawide and tall displays.
	local scales = {}
	local function dock(name, w, h, sx, sy, ax, ay)
		local box = rect(hud, 0, 0, w, h)
		box.Name = name
		box.AnchorPoint = Vector2.new(ax, ay)
		box.Position = UDim2.fromScale(sx, sy)
		box.BackgroundTransparency = 1
		local u = Instance.new("UIScale")
		u.Parent = box
		scales[name] = u
		return box
	end
	local function fitHud()
		local w, h = math.max(1, screen.AbsoluteSize.X), math.max(1, screen.AbsoluteSize.Y)
		local corner = math.min(w / 740, h / 535, math.max(0.74, math.min(w / 1220, h / 680)))
		local compact = w / h < 1
		for _, u in pairs(scales) do
			u.Scale = corner
		end
		scales.Engine.Scale = math.min(w / 505, h / 505, math.max(corner, 0.82))
		scales.StartGauge.Scale = math.min(w / 564, h / 410, math.max(corner, 0.84))
		scales.Cue.Scale = math.min((w * 0.478 - 224 * corner) / 128, h / 500, math.max(corner, 0.84))
		scales.BoostReady.Scale = math.min(corner * 1.07, w / 725)
		scales.Equipment.Scale = math.min(corner, w / 900)
		scales.Equipment.Parent.Position = UDim2.new(
			0.021,
			0,
			0.965,
			if w * 0.47 < 225 * scales.Engine.Scale + 208 * scales.Equipment.Scale
				then -108 * scales.Engine.Scale
				else 0
		)
		scales.Radar.Scale = if compact then corner * 0.85 else corner
		local tight = w * 0.472 - 189 * scales.BoostReady.Scale < 223 * scales.Engine.Scale
		scales.BoostReady.Parent.Position =
			UDim2.new(0.972, 0, 0.975, if tight then -104 * scales.Engine.Scale else -8 * corner)
	end
	local function glyph(root, x, y, w, h, value, size, c, align)
		local label = text(root, x, y, w, h, value, size, c, align)
		label.Font = Enum.Font.GothamBlack
		label.RichText = true
		label.TextStrokeTransparency = 0.23
		label.TextStrokeColor3 = ink
		return label
	end
	local function slash(root, x, y, w, h, c, angle)
		local p = rect(root, x, y, w, h, c)
		p.Rotation = angle or 25
		return p
	end
	local function chevron(root, x, y, dx, thick, c)
		slash(root, x, y - dx * 0.36, dx, thick, c, 48)
		slash(root, x, y + dx * 0.36, dx, thick, c, -48)
	end
	local azure = rgb(40, 132, 255)
	local gold = rgb(255, 215, 50)
	local types = { rgb(82, 216, 255), rgb(210, 167, 255), rgb(255, 163, 64), rgb(118, 253, 178), rgb(174, 135, 255) }
	local function symbol(root, id, c)
		-- Vector symbols avoid unregistered texture IDs and missing font glyphs.
		if id == 1 then
			round(rect(root, 4, 4, 25, 24, c), 6)
			slash(root, 11, 18, 11, 11, c, 45)
			round(rect(root, 8, 8, 17, 15, ink), 4)
		elseif id == 2 then
			for j = 0, 1 do
				chevron(root, 1 + 11 * j, 15, 17, 4, c)
			end
		elseif id == 3 then
			slash(root, 12, 1, 8, 17, c, 27)
			slash(root, 13, 14, 8, 17, c, 27)
			rect(root, 7, 13, 19, 5, c)
		elseif id == 4 then
			rect(root, 14, 3, 5, 26, c)
			rect(root, 7, 8, 19, 4, c)
			slash(root, 2, 21, 17, 5, c, 36)
			slash(root, 14, 21, 17, 5, c, -36)
		else
			for j = 0, 2 do
				slash(root, 4 + j * 10, 4, 5, 25, c, 21)
			end
		end
	end
	local tac = dock("Equipment", 204, 97, 0.021, 0.965, 0, 1)
	local slots = {}
	for i, key in ipairs({ "Q", "E" }) do
		local row = shell(tac, 0, (i - 1) * 50, 202, 45)
		local cap = glyph(row, 4, 3, 47, 35, key, 19, mint)
		cap.TextTruncate = Enum.TextTruncate.AtEnd
		local name = text(row, 51, 3, 100, 35, "", 16, white, left)
		local value = text(row, 149, 3, 45, 35, "", 14, mint, right)
		local bar = rect(row, 5, 39, 192, 3, mint)
		slots[key] = { key = cap, name = name, bar = bar, value = value }
	end
	local ranks = dock("Order", 211, 325, 0.021, 0.035, 0, 0)
	local rank = glyph(ranks, 0, -6, 65, 86, "", 74, white)
	tint(rank, rgb(255, 250, 170), rgb(255, 178, 10), 87)
	local suffix = glyph(ranks, 57, 23, 48, 44, "", 30, gold, left)
	local total = glyph(ranks, 103, 22, 84, 45, "", 29, white, left)
	local rows = {}
	for i = 1, 8 do
		local row = round(rect(ranks, 0, 83 + 30 * (i - 1), 206, 27, ink), 5)
		local stripe = slash(row, 36, 8, 5, 11, white)
		local stripe2 = slash(row, 44, 8, 3, 11, white)
		local num = glyph(row, 0, 0, 33, 27, ("<i>%d</i>"):format(i), 17, white)
		local name = text(row, 58, 0, 141, 27, "", 16, white, left)
		name.Font = Enum.Font.GothamBold
		name.TextTruncate = Enum.TextTruncate.AtEnd
		rows[i] = { row = row, num = num, name = name, mark = stripe, tip = stripe2 }
	end
	local clockbox = dock("RaceClock", 223, 132, 0.978, 0.033, 1, 0)
	for j = 1, 3 do
		for k = 0, 1 do
			slash(clockbox, j * 17 - 18 + k * 6, 29 - k * 10, 9, 8, if j == 3 then mint else azure)
		end
	end
	local currentLap = glyph(clockbox, 49, -4, 51, 66, "", 54, white, right)
	tint(currentLap, white, rgb(156, 223, 255), 85)
	local lapTotal = glyph(clockbox, 103, 13, 120, 46, "<i>/ 3 LAP</i>", 27, white, right)
	local function chronograph(y, titleText)
		local row = shell(clockbox, 17, y, 206, 29)
		slash(row, 1, 5, 3, 19, mint)
		glyph(row, 14, 1, 57, 26, "<i>" .. titleText .. "</i>", 15, mint, left)
		return text(row, 76, 0, 118, 29, "", 18, white, right), row
	end
	local elapsed = chronograph(61, "TIME")
	local best, bestRow = chronograph(94, "BEST")
	local radar = dock("Radar", 190, 158, 0.978, 0.445, 1, 0.5)
	local rim = shell(radar, 0, 0, 190, 158)
	border(rim, white, 0.55)
	rect(rim, 10, 0, 36, 2, mint)
	rect(rim, 144, 156, 36, 2, mint)
	local plot = rect(radar, 0, 0, 190, 158)
	plot.BackgroundTransparency = 1
	local markers = {}
	for i = 1, 7 do
		local m = round(rect(radar, 0, 0, 8, 8, white), 8)
		border(m, ink, 0.18)
		m.Visible = false
		markers[i] = m
	end
	local selfPin = round(rect(radar, 0, 0, 12, 12, mint), 8)
	selfPin.AnchorPoint = Vector2.new(0.5, 0.5)
	border(selfPin, ink, 0)
	local pointer = rect(selfPin, 7, 2, 8, 8, mint)
	pointer.Rotation = 45
	local place
	local speed = dock("Engine", 444, 96, 0.5, 0.975, 0.5, 1)
	local gauge = shell(speed, 38, 1, 368, 26)
	border(gauge, white, 0.28)
	local bar = rect(gauge, 76, 6, 283, 14, slate)
	local fill = rect(bar, 0, 0, 0, 14, white)
	tint(fill, white, rgb(116, 218, 255), 95)
	for i = 1, 9 do
		slash(bar, i * 28.3 - 1, 0, 2, 14, ink)
	end
	local energy = glyph(gauge, 3, 0, 72, 26, "", 15, mint)
	local speedBox = shell(speed, 39, 35, 366, 59)
	local material = text(speedBox, 6, 16, 84, 30, "", 15, mint)
	local speedRim = border(speedBox, mint, 0.18)
	local speedMark = rect(speedBox, 89, 57, 188, 3, mint)
	local number = glyph(speedBox, 97, 0, 127, 58, "", 50, white, right)
	glyph(speedBox, 232, 18, 95, 34, "<i>stud/s</i>", 17, white, left)
	for sign = -1, 1, 2 do
		local stripe = slash(speed, 215 + sign * 203, 44, 13, 40, white, -sign * 30)
		tint(stripe, white, mint, 95)
		slash(speed, 220 + sign * 191, 45, 3, 39, azure, -sign * 30)
	end
	local ready = dock("BoostReady", 189, 82, 0.972, 0.946, 1, 1)
	local keyCard = shell(ready, 0, 25, 112, 35)
	border(keyCard, white, 0.4)
	local readyKey = glyph(keyCard, 4, 1, 94, 33, "", 18, white)
	readyKey.TextTruncate = Enum.TextTruncate.AtEnd
	local badge = round(rect(ready, 98, 1, 91, 79, white), 12)
	tint(badge, rgb(23, 110, 232), rgb(9, 37, 84), 77)
	local glow = border(badge, mint, 0)
	glow.Thickness = 3
	for i = 1, 3 do
		chevron(badge, 17 * i - 2, 34, 22, 7, if i == 3 then white else mint)
	end
	ready.Visible = false

	-- Countdown instrument and charge instrument are mutually exclusive.
	local launch = dock("StartGauge", 524, 114, 0.5, 0.937, 0.5, 1)
	local dash = shell(launch, 0, 0, 524, 114)
	local launchRim = border(dash, mint, 0.24)
	local countdown = glyph(dash, 7, 6, 92, 100, "", 75, white)
	local throttle = glyph(dash, 110, 7, 112, 32, "", 24, white, left)
	local hint = text(dash, 221, 9, 283, 28, "", 16, white, right)
	local band = rect(dash, 111, 49, 390, 24, slate)
	-- 0..65 weak, 65..90 good, 90..100 perfect, above 100 latched overload.
	local target = rect(band, 292.5, 0, 32.5, 24, green)
	local danger = rect(band, 325, 0, 65, 24, red)
	local warm = rect(band, 211.25, 0, 81.25, 24, azure)
	warm.BackgroundTransparency = 0.6
	local charge = rect(band, 0, 0, 1, 24, mint)
	charge.BackgroundTransparency = 0.22
	local needle = rect(band, 0, -5, 4, 34, white)
	border(needle, ink, 0.35)
	for _, mark in ipairs({ 0, 65, 90, 100, 120 }) do
		local x = mark * 3.25
		local color = if mark > 100 then red elseif mark >= 90 then green else muted
		rect(band, x - 1, 0, 2, 24, ink)
		text(band, x - 17, 29, 34, 22, tostring(mark), 13, color)
	end
	local cue = dock("Cue", 252, 46, 0.5, 0.073, 0.5, 0)
	local cueBox = shell(cue, 0, 0, 252, 46)
	local accent = rect(cueBox, 28, 44, 196, 2, mint)
	local banner = glyph(cueBox, 4, 0, 244, 46, "", 19, mint)
	cue.Visible = false
	fitHud()
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitHud)
	local wasEnabled
	local function playerList(racing)
		if racing == (wasEnabled ~= nil) then
			return
		end
		-- Roblox's default scoreboard can cover both the clock and the minimap.
		pcall(function()
			local starter = game:GetService("StarterGui")
			local list = Enum.CoreGuiType.PlayerList
			if racing and wasEnabled == nil then
				wasEnabled = starter:GetCoreGuiEnabled(list)
				starter:SetCoreGuiEnabled(list, false)
			elseif not racing and wasEnabled ~= nil then
				starter:SetCoreGuiEnabled(list, wasEnabled)
				wasEnabled = nil
			end
		end)
	end

	local counting = false
	local page, drag, keyWait, slider, preview = nil, nil, nil, nil, nil
	local orbit, elev = -0.62, 0.38
	local compare = true
	local line = {
		Sable = "균형형   ·   첫 시승에 추천해요",
		Iris = "고속형   ·   직선에서 앞서 나가요",
		Tern = "선회형   ·   연속 코너에 강해요",
		Manta = "민첩형   ·   가속과 선회가 가장 빨라요",
		Vector = "최고속형   ·   긴 직선에서 가장 빨라요",
		Anvil = "안정형   ·   미끄러짐을 가장 빨리 잡아요",
	}
	local function instruments(id)
		local graph = shell(panel, 496, 70, 284, 286)
		graph.Name = "Comparison"
		border(graph, rgb(60, 112, 140))
		text(graph, 16, 8, 126, 28, "기체 성능", 17, white, left)
		text(graph, 139, 9, 128, 26, "장착  /  " .. o.craft, 14, orange, right)
		local function metric(name, idx)
			local data = o.P.stats[name]
			return if idx == 5 then data[1] * 1.6 else data[idx]
		end
		for i, caption in ipairs({ "최고 속도", "가속", "선회", "안정성", "부스터 목표 속도" }) do
			local lo, hi = math.huge, -math.huge
			for _, craft in ipairs(o.S.ids) do
				local x = metric(craft, i)
				lo, hi = math.min(lo, x), math.max(hi, x)
			end
			local function span(name)
				return math.floor(25 + 222 * (metric(name, i) - lo) / math.max(0.0001, hi - lo) + 0.5)
			end
			local y = 39 + (i - 1) * 41
			local fmt = ({ "%d stud/s", "%d", "%.2f", "%.1f", "%.1f stud/s" })[i]
			text(graph, 16, y, 144, 23, caption, 15, muted, left)
			text(graph, 145, y, 122, 23, fmt:format(metric(id, i)), 15, white, right)
			round(rect(graph, 16, y + 25, 251, 7, rgb(43, 67, 88)), 3)
			local fill = round(rect(graph, 16, y + 25, span(id), 7, white), 3)
			fill.Name = "Stat" .. i
			tint(fill, rgb(33, 127, 246), mint, 0)
			local mark = rect(graph, 15 + span(o.craft), y + 22, 3, 13, orange)
			mark.Name = "Equipped" .. i
		end
		text(graph, 13, 249, 258, 23, "6종 상대 비교   /   주황 선은 장착값", 13, muted)
	end

	local function clear()
		drag = nil
		slider = nil
		keyWait = nil
		preview = nil
		panel:ClearAllChildren()
	end
	local function button(x, y, w, h, label, hot, fn)
		return btn(panel, x, y, w, h, label, hot, fn)
	end
	local function show(kind)
		clear()
		page = kind
		panel.Visible = kind ~= nil
		base.Visible = o.phase == "Lobby" and not kind
		title.Visible = base.Visible
		status.Visible = (o.phase == "Load" or o.phase == "Queue") and not kind
		cancel.Visible = status.Visible
		hud.Visible = o.phase == "Frame" and not kind
		playerList(o.phase == "Frame")
		identity.Text = "공용 격납고     /     " .. o.craft
		if not kind then
			return
		end
		local titles = {
			Garage = "기체 선택",
			Play = "개인 스피드전",
			Gear = "전술 장비    /    2 슬롯",
			Settings = "설정",
			Audio = "음향",
			Keys = "키 조작",
			Result = "경기 결과",
		}
		text(panel, 26, 10, 463, 54, titles[kind], 24, white, Enum.TextXAlignment.Left)
		if kind ~= "Result" then
			button(
				675,
				15,
				104,
				40,
				if kind == "Audio" or kind == "Keys" or kind == "Gear" then "뒤로" else "닫기",
				false,
				function()
					if kind == "Gear" then
						show("Play")
					elseif kind == "Audio" or kind == "Keys" then
						show("Settings")
					else
						show(nil)
					end
				end
			)
		end
		if kind == "Garage" then
			local width = if compare then 460 else 756
			button(510, 15, 151, 40, if compare then "기체 크게 보기" else "성능 보기", false, function()
				compare = not compare
				show("Garage")
			end)
			if compare then
				instruments(o.choice)
			end
			local view = round(rect(panel, 24, 70, width, 286, rgb(26, 44, 65), "ViewportFrame"))
			view.Active = true
			view.Ambient = rgb(170, 183, 197)
			view.LightColor = rgb(255, 235, 210)
			view.LightDirection = V(-0.5, -0.9, 0.32)
			local cam = Instance.new("Camera")
			cam.FieldOfView = 32
			cam.Parent = view
			view.CurrentCamera = cam
			local id = o.choice
			local m = o.templates[id]:Clone()
			m:PivotTo(CFrame.new())
			m.Parent = view
			local points = o.S.ship(id).v
			preview = function()
				local x, y, z, u, v, w = Deck.fit(points, orbit, elev, width / 286)
				cam.CFrame = CFrame.lookAt(V(x, y, z), V(u, v, w))
			end
			preview()
			view.InputBegan:Connect(function(io)
				if io.UserInputType == Enum.UserInputType.MouseButton1 then
					drag = io.Position
				end
			end)
			text(panel, 41, 80, 205, 36, id, 23, mint, Enum.TextXAlignment.Left)
			text(panel, width - 234, 313, 245, 34, "드래그해서 회전", 14, muted, Enum.TextXAlignment.Right)
			for i, name in ipairs(o.S.ids) do
				button(24 + (i - 1) * 127, 367, 120, 42, name, id == name, function()
					o.choice = name
					show("Garage")
				end)
			end
			text(panel, 26, 421, 422, 35, line[id], 16, mint, left)
			text(panel, 441, 421, 337, 35, "공통   /   초당 7% 충전    추진 2.5초", 14, muted, right)
			button(
				25,
				469,
				754,
				49,
				if o.craft == id then "장착 중   /   " .. id else id .. "   장착",
				true,
				function()
					o.craft = id
					o.display()
					show(nil)
				end
			)
		elseif kind == "Play" then
			text(
				panel,
				25,
				62,
				750,
				28,
				if o.solo
					then "Studio 단독 시승    /    3랩    /    출발 직전 1이 뜨면 가속해 90~100%에 맞추세요"
					else "2~8인    /    3랩    /    같은 코스를 선택한 플레이어끼리 출발",
				16,
				muted,
				Enum.TextXAlignment.Left
			)
			for i, v in ipairs(o.C.routes) do
				local t = o.C.get(i)
				local x = (i - 1) * 191 + 23
				local card = round(rect(panel, x, 109, 182, 295, slate))
				local hue = ({ mint, orange, rgb(179, 188, 255), gold })[i]
				text(card, 0, 10, 182, 30, "0" .. i .. "    /    " .. v.level, 16, hue)
				map(card, t, 11, 52, 160, 122, hue)
				text(card, 0, 188, 182, 37, v.name, 20)
				text(card, 0, 226, 182, 27, ("랩당 %s stud"):format(math.floor(t.length + 0.5)), 15, muted)
				btn(card, 8, 255, 166, 33, if o.route == i then "선택됨" else "선택", o.route == i, function()
					o.route = i
					show("Play")
				end)
			end
			text(panel, 25, 408, 754, 26, o.C.routes[o.route].note, 16, muted)
			text(
				panel,
				25,
				435,
				754,
				24,
				"연두  개폐 격벽     /     파랑  "
					.. keyName(o.bind.drift)
					.. " 드리프트     /     황금  부스터 점프",
				15,
				mint
			)
			local first, second = o.kit[1], o.kit[2]
			local need = o.stock[first] < 1 or o.stock[second] < 1
			local label = keyName(o.bind.slotQ)
				.. " "
				.. o.P.items[first].name
				.. "    "
				.. keyName(o.bind.slotE)
				.. " "
				.. o.P.items[second].name
			button(25, 468, 364, 50, "장비   /   " .. label, false, function()
				show("Gear")
			end)
			button(
				399,
				468,
				380,
				50,
				if need
					then "장비 보급 필요"
					else o.craft .. "   /   " .. o.C.routes[o.route].name .. "   ·   참가",
				true,
				o.join
			)
		elseif kind == "Gear" then
			for i, slot in ipairs({ "Q", "E" }) do
				local id = o.kit[i]
				local b = button(
					25 + (i - 1) * 382,
					70,
					372,
					58,
					keyName(o.bind["slot" .. slot]) .. "    " .. o.P.items[id].label .. "    ×" .. o.stock[id],
					i == o.edit,
					function()
						o.edit = i
						show("Gear")
					end
				)
				b.TextSize = 18
			end
			text(
				panel,
				25,
				132,
				754,
				30,
				"슬롯을 고른 뒤 장비를 누르세요.    /    경기당 각 1회   ·   사용 성공 시에만 차감",
				15,
				muted
			)
			for id, item in ipairs(o.P.items) do
				local y = 166 + (id - 1) * 56
				local row = round(rect(panel, 25, y, 754, 51, slate), 8)
				local icon = rect(row, 12, 10, 34, 34)
				icon.BackgroundTransparency = 1
				symbol(icon, id, types[id])
				text(row, 57, 0, 156, 51, item.label, 17, types[id], left)
				text(row, 212, 0, 382, 51, item.info, 15, white, left)
				text(row, 594, 0, 47, 51, "×" .. o.stock[id], 16, if o.stock[id] == 0 then red else muted)
				local which = table.find(o.kit, id)
				btn(
					row,
					650,
					6,
					96,
					39,
					if which
						then keyName(o.bind[if which == 1 then "slotQ" else "slotE"]) .. " 장착"
						elseif o.stock[id] < 1 then "소진"
						else "선택",
					which ~= nil,
					function()
						if o.stock[id] < 1 then
							return
						end
						local old = o.kit[o.edit]
						if which then
							o.kit[which] = old
						end
						o.kit[o.edit] = id
						o.edit = 3 - o.edit
						show("Gear")
					end
				).Name = "Equip"
					.. id
			end
			button(25, 468, 300, 50, "시승용 무료 보급   /   각 3개", false, o.supply)
			button(335, 468, 444, 50, "출격 준비로 돌아가기", true, function()
				show("Play")
			end)
		elseif kind == "Settings" then
			button(25, 89, 369, 65, "음향", false, function()
				show("Audio")
			end)
			button(409, 89, 369, 65, "키 조작", false, function()
				show("Keys")
			end)
			for j, item in ipairs({
				{ "blur", "화면 흐림" },
				{ "lines", "속도선" },
				{ "shake", "카메라 진동" },
			}) do
				button(
					25 + (j - 1) * 256,
					171,
					242,
					65,
					item[2] .. "   /   " .. (if o[item[1]] then "켬" else "끔"),
					false,
					function()
						o[item[1]] = not o[item[1]]
						show(kind)
					end
				)
			end
			button(
				25,
				253,
				754,
				56,
				"카메라   /   " .. ({ "표준", "근접", "원거리" })[o.cam],
				false,
				function()
					o.cam = o.cam % 3 + 1
					show(kind)
				end
			)
			if o.phase == "Frame" then
				button(25, 347, 754, 48, "경기 포기 · 선내 복귀", false, o.leave)
			end
			button(25, 468, 754, 50, "완료", true, function()
				show(nil)
			end)
		elseif kind == "Keys" then
			for i, key in ipairs(o.order) do
				local v = o.bind[key]
				button(
					23 + (i - 1) % 2 * 383,
					74 + math.floor((i - 1) / 2) * 66,
					373,
					56,
					o.names[key] .. "     /     " .. v.Name,
					false,
					function(b)
						keyWait = key
						text(
							panel,
							25,
							412,
							754,
							30,
							"새 키를 누르세요  ·  중복 키는 교환됩니다",
							16,
							orange
						)
					end
				)
			end
			button(25, 466, 754, 51, "기본 키 복원", true, function()
				o.bind = table.clone(o.default)
				show(kind)
			end)
		elseif kind == "Audio" then
			for j, item in ipairs({
				{ "Master", "전체" },
				{ "Engine", "엔진" },
				{ "SFX", "효과음" },
				{ "Ambience", "환경" },
				{ "Music", "음악" },
			}) do
				local key = item[1]
				local y = j * 65 + 20
				text(panel, 23, y, 125, 43, item[2], 17)
				local strip = btn(panel, 155, y, 504, 40, "", false, function() end)
				local level = round(rect(strip, 0, 0, 1, 40, mint))
				local label = text(panel, 671, y, 93, 42, "", 16)
				local function adjust(x)
					if x then
						mixer.adjust(
							key,
							math.floor(
								math.clamp((x - strip.AbsolutePosition.X) / math.max(strip.AbsoluteSize.X, 1), 0, 1)
										* 100
									+ 0.5
							) - mixer.levels[key]
						)
					end
					local n = mixer.levels[key]
					level.Size = UDim2.fromScale(n / 100, 1)
					level.Visible = n > 0
					label.Text = n .. "%"
				end
				strip.InputBegan:Connect(function(io)
					if io.UserInputType == Enum.UserInputType.MouseButton1 then
						slider = adjust
						adjust(io.Position.X)
					end
				end)
				adjust()
			end
			button(26, 425, 242, 56, if mixer.muted() then "음소거 해제" else "음소거", false, function()
				mixer.mute()
				show(kind)
			end)
			button(280, 425, 242, 56, "테스트 소리", true, function()
				mixer.cue("Test")
			end)
			button(535, 425, 242, 56, "기본값", false, function()
				mixer.defaults()
				show(kind)
			end)
		elseif kind == "Result" then
			for j, s in ipairs(o.results) do
				text(
					panel,
					28,
					28 + j * 45,
					749,
					42,
					("%d위     %s      /      %s      /      %s"):format(
						j,
						s.name,
						s.craft,
						if s.finish then clock(s.finish) else "DNF"
					),
					18,
					if s.id == o.id then mint else white
				)
			end
			button(26, 470, 752, 47, "선내 복귀", true, o.leave)
		end
	end
	btn(base, 9, 9, 157, 48, "기체   G", false, function()
		show("Garage")
	end)
	btn(base, 174, 9, 234, 48, "개인 스피드전   P", true, function()
		show("Play")
	end)
	btn(base, 416, 9, 157, 48, "설정   K", false, function()
		show("Settings")
	end)
	uis.InputChanged:Connect(function(io)
		if io.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		if drag and preview then
			orbit -= (io.Position.X - drag.X) * 0.012
			elev = math.clamp(elev + (io.Position.Y - drag.Y) * 0.008, -1.32, 1.32)
			drag = io.Position
			preview()
		elseif slider then
			slider(io.Position.X)
		end
	end)
	uis.InputEnded:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton1 then
			slider = nil
			drag = nil
		end
	end)
	uis.WindowFocusReleased:Connect(function()
		drag = nil
		slider = nil
	end)
	o.toggle = function(kind)
		if o.phase == "Lobby" or (o.phase == "Frame" and kind == "Settings" and not counting) then
			if kind == "Garage" then
				o.choice = o.craft
			end
			show(if page == kind or (kind == "Settings" and (page == "Audio" or page == "Keys")) then nil else kind)
		end
	end
	local function key(code)
		if keyWait then
			if
				code ~= Enum.KeyCode.Unknown
				and code ~= Enum.KeyCode.Escape
				and code ~= Enum.KeyCode.K
				and code ~= Enum.KeyCode.P
				and code ~= Enum.KeyCode.G
			then
				for k, v in pairs(o.bind) do
					if v == code then
						o.bind[k] = o.bind[keyWait]
					end
				end
				o.bind[keyWait] = code
			end
			show("Keys")
			return true
		end
		return false
	end
	local previousList, previousPos

	local function setup(t)
		plot:ClearAllChildren()
		place = map(plot, t, 15, 14, 160, 130, muted)
		previousList, previousPos = nil, nil
		counting = true
		lapTotal.Text = ("<i>/ %d LAP</i>"):format(t.laps)
	end
	local palette = {
		white,
		rgb(246, 131, 167),
		orange,
		rgb(175, 150, 254),
		rgb(155, 253, 158),
		rgb(64, 185, 255),
		gold,
		rgb(255, 110, 92),
	}
	local ordinals = { "st", "nd", "rd" }
	local function position(list, pos)
		if list == previousList and previousPos == pos then
			return
		end
		previousList, previousPos = list, pos
		rank.Text = ("<i>%d</i>"):format(pos)
		suffix.Text = "<i>" .. (ordinals[pos] or "th") .. "</i>"
		total.Text = ("<i>/ %d</i>"):format(#list)
		local rival = 0
		for i, row in ipairs(rows) do
			local q = list[i]
			row.row.Visible = q ~= nil and #list > 1
			if q then
				local mine = q.id == o.id
				local color = if mine then mint else palette[q.id % 8 + 1]
				row.mark.BackgroundColor3 = color
				row.tip.BackgroundColor3 = color
				row.num.TextColor3 = if mine then white else muted
				row.name.Text = q.name or q.craft or ""
				row.name.TextColor3 = if (q.wreck or 0) > 0 then red else white
				row.row.BackgroundColor3 = if mine then rgb(11, 100, 180) else ink
				row.row.BackgroundTransparency = if mine then 0.06 else 0.36
				if not mine and rival < #markers then
					rival += 1
					local dot = markers[rival]
					local x, y = place(q)
					dot.Position = UDim2.fromOffset(x - 4, y - 4)
					dot.BackgroundColor3 = color
				end
			end
		end
		for i, dot in ipairs(markers) do
			dot.Visible = i <= rival
		end
	end
	local launchNames = { Perfect = "PERFECT START", Good = "GOOD START", Weak = "WEAK START", Bad = "BAD START" }
	local function paint(t, s, list, pos, timer)
		counting = timer ~= nil
		position(list, pos)
		local x, y = place(s)
		selfPin.Position = UDim2.fromOffset(x, y)
		selfPin.Rotation = math.deg(s.yaw)
		currentLap.Text = ("<i>%d</i>"):format(math.min(t.laps, 1 + math.floor(s.gate / 24)))
		elapsed.Text = clock(s.finish or s.age)
		bestRow.Visible = s.best ~= nil and s.best > 0
		if bestRow.Visible then
			best.Text = clock(s.best)
		end
		tac.Visible = not counting and not s.finish
		for key, row in pairs(slots) do
			local id = s["load" .. key]
			local item = o.P.items[id]
			local used = s["used" .. key]
			local remaining = if id == 1
				then s.guard
				elseif id == 2 then s.blink
				elseif id == 3 then s.pulse
				elseif id == 4 then s.anchor
				else s.phase
			local tint = if used and remaining <= 0 then muted else types[id]
			row.key.Text = keyName(o.bind["slot" .. key])
			row.key.TextColor3 = tint
			row.name.Text = item.name
			row.name.TextColor3 = tint
			row.value.Text = if remaining > 0 then ("%.1fs"):format(remaining) elseif used then "소진" else "×1"
			row.value.TextColor3 = tint
			row.bar.BackgroundColor3 = tint
			row.bar.Size = UDim2.fromOffset(if used then 192 * remaining / item.time else 192, 3)
		end
		speed.Visible = not counting
		launch.Visible = counting
		local wreck = (s.wreck or 0) > 0
		local readyNow = not counting
			and not s.finish
			and not wreck
			and not s.air
			and s.stall <= 0
			and s.kind ~= "Boost"
			and s.charge >= 0.99999
			and s.vx * math.cos(s.yaw) + s.vz * math.sin(s.yaw) > 18
		ready.Visible = readyNow
		if readyNow then
			readyKey.Text = "<i>" .. keyName(o.bind.boost) .. "</i>"
			glow.Transparency = 0.2 + 0.15 * math.cos(s.age * 9)
		end
		if counting then
			local p = math.clamp(s.power or 0, 0, 120)
			local bad = s.overload or p > 100
			local color = if bad then red elseif p >= 90 then green elseif p >= 65 then mint else white
			charge.Size = UDim2.fromOffset(p * 3.25, 24)
			charge.BackgroundColor3 = if bad then red elseif p >= 90 then green else mint
			needle.Position = UDim2.fromOffset(p * 3.25 - 2, -5)
			target.BackgroundTransparency = if bad then 0.65 else 0
			danger.BackgroundTransparency = if bad then 0.05 else 0.33
			launchRim.Color = color
			countdown.Text = ("<i>%d</i>"):format(math.clamp(math.ceil(timer), 1, 3))
			throttle.Text = ("<i>%d%%</i>"):format(if p > 100 then math.ceil(p) else math.floor(p))
			throttle.TextColor3 = color
			hint.Text = if bad
				then "과부하  /  출발 지연"
				else ("1이 뜨면 %s 가속  ·  90~100%%"):format(keyName(o.bind.gas))
			hint.TextColor3 = color
			cue.Visible = false
			return
		end
		material.Text = if s.bridge then "비행" elseif s.air then "점프" else s.surface
		material.TextColor3 = if s.bridge then gold elseif s.surface == "빙판" then rgb(163, 206, 255) else mint
		number.Text = ("<i>%d</i>"):format(math.floor(s.speed + 0.5))
		local manual = s.kind == "Boost" and s.boost > 0
		local n = math.clamp(if manual then s.boost / 2.5 else s.charge, 0, 1)
		fill.Size = UDim2.fromScale(n, 1)
		local theme = if wreck then red elseif s.boost > 0 then orange elseif s.flash > 0 or readyNow then green else mint
		fill.BackgroundColor3 = if manual then orange elseif readyNow or s.flash > 0 then green else white
		speedRim.Color = theme
		speedMark.BackgroundColor3 = theme
		energy.Text = if manual
			then ("%.1f s"):format(math.ceil(s.boost * 10) / 10)
			elseif readyNow then "BOOST"
			else ("%d%%"):format(if n >= 0.99999 then 100 else math.floor(n * 100))
		energy.TextColor3 = if manual then orange elseif readyNow then green else mint
		local message, hue = "", mint
		local remaining = (t.branch.from - s.d) % t.length
		local warning = false
		for _, m in ipairs(t.movers) do
			local u = (m.d - s.d) % t.length
			if u < math.min(235, math.max(90, s.speed * 1.18)) and u > 5 then
				warning = m
				break
			end
		end
		local approaching = nil
		local ahead = 999
		for _, l in ipairs(t.lanes) do
			local u = (l.from - s.d) % t.length
			if u < (if l.kind == "Hidden" then 125 else 320) and u < ahead then
				approaching = l
				ahead = u
			end
		end
		if s.finish then
			message, hue = "완주     /     다른 선수 대기", gold
		elseif wreck then
			message, hue = ("기체 파괴  ·  %.1f초 후 복귀"):format(math.ceil(s.wreck * 10) / 10), red
		elseif s.shield > 0 then
			message, hue = "복귀     /     보호막 작동", green
		elseif s.age < 1.6 and s.start then
			message = launchNames[s.start] or "GO"
			hue = if s.start == "Bad"
				then red
				elseif s.start == "Perfect" then gold
				elseif s.start == "Weak" then muted
				else mint
		elseif s.notice > 0 then
			message, hue = s.status, if s.blocked > 0 then mint else white
		elseif s.rail > 0 then
			local lane = t.lanes[s.rail]
			message, hue =
				if s.fastLane then lane.name .. "  ·  가속" else "진입 시 Shift 필요",
				if s.fastLane then green else orange
		elseif s.bridge then
			message, hue =
				if math.abs(s.side) > 7 then "중앙으로 복귀" else "SKY LINK",
				if math.abs(s.side) > 7 then red else gold
		elseif s.air then
			message, hue = if s.shortcut then "SHORTCUT" else "AIRBORNE", orange
		elseif s.displayCut > 0 then
			message, hue = "숏컷 성공   +22%", green
		elseif remaining < 405 then
			local lane = if t.branch.side > 0 then "오른쪽" else "왼쪽"
			if manual and s.speed >= 204 then
				message, hue = lane .. "  /  도약 준비", gold
			elseif readyNow or manual then
				message, hue = lane .. "  /  " .. keyName(o.bind.boost) .. " 가속", orange
			else
				message, hue = "출력 부족  /  중앙 본선", orange
			end
		elseif warning and (not approaching or (warning.d - s.d) % t.length < ahead) then
			message, hue =
				warning.name .. (if warning.sign > 0 then "   /   왼쪽 회피" else "   /   오른쪽 회피"), orange
		elseif approaching then
			local dir = if approaching.sign < 0 then "좌측" else "우측"
			if approaching.kind == "Gate" then
				local open, left = t.shutter(s.age)
				local arrive = t.shutter(s.age + ahead / math.max(1, s.speed))
				message = ("%s  %s  %.1f초"):format(
					dir,
					if open and not arrive then "닫힘 임박" elseif open then "개방" else "닫힘",
					left
				)
				hue = if open and arrive then green else red
			elseif approaching.kind == "Drift" then
				message, hue = dir .. "  /  " .. keyName(o.bind.drift) .. " 드리프트", mint
			else
				message, hue = dir .. "  /  비밀 통로", gold
			end
		elseif s.skid > 0.15 then
			message, hue = if s.earned > 0 then "DRIFT  +" else "DRIFT", green
		elseif s.flash > 0 then
			message, hue = "에너지 충전", green
		elseif s.kind == "Pad" then
			message, hue = "SPEED PAD", orange
		elseif s.kind == "Boost" then
			message, hue = "OVERDRIVE", mint
		elseif s.draft > 0.2 then
			message = "SLIPSTREAM"
		end
		cue.Visible = message ~= ""
		if cue.Visible then
			banner.Text = message
			banner.TextColor3 = hue
			accent.BackgroundColor3 = hue
		end
	end

	show(nil)
	return {
		show = show,
		refreshStock = function()
			if page == "Gear" or page == "Play" then
				show(page)
			end
		end,
		active = function()
			return page ~= nil
		end,
		setup = setup,
		paint = paint,
		key = key,
		status = function(a, b)
			msg.Text = a
			detail.Text = b
		end,
	}
end
return Deck
