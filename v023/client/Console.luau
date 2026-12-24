local Deck = {}
local V = Vector3.new
local rgb = Color3.fromRGB
local ink, slate, white, mint, orange, muted =
	rgb(17, 16, 21), rgb(59, 54, 58), rgb(255, 248, 230), rgb(81, 236, 255), rgb(255, 169, 51), rgb(210, 201, 191)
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
	return tint(p, rgb(47, 40, 39), rgb(12, 13, 20), 35)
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
			local scale = math.min(screen.AbsoluteSize.X / 1280, screen.AbsoluteSize.Y / 680)
			u.Scale = math.max(0.25, scale)
		end
		fit()
		screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		return p
	end
	local stage = canvas()
	local pane = rect(stage, 0, 0, 1280, 680)
	pane.BackgroundTransparency = 1
	local function btn(root, x, y, w, h, label, hot, fn)
		local p = rect(root, x, y, w, h, ink, "TextButton")
		p.TextColor3 = white
		p.TextSize = 18
		p.Font = Enum.Font.GothamBold
		p.Text = label
		p.AutoButtonColor = false
		p.BackgroundTransparency = 1
		local function shape(margin, a, b)
			local f = rect(p, margin, margin, w - 2 * margin, h - 2 * margin, white)
			local g = Instance.new("UIGradient")
			g.Color = ColorSequence.new(a, b)
			g.Rotation = 24
			round(f, 4)
			g.Parent = f
			return f
		end
		local rim =
			shape(0, if hot then rgb(255, 241, 179) else rgb(133, 119, 103), if hot then orange else rgb(82, 81, 85))
		local core = shape(
			if hot then 2 else 1,
			if hot then rgb(169, 69, 8) else rgb(42, 40, 43),
			if hot then rgb(247, 146, 28) else rgb(22, 21, 28)
		)
		p.TextTransparency = 1
		local labelNode = text(p, 0, 0, w, h, label, 18, white)
		labelNode.Font = Enum.Font.GothamBold
		labelNode.TextStrokeTransparency = 0.62
		labelNode.TextStrokeColor3 = ink
		p:GetPropertyChangedSignal("TextSize"):Connect(function()
			labelNode.TextSize = p.TextSize
		end)
		p.MouseEnter:Connect(function()
			core.BackgroundTransparency = 0.25
			rim.BackgroundColor3 = orange
		end)
		p.MouseLeave:Connect(function()
			core.BackgroundTransparency = 0
			rim.BackgroundColor3 = white
		end)
		p.Activated:Connect(function()
			mixer.cue("UI")
			fn()
		end)
		return p
	end
	local status = round(rect(stage, 329, 542, 622, 62))
	local msg = text(status, 10, 4, 601, 24, "", 16, orange)
	local detail = text(status, 10, 30, 602, 25, "", 14, muted)
	local cancel = btn(stage, 536, 611, 208, 43, "참가 취소", false, o.leave)
	-- Keep panel chrome outside the subtree reset when changing pages.
	local backing = round(rect(stage, 238, 65, 804, 540, rgb(48, 46, 53)), 10)
	backing.Name = "DialogBackdrop"
	tint(backing, rgb(240, 213, 200), rgb(65, 68, 94), 35)
	backing.BackgroundTransparency = 0.035
	border(backing, orange, 0.42)
	rect(backing, 26, 64, 752, 1, rgb(111, 91, 73))
	rect(backing, 26, 63, 84, 3, orange)
	local panel = rect(backing, 0, 0, 804, 540)
	panel.BackgroundTransparency = 1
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
		scales.Engine.Scale = corner
		scales.Cue.Scale = corner
		scales.Equipment.Scale = corner
		scales.Radar.Scale = if compact then corner * 0.85 else corner
		scales.StartGauge.Scale = corner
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
	local tac = dock("Equipment", 202, 92, 0.022, 0.964, 0, 1)
	local slots = {}
	for i, key in ipairs({ "Q", "E" }) do
		local row = shell(tac, (i - 1) * 104, 0, 94, 91)
		local cap = glyph(row, 3, 1, 36, 29, key, 16, mint)
		cap.TextTruncate = Enum.TextTruncate.AtEnd
		local name = text(row, 0, 31, 94, 26, "", 16, white)
		local value = text(row, 0, 57, 94, 25, "", 15, mint)
		local bar = rect(row, 5, 84, 84, 3, mint)
		slots[key] = { key = cap, name = name, bar = bar, value = value }
	end
	local ranks = dock("Order", 182, 80, 0.023, 0.034, 0, 0)
	local rankBg = shell(ranks, 0, 0, 173, 74)
	slash(rankBg, 160, 4, 5, 66, mint, 17)
	local rank = glyph(rankBg, 7, 0, 83, 70, "", 55, white)
	local total = glyph(rankBg, 85, 8, 65, 59, "", 31, white, left)
	local clockbox = dock("RaceClock", 284, 79, 0.5, 0.034, 0.5, 0)
	local clockBg = shell(clockbox, 0, 0, 284, 76)
	for _, j in ipairs({ 0, 1 }) do
		slash(clockBg, 11 + j * 258, 5, 4, 66, if j == 1 then mint else orange, if j == 1 then -16 else 16)
	end
	local currentLap = glyph(clockBg, 14, 0, 256, 38, "", 24, white)
	rect(clockBg, 38, 38, 208, 1, slate)
	local elapsed = glyph(clockBg, 15, 39, 254, 35, "", 23, white)
	local radar = dock("Radar", 190, 158, 0.977, 0.034, 1, 0)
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
	local speed = dock("Engine", 306, 108, 0.977, 0.966, 1, 1)
	local speedBox = shell(speed, 60, 0, 246, 66)
	local speedRim = border(speedBox, mint, 0.26)
	local number = glyph(speedBox, 7, 0, 150, 64, "", 52, white, right)
	glyph(speedBox, 168, 20, 75, 37, "<i>km/h</i>", 18, white, left)
	local gauge = shell(speed, 0, 69, 306, 39)
	local bar = rect(gauge, 86, 10, 208, 20, slate)
	local fill = rect(bar, 0, 0, 0, 20, mint)
	for j = 1, 9 do
		slash(bar, j * 20.8 - 1, 0, 3, 20, ink, 18)
	end
	local energy = glyph(gauge, 2, 2, 82, 35, "", 15, mint)
	local ready = dock("BoostReady", 96, 34, 0.976, 0.799, 1, 1)
	local readyKey = glyph(ready, 0, 0, 96, 34, "", 17, mint)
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
	local cue = dock("Cue", 252, 46, 0.5, 0.178, 0.5, 0)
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
	local orbit, elev, zoom = -0.81, 0.33, 1
	local tab, section, offset = 1, 1, 1
	local focus = nil
	local elapsedMenu, previewAt = 0, -1
	local M = o.Market
	local function price(n)
		local num = tostring(n)
		return (if #num > 3 then num:sub(1, -4) .. "," .. num:sub(-3) else num) .. " CR"
	end
	local function model(root, id, x, y, w, h, main, skin, rear)
		local function image(key, px, py, pw, ph)
			local content = o.Film.get(key)
			if not content then
				return nil
			end
			local label = rect(root, px, py, pw, ph, nil, "ImageLabel")
			label.BackgroundTransparency = 1
			label.ImageContent = content
			return label
		end
		if main then
			image("Shadow", x + 0.014 * w, y + 0.62 * h, 0.955 * w, h * 0.47)
		end
		-- Factory lighting is baked from the same vertices as the live view.
		local poster
		if (not skin or skin == "Factory") and not rear then
			poster = image(id, x, y, w, h)
			if poster then
				poster.ScaleType = Enum.ScaleType.Fit
				poster.Name = "Portrait" .. id
				if not main or page ~= "Garage" then
					return poster
				end
			end
		end
		local view = rect(root, x, y, w, h, nil, "ViewportFrame")
		view.BackgroundTransparency = 1
		view.Active = main or false
		view.Ambient = rgb(112, 111, 130)
		view.LightColor = rgb(242, 184, 139)
		view.LightDirection = V(-0.5, -0.82, 0.41)
		local cam = Instance.new("Camera")
		cam.FieldOfView = 32
		cam.Parent = view
		view.CurrentCamera = cam
		local m = o.templates[id]:Clone()
		o.finish(m, skin)
		m:PivotTo(CFrame.new())
		m.Parent = view
		local points = o.geometry[id].v
		local function adjust(yaw, pitch, k)
			local a, b, c, d, e, f = Deck.fit(points, yaw, pitch, w / h)
			cam.CFrame = CFrame.lookAt(V(d + (a - d) / k, e + (b - e) / k, f + (c - f) / k), V(d, e, f))
		end
		if main then
			adjust(orbit, elev, zoom)
			view.Visible = not poster
			preview = function()
				if poster then
					poster.Visible = false
					view.Visible = true
				end
				adjust(orbit, elev, zoom)
			end
			if page == "Garage" then
				local function begin(io)
					if io.UserInputType == Enum.UserInputType.MouseButton1 then
						drag = io.Position
					end
				end
				view.InputBegan:Connect(begin)
				if poster then
					poster.Active = true
					poster.InputBegan:Connect(begin)
				end
			end
		else
			adjust(if rear then 0.98 else -0.79, 0.35, 1.03)
		end
		return view
	end
	local function word(root, x, y, w, h, s, size, col, alignment)
		local p = glyph(root, x, y, w, h, "<i>" .. s .. "</i>", size, col, alignment or left)
		p.TextStrokeTransparency = 0.85
		return p
	end
	local function brand(root, x, y, k)
		local logo = rect(root, x, y, 486 * k, 170 * k)
		logo.BackgroundTransparency = 1
		local f = rect(logo, 0, 0, 486, 170)
		f.BackgroundTransparency = 1
		local scale = Instance.new("UIScale")
		scale.Scale = k
		scale.Parent = f
		local a = word(f, 0, 0, 482, 84, "GALACTIC", 80, white)
		local b = word(f, 56, 68, 404, 82, "RACING", 81, white)
		tint(a, rgb(255, 251, 235), rgb(226, 208, 183), 90)
		tint(b, rgb(255, 206, 83), rgb(245, 105, 5), 90)
		for j = 0, 19 do
			local px = j * 7
			local part = rect(f, 235 + px, 3 - 0.09 * px + 0.0019 * (px - 48) ^ 2, 8, 1 + j * 0.075, orange)
			part.Rotation = math.deg(math.atan(-0.09 + 0.0038 * (px - 48)))
		end
		slash(f, 354, -20, 4, 37, orange, 35)
		slash(f, 340, -4, 33, 3, orange, -4)
		for j = 1, 3 do
			slash(f, 8 + 11 * j, 91, 6, 40, orange, 20)
		end
	end
	local function button(x, y, w, h, label, hot, fn)
		return btn(panel, x, y, w, h, label, hot, fn)
	end
	local titles = {
		Play = "경기 시작",
		Settings = "설정",
		Keys = "키 조작",
		Audio = "음향",
		Gear = "전술 장비",
		Result = "경기 결과",
		Garage = "차고",
		Shop = "상점",
	}
	local function card(root, x, y, w, h, hot)
		local n = shell(root, x, y, w, h)
		border(n, if hot then orange else muted, if hot then 0.04 else 0.66)
		if hot then
			rect(n, 10, h - 3, w - 20, 3, orange)
		end
		return n
	end
	local function shade(root, x, y, w, h)
		local p = rect(root, x, y, w, h, ink)
		p.BackgroundTransparency = 0.35
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = p
	end
	local notice = text(stage, 250, 662, 780, 38, "", 19, white)
	notice.ZIndex = 12
	notice.BackgroundColor3 = ink
	notice.BackgroundTransparency = 0.06
	round(notice, 8)
	notice.Visible = false
	local ttl = 0
	local function toast(s)
		if s and s ~= "" then
			ttl = 3
			notice.Text = s
			notice.Visible = true
		end
	end
	local function show(kind)
		drag, slider, keyWait, preview = nil, nil, nil, nil
		page = kind
		pane:ClearAllChildren()
		panel:ClearAllChildren()
		notice.Visible = false
		local home = o.phase == "Lobby" and not kind
		local big = home or kind == "Garage" or kind == "Shop"
		pane.Visible = big
		panel.Visible = kind ~= nil and not big
		backing.Visible = panel.Visible
		status.Visible = (o.phase == "Load" or o.phase == "Queue") and not kind
		cancel.Visible = status.Visible
		hud.Visible = o.phase == "Frame" and not kind
		playerList(true)
		if o.phase == "Lobby" then
			o.backdrop.show(true, kind == "Garage")
		end
		local p = o.profile
		if home then
			orbit, elev, zoom = -0.80, 0.315, 1
			shade(pane, -160, -100, 720, 900)
			brand(pane, 52, 71, 1)
			model(pane, o.craft, 407, 217, 742, 342, true, p.skin)
			for i, entry in ipairs({
				{ "경기 시작", "Play" },
				{ "차고", "Garage" },
				{ "상점", "Shop" },
				{ "설정", "Settings" },
			}) do
				local b = btn(
					pane,
					50,
					299 + 73 * (i - 1),
					if i == 1 then 326 else 282,
					56,
					entry[1],
					i == 1,
					function()
						if not o.loaded and i ~= 4 then
							toast("파일럿 정보 확인 중")
							return
						end
						if i == 2 then
							o.choice = o.craft
							tab = 1
							zoom = 1
						end
						if i == 3 then
							section, offset, focus = 1, 1, nil
						end
						show(entry[2])
					end
				)
				b.TextSize = 26
			end
			text(
				pane,
				55,
				617,
				520,
				30,
				if not o.loaded
					then "프로필 확인 중"
					elseif o.localOnly then "v0.23     ·     이번 접속 동안만 저장"
					else "v0.23",
				15,
				muted,
				left
			)
			return
		end
		if not kind then
			return
		end
		if big then
			local top = rect(pane, 0, 0, 1280, 68, ink)
			top.BackgroundTransparency = 0.12
			rect(top, 0, 66, 1280, 2, orange)
			btn(top, 18, 10, 77, 46, "뒤로", false, function()
				show(nil)
			end)
			text(top, 122, 9, 250, 48, titles[kind], 30, white, left)
			word(top, 911, 9, 340, 48, price(p.cr), 25, white, right)
			slash(top, 1044, 21, 10, 25, orange, 24)
			slash(top, 1057, 21, 6, 25, orange, 24)
		else
			text(panel, 26, 10, 448, 54, titles[kind], 25, white, left)
			if kind ~= "Result" then
				button(675, 15, 104, 40, "뒤로", false, function()
					if kind == "Gear" then
						show("Play")
					elseif kind == "Audio" or kind == "Keys" then
						show("Settings")
					else
						show(nil)
					end
				end)
			end
		end
		if kind == "Garage" then
			local id = o.choice
			local level = p.levels[id] or 0
			local own = p.owned[id]
			local graph = card(pane, 877, 86, 388, 568, false)
			graph.BackgroundTransparency = 0.05
			model(pane, id, 28, 103, 814, 379, true, p.skin)
			text(pane, 170, 485, 544, 33, "마우스 드래그로 회전    /    휠로 확대·축소", 16, white)
			word(graph, 24, 14, 343, 68, string.upper(id), 49, white)
			text(
				graph,
				26,
				78,
				318,
				29,
				M.names[id] .. "    /    " .. (if own then "보유" else "미보유"),
				18,
				orange,
				left
			)
			for i, titleText in ipairs({ "성능", "업그레이드" }) do
				btn(graph, 21 + (i - 1) * 177, 127, 169, 45, titleText, i == tab, function()
					tab = i
					show(kind)
				end)
			end
			if tab == 1 then
				for i, record in ipairs({
					{ "최고 속도", 160, 182 },
					{ "가속력", 74, 100 },
					{ "조향", 1.6, 2.05 },
					{ "접지력", 8, 10.5 },
				}) do
					local y = 200 + (i - 1) * 55
					local val = o.P.stats[id][i]
					text(graph, 23, y, 114, 33, record[1], 18, white, left)
					local bg = round(rect(graph, 129, y + 10, 180, 13, slate), 4)
					local w = 180 * (0.28 + 0.72 * (val - record[2]) / (record[3] - record[2]))
					local bar = round(rect(bg, 0, 0, w, 13, white), 4)
					bar.Name = "Stat" .. i
					tint(bar, rgb(228, 99, 17), rgb(255, 188, 62), 0)
					text(
						graph,
						312,
						y,
						54,
						33,
						tostring(if i == 1 then math.floor(val * 1.008 + 0.5) else val),
						16,
						white,
						right
					)
				end
				text(
					graph,
					24,
					423,
					340,
					32,
					"부스터   " .. string.format("%.1f", o.P.stats[id][1] * 1.6 * 1.008) .. " km/h    ·    2.5초",
					16,
					muted,
					left
				)
			else
				text(graph, 26, 210, 340, 36, "드리프트 회수율", 22, white, left)
				for j = 1, 3 do
					rect(graph, 27 + (j - 1) * 114, 276, 104, 13, if j <= level then orange else slate)
				end
				text(graph, 26, 304, 338, 42, "추가 충전량   +" .. (level * 10) .. "%", 23, orange, left)
				text(graph, 26, 361, 350, 34, "드리프트 중 얻는 에너지가 증가합니다.", 16, white, left)
				if own and level < 3 then
					text(graph, 26, 411, 338, 30, "다음 단계   +" .. ((level + 1) * 10) .. "%", 16, muted, left)
				end
			end
			local active = p.craft == id
			local action = if not own
				then "상점에서 보기"
				elseif tab == 2 then (if level == 3
					then "강화 완료"
					else "강화    " .. price(M.cost[level + 1]))
				elseif active then "장착 중"
				else "장착하기"
			btn(
				graph,
				24,
				474,
				340,
				68,
				action,
				not own or (tab == 2 and level < 3) or (tab == 1 and not active),
				function()
					if not own then
						section = 1
						for i, r in ipairs(M.books[1]) do
							if r[1] == id then
								offset = if i > 3 then 4 else 1
							end
						end
						focus = id
						show("Shop")
					elseif tab == 2 then
						if level < 3 then
							o.trade("Upgrade", id, level)
						end
					elseif not active then
						o.trade("Equip", id)
					end
				end
			).TextSize =
				23
			for i, name in ipairs(o.S.ids) do
				local box = card(pane, 14 + (i - 1) * 143, 539, 133, 114, id == name)
				model(box, name, 1, 1, 131, 77, false, p.skin)
				word(
					box,
					0,
					77,
					133,
					28,
					string.upper(name),
					17,
					if id == name then orange else white,
					Enum.TextXAlignment.Center
				)
				if not p.owned[name] then
					text(box, 4, 0, 125, 22, "미보유", 12, muted, right)
				end
				local b = rect(box, 0, 0, 133, 114, ink, "TextButton")
				b.Text = ""
				b.Name = "Select" .. name
				b.BackgroundTransparency = 1
				b.Activated:Connect(function()
					o.choice = name
					zoom = 1
					show("Garage")
				end)
			end
		elseif kind == "Shop" then
			brand(pane, 562, 10, 0.32)
			for i, k in ipairs(M.tabs) do
				btn(pane, 307 + (i - 1) * 226, 90, 218, 48, k, i == section, function()
					section = i
					offset = 1
					focus = nil
					show(kind)
				end).TextSize =
					21
			end
			local book = M.books[section]
			local first = offset
			local count = math.min(3, #book - first + 1)
			for j = 0, count - 1 do
				local r = book[first + j]
				local id = r[1]
				local have = p.owned[id]
				local active = p[M.keys[section]] == id
				local box = card(pane, 32 + 413 * (j + (3 - count) / 2), 160, 389, 431, focus == id)
				box.BackgroundTransparency = 0.1
				local ship = if section == 1 then id else o.craft
				local skin = if section == 2 then id else p.skin
				if section == 3 then
					local color = if r[4] then rgb(table.unpack(r[4])) else mint
					for i = 0, 1 do
						local ray = slash(box, 82 + i * 44, 137 + i * 19, 250, 8, color, 13)
						ray.BackgroundTransparency = 0.27
					end
				end
				model(box, ship, 2, 6, 382, 202, false, skin, section == 3)
				rect(box, 15, 206, 359, 1, slate)
				word(box, 23, 213, 340, 45, string.upper(id), 33, white)
				text(box, 24, 258, 342, 29, r[3], 18, muted, left)
				text(box, 22, 299, 344, 40, if have then "보유" else price(r[2]), 22, orange)
				local label = if not have then "구매" elseif active then "장착 중" else "장착하기"
				local buy = btn(box, 18, 352, 353, 61, label, not active, function()
					if not active then
						focus = id
						o.trade(if have then "Equip" else "Buy", id)
					end
				end)
				buy.Name = "Trade" .. id
				buy.TextSize = 23
			end
			btn(pane, 426, 604, 129, 42, "이전", false, function()
				offset = if offset == 1 then 4 else 1
				focus = nil
				show(kind)
			end)
			text(pane, 563, 604, 152, 42, if offset == 1 then "1  /  2" else "2  /  2", 18, white)
			btn(pane, 725, 604, 129, 42, "다음", false, function()
				offset = if offset == 1 then 4 else 1
				focus = nil
				show(kind)
			end)
		elseif kind == "Play" then
			local t = o.C.get(4)
			local chart = card(panel, 25, 82, 345, 294, false)
			map(chart, t, 26, 21, 293, 246, white)
			word(panel, 395, 82, 381, 56, "REDWASH", 37, orange)
			text(panel, 395, 135, 381, 46, "적풍 협곡", 31, white, left)
			text(panel, 395, 188, 380, 30, "3랩    /    랩당 8,400 stud    /    숏컷 3곳", 17, white, left)
			text(
				panel,
				395,
				228,
				385,
				30,
				if p.best > 0
					then "최고 기록   " .. clock(p.best)
					else "여울  ·  송곳바위  ·  폐광  ·  낙조 절벽",
				17,
				muted,
				left
			)
			text(panel, 395, 270, 385, 30, "1이 뜨면 가속해 출발 시 90~100%를 노리세요.", 15, white, left)
			text(
				panel,
				395,
				304,
				390,
				32,
				keyName(o.bind.drift) .. " 드리프트    /    " .. keyName(o.bind.boost) .. " 부스터",
				16,
				mint,
				left
			)
			text(panel, 395, 343, 385, 32, "장착 기체    " .. o.craft, 18, white, left)
			button(25, 397, 371, 48, "혼자 달리기", o.solo, function()
				o.solo = true
				show(kind)
			end)
			button(407, 397, 371, 48, "멀티플레이    2~8인", not o.solo, function()
				o.solo = false
				show(kind)
			end)
			local first, second = o.kit[1], o.kit[2]
			local label = keyName(o.bind.slotQ)
				.. " "
				.. o.P.items[first].name
				.. "    "
				.. keyName(o.bind.slotE)
				.. " "
				.. o.P.items[second].name
			button(25, 463, 371, 56, "장비   /   " .. label, false, function()
				show("Gear")
			end)
			button(
				407,
				463,
				371,
				56,
				if o.stock[first] == 0 or o.stock[second] == 0
					then "장비 보급 필요"
					elseif o.solo then "출격"
					else "매칭 시작",
				true,
				o.join
			).TextSize =
				21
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
			button(25, 468, 300, 50, "무료 보급   /   각 3개", false, o.supply)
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
			button(
				25,
				324,
				754,
				56,
				"시각 효과    /    " .. ({ "자동", "절약", "고품질" })[o.quality],
				false,
				function()
					o.quality = o.quality % 3 + 1
					show(kind)
				end
			)
			if o.phase == "Frame" then
				button(25, 394, 754, 48, "경기 포기 · 메인으로", false, o.leave)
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
			text(
				panel,
				26,
				426,
				750,
				31,
				(if o.record then "개인 최고 기록     " else "") .. "+ " .. price(o.reward),
				22,
				orange
			)
			button(26, 470, 369, 48, "메인으로", false, o.leave)
			button(409, 470, 369, 48, "다시 경기", true, function()
				o.retry = true
				o.leave()
			end)
		end
	end

	uis.InputChanged:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseWheel and page == "Garage" and preview then
			zoom = math.clamp(zoom + io.Position.Z * 0.07, 0.72, 1.35)
			preview()
		end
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
		if (o.phase == "Lobby" and o.loaded) or (o.phase == "Frame" and kind == "Settings" and not counting) then
			if kind == "Garage" then
				o.choice = o.craft
				tab = 1
				zoom = 1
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
	local function position(list, pos)
		if previousList == list and previousPos == pos then
			return
		end
		previousList, previousPos = list, pos
		rank.Text = ("<i>%d</i>"):format(pos)
		total.Text = ("<i>/ %d</i>"):format(#list)
		local rival = 0
		for _, q in ipairs(list) do
			if q.id ~= o.id and rival < #markers then
				rival += 1
				local dot = markers[rival]
				local x, y = place(q)
				dot.Position = UDim2.fromOffset(x - 4, y - 4)
				dot.BackgroundColor3 = palette[q.id % 8 + 1]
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
		currentLap.Text = ("<i>LAP  %d / %d</i>"):format(math.min(t.laps, 1 + math.floor(s.gate / 24)), t.laps)
		elapsed.Text = "<i>" .. clock(s.finish or s.age) .. "</i>"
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
			row.bar.Size = UDim2.fromOffset(if used then 84 * remaining / item.time else 84, 3)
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
			readyKey.TextTransparency = 0.08 + 0.07 * math.sin(s.age * 10)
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
		number.Text = ("<i>%d</i>"):format(math.floor(s.speed * 1.008 + 0.5))
		local manual = s.kind == "Boost" and s.boost > 0
		local n = math.clamp(if manual then s.boost / 2.5 else s.charge, 0, 1)
		fill.Size = UDim2.fromScale(n, 1)
		local theme = if wreck then red elseif s.boost > 0 then orange elseif s.flash > 0 or readyNow then green else mint
		fill.BackgroundColor3 = if manual then orange elseif readyNow or s.flash > 0 then green else mint
		speedRim.Color = theme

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
		sync = function(message)
			show(page)
			toast(message)
		end,
		animate = function(dt)
			if ttl > 0 then
				ttl -= dt
				if ttl <= 0 then
					notice.Visible = false
				end
			end
			if not page and preview then
				elapsedMenu += dt
				if elapsedMenu < previewAt then
					return
				end
				previewAt = elapsedMenu + 1 / 30
				orbit = -0.8 + math.sin(elapsedMenu * 0.39) * 0.15
				elev = 0.315 + math.sin(elapsedMenu * 0.67) * 0.014
				preview()
			end
		end,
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
