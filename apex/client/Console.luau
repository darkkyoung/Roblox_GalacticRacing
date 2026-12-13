local Deck = {}
local V = Vector3.new
local rgb = Color3.fromRGB
local ink, slate, white, mint, orange, muted =
	rgb(10, 19, 33), rgb(33, 52, 73), rgb(241, 247, 250), rgb(92, 239, 215), rgb(255, 174, 88), rgb(158, 184, 202)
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
	ui.CornerRadius = UDim.new(0, r or 8)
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
local function clock(n)
	n = math.floor(n * 100) / 100
	return ("%02d:%05.2f"):format(math.floor(n / 60), n % 60)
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
	local a, b = xy(points[1])
	round(rect(root, a - 4, b - 4, 8, 8, white), 5)
	return xy
end
function Deck.new(o)
	local screen, uis, mixer = o.screen, o.input, o.audio
	local scale = 1
	local function canvas()
		local p = rect(screen, 0, 0, 1280, 680)
		p.BackgroundTransparency = 1
		pin(p, 0.5, 0.5, 0, 0)
		local u = Instance.new("UIScale")
		u.Parent = p
		local function fit()
			scale = math.min(screen.AbsoluteSize.X / 1280, screen.AbsoluteSize.Y / 680)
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
	local title = round(rect(stage, 26, 22, 296, 62))
	text(title, 17, 4, 253, 30, "APEX    /    GALACTIC RACING", 17, mint, Enum.TextXAlignment.Left)
	local identity = text(title, 17, 32, 255, 22, "", 14, muted, Enum.TextXAlignment.Left)
	local status = round(rect(stage, 329, 542, 622, 62))
	local msg = text(status, 10, 4, 601, 24, "", 16, orange)
	local detail = text(status, 10, 30, 602, 25, "", 14, muted)
	local cancel = btn(stage, 536, 611, 208, 43, "참가 취소", false, o.leave)
	local panel = round(rect(stage, 238, 65, 804, 540))
	local hud = rect(stage, 0, 0, 1280, 680)
	hud.BackgroundTransparency = 1
	hud.Visible = false
	local top = round(rect(hud, 429, 14, 422, 52))
	local race = text(top, 0, 0, 422, 52, "", 20)
	local speed = round(rect(hud, 29, 495, 290, 153))
	local number = text(speed, 16, 7, 152, 65, "", 49, white, Enum.TextXAlignment.Left)
	text(speed, 150, 33, 105, 24, "stud/s", 16, muted)
	local guide = text(hud, 320, 610, 755, 35, "", 16, white)
	local info = text(speed, 16, 82, 262, 24, "", 16, mint, Enum.TextXAlignment.Left)
	local bar = round(rect(speed, 16, 117, 256, 12, slate), 5)
	local fill = round(rect(bar, 0, 0, 1, 12, mint), 5)
	local count = text(hud, 280, 144, 720, 125, "", 55, orange)
	local board = round(rect(hud, 24, 25, 217, 61))
	local rank = text(board, 8, 0, 200, 61, "", 20, mint)
	local radar = round(rect(hud, 1040, 59, 209, 173))
	local advice = text(hud, 414, 78, 452, 40, "", 20, white)
	btn(hud, 1142, 594, 105, 44, "설정   K", false, function()
		o.toggle("Settings")
	end)
	local page, drag, keyWait, slider, preview, place = nil, nil, nil, nil, nil, nil
	local orbit, elev = -0.62, 0.38
	local pins = {}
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
		identity.Text = "선내 라운지     /     " .. o.craft
		if not kind then
			return
		end
		local titles = {
			Garage = "기체 선택",
			Play = "개인 스피드전",
			Settings = "설정",
			Audio = "음향",
			Keys = "키 조작",
			Result = "경기 결과",
		}
		text(panel, 26, 10, 463, 54, titles[kind], 24, white, Enum.TextXAlignment.Left)
		if kind ~= "Result" then
			button(675, 15, 104, 40, if kind == "Audio" or kind == "Keys" then "뒤로" else "닫기", false, function()
				if kind == "Audio" or kind == "Keys" then
					show("Settings")
				else
					show(nil)
				end
			end)
		end
		if kind == "Garage" then
			local view = round(rect(panel, 24, 70, 756, 286, rgb(26, 44, 65), "ViewportFrame"))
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
				local x, y, z, u, v, w = Deck.fit(points, orbit, elev, 756 / 286)
				cam.CFrame = CFrame.lookAt(V(x, y, z), V(u, v, w))
			end
			preview()
			view.InputBegan:Connect(function(io)
				if io.UserInputType == Enum.UserInputType.MouseButton1 then
					drag = io.Position
				end
			end)
			text(panel, 41, 80, 205, 36, id, 23, mint, Enum.TextXAlignment.Left)
			text(panel, 520, 313, 245, 34, "드래그해서 회전", 14, muted, Enum.TextXAlignment.Right)
			for i, name in ipairs(o.S.ids) do
				button(24 + (i - 1) * 127, 367, 120, 42, name, id == name, function()
					o.choice = name
					show("Garage")
				end)
			end
			local v = o.P.stats[id]
			text(
				panel,
				26,
				425,
				750,
				35,
				("최고 속도  %d       가속  %d       조향  %.2f       접지  %.1f"):format(
					v[1],
					v[2],
					v[3],
					v[4]
				),
				17
			)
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
					then "Studio 단독 시승    /    3랩"
					else "2–8인    /    3랩    /    같은 코스를 선택한 플레이어끼리 출발",
				16,
				muted,
				Enum.TextXAlignment.Left
			)
			for i, v in ipairs(o.C.routes) do
				local t = o.C.get(i)
				local x = (i - 1) * 255 + 23
				local card = round(rect(panel, x, 109, 246, 295, slate))
				local hue = ({ mint, orange, rgb(179, 188, 255) })[i]
				text(card, 0, 10, 246, 30, "0" .. i .. "    /    " .. v.level, 16, hue)
				map(card, t, 29, 52, 188, 122, hue)
				text(card, 0, 188, 246, 37, v.name, 20)
				text(card, 0, 226, 246, 27, ("%s stud    ·    1랩"):format(math.floor(t.length + 0.5)), 15, muted)
				btn(card, 8, 255, 230, 33, if o.route == i then "선택됨" else "선택", o.route == i, function()
					o.route = i
					show("Play")
				end)
			end
			text(panel, 25, 416, 754, 40, o.C.routes[o.route].note, 16, muted)
			button(
				25,
				468,
				754,
				50,
				o.craft .. "     /     " .. o.C.routes[o.route].name .. "     ·     참가",
				true,
				o.join
			)
		elseif kind == "Settings" then
			button(25, 89, 369, 65, "음향", false, function()
				show("Audio")
			end)
			button(409, 89, 369, 65, "키 조작", false, function()
				show("Keys")
			end)
			for j, item in ipairs({ { "blur", "화면 흐림" }, { "lines", "속도선" } }) do
				button(
					25 + (j - 1) * 384,
					171,
					369,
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
					80 + math.floor((i - 1) / 2) * 83,
					373,
					70,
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
		if o.phase == "Lobby" or (o.phase == "Frame" and kind == "Settings") then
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
	local function setup(t)
		radar:ClearAllChildren()
		table.clear(pins)
		place = map(radar, t, 20, 18, 169, 137, muted)
	end
	local function paint(t, s, list, pos, timer)
		guide.Text = if s.age < 8
			then ("가속  %s     ·     드리프트  %s     ·     부스터  %s     ·     복귀  %s"):format(
				o.bind.gas.Name,
				o.bind.drift.Name,
				o.bind.boost.Name,
				o.bind.reset.Name
			)
			else ""
		number.Text = tostring(math.floor(s.speed + 0.5))
		info.Text = if s.boost > 0
			then "BOOST"
			elseif s.charge >= 0.99999 then "준비 완료     /     " .. o.bind.boost.Name
			elseif s.bonus then "드리프트   +12% / s"
			else ("부스터    %d%%"):format(math.floor(s.charge * 100))
		fill.Size = UDim2.fromScale(if s.boost > 0 then s.boost / 1.85 else s.charge, 1)
		fill.BackgroundColor3 = if s.bonus or s.boost > 0 then orange else mint
		race.Text = ("LAP  %d / 3      ·      %s"):format(
			math.min(3, 1 + math.floor(s.gate / 24)),
			clock(s.finish or s.age)
		)
		rank.Text = ("%d위   /   %d대"):format(pos, #list)
		count.Text = if timer
			then tostring(math.max(1, math.ceil(timer)))
			elseif s.finish then "FINISH"
			elseif s.age < 0.65 then "GO"
			else ""
		local k = t.sample(s.d + math.max(55, s.speed * 0.85)).curve
		advice.Text = if s.finish
			then "다른 선수 완주 대기"
			elseif math.abs(k) > 0.004 then (if k < 0 then "◀  왼쪽 코너" else "오른쪽 코너  ▶")
			else ""
		for _, pin0 in pairs(pins) do
			pin0.Visible = false
		end
		for _, q in ipairs(list) do
			local mine = q.id == o.id
			local d = if mine then 10 else 7
			local dot = pins[q.id] or round(rect(radar, 0, 0, d, d, if mine then mint else orange), 5)
			local x, y = place(if mine then s else q)
			dot.Position = UDim2.fromOffset(x - d / 2, y - d / 2)
			dot.Visible = true
			pins[q.id] = dot
		end
	end
	show(nil)
	return {
		show = show,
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
