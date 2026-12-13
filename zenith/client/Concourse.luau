-- Private overlay over the shared, normally controlled Roblox character. Never constructs a track.
local Deck = {}
local modes = {
	{ "Trial", "타임어택", "1인 · 내 고스트" },
	{ "Practice", "연습 비행", "1인 · 페이스 기체" },
	{ "Survey", "자유 탐사", "1인 · 시간 제한 없음" },
	{ "Speed", "개인 스피드", "2–8인 · 실제 플레이어" },
	{ "Team", "팀 스피드", "4/6/8인 · 균등 편성" },
	{ "Item", "개인 아이템", "2–8인 · 실제 플레이어" },
	{ "TeamItem", "팀 아이템", "4/6/8인 · 균등 편성" },
	{ "Rank", "랭크", "2–8인 · 동일 등급" },
}
local names = {}
for _, v in ipairs(modes) do
	names[v[1]] = v[2]
end
local abilities = {
	Sable = "차체 안정화",
	Tern = "고각 선회",
	Iris = "펄스 도약",
}
local grades = { "일반", "레어", "에픽", "레전드", "유니크" }
local parts = {
	"구동기 · 최고속도",
	"분사기 · 가속",
	"고정자 · 접지",
	"안정판 · 조향",
	"냉각기 · 펄스 시간",
	"전지 · 충전",
}
local scenery = {
	Loop = "넓은 염전과 협곡을 지나는 완만한 코스",
	Metro = "고가교와 터널이 교차하는 도심 코스",
	Fjord = "좁은 빙벽과 연속 낙차가 있는 고난도 코스",
}
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local ink, slate, light = rgb(11, 21, 36), rgb(32, 50, 72), rgb(240, 247, 255)
local mint, gold, muted = rgb(76, 242, 208), rgb(255, 191, 110), rgb(175, 198, 214)
local difficultyInk = { mint, gold, rgb(255, 132, 128) }
local function round(panel, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 7)
	c.Parent = panel
end
local function tint(b, col)
	b.BackgroundColor3 = col
	b.TextColor3 = ink
	b.Font = Enum.Font.GothamBold
	return b
end
function Deck.layout(w, h)
	return math.max(1, math.min(w - 16, 686)),
		math.max(1, math.min(h - 80, 622)),
		math.clamp(690 / math.max(w, 1), 0.24, 0.96)
end
function Deck.new(o)
	local screen, send = o.screen, o.send
	local click = o.click or function() end
	local key = o.key
		or function(name)
			return ({ Settings = "K", Boost = "LeftControl", Burn = "Space", Skill = "F" })[name]
		end
	local s, page = nil, "Walk"
	local showing, model, cam, orbit, zoom = nil, nil, nil, 0.45, 14
	local gui = game:GetService("GuiService")
	local input = game:GetService("UserInputService")
	local function widget(kind, parent, textLimit)
		local x = Instance.new(kind)
		x.Parent = parent
		x.BorderSizePixel = 0
		x.BackgroundColor3 = ink
		if kind == "TextLabel" or kind == "TextButton" or kind == "TextBox" then
			x.TextColor3 = light
			x.Font = Enum.Font.GothamMedium
			x.TextSize = 16
			x.Text = ""
			if kind ~= "TextBox" then
				x.TextScaled = true
				local limits = Instance.new("UITextSizeConstraint")
				limits.MinTextSize, limits.MaxTextSize = 9, textLimit or 16
				limits.Name = "Type"
				limits.Parent = x
			end
			x.TextWrapped = true
		end
		return x
	end
	local bar = widget("Frame", screen)
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.fromScale(0.5, 0.012)
	bar.Visible = false
	bar.BackgroundTransparency = 0.05
	round(bar, 8)
	local title = widget("TextLabel", bar)
	title.Size = UDim2.fromScale(0.43, 1)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	local win = widget("Frame", screen)
	win.AnchorPoint = Vector2.new(0.5, 0.5)
	win.Position = UDim2.new(0.5, 0, 0.5, 20)
	round(win, 12)
	win.BackgroundTransparency = 0.025
	win.Active = true
	win.Visible = false
	local cap = widget("TextLabel", win, 19)

	cap.TextColor3 = mint
	cap.Font = Enum.Font.GothamBold
	cap.BackgroundTransparency = 1
	cap.TextXAlignment = Enum.TextXAlignment.Left
	cap.Position = UDim2.fromOffset(16, 4)
	cap.Size = UDim2.new(0.77, -16, 0, 36)
	local list = widget("ScrollingFrame", win)
	list.Position = UDim2.fromOffset(14, 48)
	list.Size = UDim2.new(1, -20, 1, -60)
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 5)
	layout.Parent = list
	local focusables = {}
	local function style(b)
		b.BackgroundColor3 = slate
		b.Selectable = true
		table.insert(focusables, b)
		round(b)
	end
	local toast = widget("TextLabel", screen)
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 46)
	toast.Size = UDim2.new(0.8, 0, 0, 34)
	toast.Visible = false
	toast.ZIndex = 9
	toast.TextColor3 = mint
	round(toast, 8)
	local toastRev = 0
	local draw
	local function open(p)
		if not s then
			return
		end
		page = p
		list.CanvasPosition = Vector2.zero
		draw()
	end
	local function fixed(parent, text, x, w, cb)
		local b = widget("TextButton", parent)
		b.Text = text
		b.Position = UDim2.fromScale(x, 0)
		b.Size = UDim2.new(w, -2, 1, 0)
		style(b)
		b.Activated:Connect(function()
			click()
			cb()
		end)
		return b
	end
	local play = fixed(bar, "경기", 0.43, 0.19, function()
		open(if page == "Play" or page == "Room" then "Walk" elseif s.stage == "Queue" then "Room" else "Play")
	end)
	tint(play, mint)
	local garage = fixed(bar, "차고", 0.62, 0.19, function()
		open("Garage")
	end)
	local options = fixed(bar, "설정 K", 0.81, 0.19, function()
		open("Walk")
		o.settings()
	end)
	garage.TextColor3 = gold
	local close = fixed(win, "닫기", 0.80, 0.20, function()
		open("Walk")
		if input.GamepadEnabled then
			gui.SelectedObject = play
		end
	end)
	close.Size = UDim2.new(0.2, -12, 0, 32)
	close.Position = UDim2.new(0.80, 0, 0, 6)
	local order, first = 0, nil
	local function row(kind, h)
		order += 1
		local x = widget(kind, list)
		x.LayoutOrder = order
		x.Size = UDim2.new(1, -8, 0, h)
		return x
	end
	local function label(text, h)
		local b = row("TextLabel", h or 34)
		b.BackgroundTransparency = 1
		b.Text = text
		b.TextXAlignment = Enum.TextXAlignment.Left
		return b
	end
	local function button(text, fn, accent)
		local b = row("TextButton", 40)
		style(b)
		b.Text = text
		if accent then
			tint(b, mint)
		end
		b.Activated:Connect(function()
			click()
			fn()
		end)
		first = first or b
		return b
	end
	local function context(op, value)
		send(op, { id = s.roomId, rev = s.revision, value = value })
	end
	local function strip(h)
		local band = row("Frame", h)
		band.BackgroundTransparency = 1
		return band
	end
	local function heading(str)
		local text = label(str, 24)
		text.TextColor3 = muted
		return text
	end
	local function info(frame, x, y, w, h, str, colour, limit)
		local z = widget("TextLabel", frame, limit)
		z.Position = UDim2.fromScale(x, y)
		z.Size = UDim2.fromScale(w, h)
		z.TextXAlignment = Enum.TextXAlignment.Left
		z.BackgroundTransparency = 1
		z.TextColor3 = colour or light
		z.Text = str
		return z
	end
	local function card(frame, i, n, text, fn, selected)
		local b = fixed(frame, text, (i - 1) / n, 1 / n, fn)
		b.Size = UDim2.new(1 / n, -4, 1, 0)
		if selected then
			tint(b, mint)
		end
		first = first or b
		return b
	end
	local function chart(k)
		local box = row("Frame", 126)
		round(box)
		local v = o.series.venues[k]
		box.BackgroundColor3 = rgb(19, 36, 54)
		local map = widget("Frame", box)
		map.AnchorPoint = Vector2.new(0.5, 0.5)
		map.Position = UDim2.fromScale(0.19, 0.50)
		map.Size = UDim2.fromScale(0.37, 0.96)
		map.BackgroundTransparency = 1
		local keep = Instance.new("UIAspectRatioConstraint")
		keep.AspectRatio = 1.37
		keep.Parent = map
		for i = 1, 4 do
			for _, horizontal in ipairs({ true, false }) do
				local line = widget("Frame", map)
				line.Size = if horizontal then UDim2.new(1, 0, 0, 1) else UDim2.new(0, 1, 1, 0)
				line.Position = if horizontal then UDim2.fromScale(0, i / 5) else UDim2.fromScale(i / 5, 0)
				line.BackgroundColor3 = slate
			end
		end
		local function pin(p, r, c)
			local d = widget("Frame", map)
			d.AnchorPoint = Vector2.new(0.5, 0.5)
			d.Size = UDim2.fromOffset(r, r)
			d.Position = UDim2.fromScale(p[1], p[2])
			d.BackgroundColor3 = c
			return d
		end
		local path = o.charts[k]
		for _, p in ipairs(path) do
			pin(p, 3, if p[3] then gold else mint)
		end
		if path[1] then
			pin(path[1], 8, light).Rotation = 45
		end
		local level = v.level
		local dives = 0
		for _ in pairs(v.dives or {}) do
			dives += 1
		end
		local tier =
			info(box, 0.39, 0.07, 0.59, 0.19, v.code .. "    /    " .. (v.difficulty or ""), difficultyInk[level])
		tier.Font = Enum.Font.GothamBold
		local venue = info(box, 0.39, 0.27, 0.59, 0.24, v.title, light, 24)
		venue.Font = Enum.Font.GothamBold
		info(box, 0.39, 0.53, 0.59, 0.20, scenery[k], muted)
		info(box, 0.39, 0.75, 0.59, 0.18, ("1랩   ·   다이빙 %d회   ·   지름길 2곳"):format(dives), gold)
	end
	local part = 1
	local rememberCode = ""
	local entry
	draw = function()
		if not s then
			return
		end
		local wasVisible = win.Visible
		local old = gui.SelectedObject
		local focused = old and old:IsDescendantOf(win)
		local oldText = if focused and old:IsA("TextButton") then old.Text else nil
		local social = s.stage == "Lobby" or s.stage == "Queue"
		bar.Visible = social and not o.modal()
		garage.Visible = s.stage == "Lobby"
		win.Visible = bar.Visible and page ~= "Walk"
		title.Text = string.format("ZENITH   /   궤도 정거장\n%s      %d CR", s.craft, s.profile.credits)
		play.Text = if s.stage == "Queue" then "대기방  P" else "경기  P"
		garage.Text = "차고  G"
		play.Size = UDim2.new(if s.stage == "Lobby" then 0.19 else 0.38, -2, 1, 0)
		options.Text = "설정 " .. key("Settings")
		table.clear(focusables)
		if win.Visible or o.modal() then
			toast.Visible = false
		end
		for _, v in ipairs(list:GetChildren()) do
			if v ~= layout then
				v:Destroy()
			end
		end
		entry = nil
		cam = nil
		model = nil
		order = 0
		first = nil
		if not win.Visible then
			return
		end
		if s.stage == "Queue" then
			page = "Room"
		end
		cap.Text = ({
			Play = "01   /   출격 관제",
			Garage = "02   /   개인 차고",
			Rooms = "03   /   대기방 찾기",
			Room = "04   /   출발 준비",
		})[page] or "ZENITH"
		if s.notice then
			label(s.notice, 40).TextColor3 = gold
		end
		if page == "Play" then
			local courses = strip(50)
			for i, k in ipairs(o.series.keys) do
				local v = o.series.venues[k]
				local b = card(courses, i, 3, ("%02d   %s\n%s"):format(i, v.difficulty or "", v.title), function()
					if s.course ~= k then
						send("Course", k)
					end
				end, s.course == k)
				if s.course ~= k then
					b.TextColor3 = difficultyInk[i]
				end
			end
			chart(s.course)
			local solo = table.find({ "Trial", "Practice", "Survey" }, s.mode) ~= nil
			local launch = button(
				(if solo then "출격" else "빠른 참가")
					.. "     /     "
					.. names[s.mode]
					.. "     ·     "
					.. s.craft,
				function()
					send("Quick")
				end,
				true
			)
			launch.Size = UDim2.new(1, -8, 0, 46)
			first = launch
			heading("경기 방식     /     멀티플레이는 실제 플레이어만 참가")
			local line
			for i, v in ipairs(modes) do
				if i % 2 == 1 then
					line = strip(43)
				end
				local selected = s.mode == v[1]
				local m = card(line, (i - 1) % 2 + 1, 2, v[2] .. "   /   " .. v[3], function()
					if s.mode ~= v[1] then
						send("Mode", v[1])
					end
				end, selected)
				if selected then
					m.BackgroundColor3 = rgb(20, 81, 83)
					m.TextColor3 = mint
				end
			end
			button("공개 방 목록    ·    방 만들기    ·    코드 참가", function()
				open("Rooms")
			end)
			label(
				"청록은 본선, 금색은 좁은 지름길입니다.\nW 가속    ·    "
					.. key("Boost")
					.. " 펄스    ·    "
					.. key("Burn")
					.. " 지속 추진",
				48
			).TextColor3 =
				muted
		elseif page == "Rooms" then
			button("← 방식·항로   /   " .. names[s.mode] .. " · " .. o.series.venues[s.course].title, function()
				open("Play")
			end)
			if not table.find({ "Survey", "Practice", "Trial" }, s.mode) then
				button("공개 방 만들기", function()
					send("Public")
				end, true)
				button("코드 방 만들기", function()
					send("Private")
				end)
			else
				label("방을 만들려면 먼저 멀티플레이 방식을 선택하세요.")
			end
			local code = row("TextBox", 40)
			round(code)
			code.BackgroundColor3 = slate
			code.PlaceholderColor3 = muted
			entry = code
			code.PlaceholderText = "비공개 방 코드"
			code.Text = rememberCode
			code.ClearTextOnFocus = false
			code:GetPropertyChangedSignal("Text"):Connect(function()
				rememberCode = code.Text:sub(1, 8)
			end)
			button("코드로 참가", function()
				send("Code", rememberCode)
			end)
			label("공개 대기방   /   " .. #(s.cards or {}))
			for _, r in ipairs(s.cards or {}) do
				button(
					names[r.mode]
						.. " · "
						.. o.series.venues[r.course].title
						.. " · "
						.. r.size
						.. "/8  #"
						.. r.id:sub(1, 5),
					function()
						send("Enter", { id = r.id, rev = r.rev })
					end
				)
			end
		elseif page == "Room" then
			label(
				names[s.mode]
					.. "   /   "
					.. o.series.venues[s.course].title
					.. "   ·   "
					.. s.room
					.. "/8"
					.. (if s.code then "   코드 " .. s.code else "   공개 방"),
				44
			)
			local ready = false
			local count = 0
			for i, who in ipairs(s.roster) do
				if who.ready then
					count += 1
				end
				if who.user == o.player.UserId then
					ready = who.ready
				end
				local stripRow = strip(38)
				stripRow.BackgroundTransparency = 0.32
				stripRow.BackgroundColor3 = slate
				round(stripRow)
				local line = info(
					stripRow,
					0.12,
					0.04,
					0.86,
					0.92,
					("%s%s  ·  %s / %s   %s%s"):format(
						if i == 1 then "방장 " else "",
						who.name,
						who.craft,
						grades[who.grade],
						if who.ready then "준비" else "대기",
						if who.team then (if who.team == 1 then "  청록" else "  황금") else ""
					),
					if who.ready then mint else light
				)
				line.Font = if who.user == o.player.UserId then Enum.Font.GothamBold else Enum.Font.GothamMedium
				local face = Instance.new("ImageLabel")
				face.BackgroundTransparency = 1
				face.Size = UDim2.fromOffset(34, 34)
				if who.user > 0 then
					face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. who.user .. "&w=48&h=48"
				else
					face.Visible = false
				end
				face.Position = UDim2.fromOffset(2, 2)
				face.Parent = stripRow
			end
			local readyLabel = if ready then "준비 취소" else "준비 완료"
			button(readyLabel .. "    /    " .. count .. "명 준비", function()
				context("Check", not ready)
			end, true)
			if s.host then
				button("전원 준비 시 출발", function()
					context("Start")
				end)
			end
			button("대기방 나가기", function()
				context("Leave")
			end)
		elseif page == "Garage" then
			local id = showing or s.craft
			local owned = s.profile.owned[id]
			local active = id == s.craft
			local view = row("ViewportFrame", 174)
			round(view)
			view.Ambient = rgb(160, 177, 187)
			view.LightColor = rgb(255, 235, 205)
			view.BackgroundColor3 = slate
			cam = Instance.new("Camera")
			cam.FieldOfView = 48
			cam.Parent = view
			view.CurrentCamera = cam
			local template = o.template(id)
			if template then
				model = template:Clone()
				model:PivotTo(CFrame.new())
				local skin = active and s.profile.skin or (s.profile.hangar[id] or {}).skin
				if skin == 2 or skin == 3 then
					for _, p in ipairs(model:GetChildren()) do
						if p:IsA("BasePart") and p.Name == "gold" then
							p.Color = if skin == 2 then rgb(89, 225, 203) else rgb(220, 116, 194)
						end
					end
				end
				model.Parent = view
			end
			local function adjust()
				if cam then
					cam.CFrame = CFrame.lookAt(
						Vector3.new(math.cos(orbit) * zoom, zoom * 0.42, math.sin(orbit) * zoom),
						Vector3.zero
					)
				end
			end
			adjust()
			local controls = row("Frame", 34)
			fixed(controls, "↶", 0, 0.25, function()
				orbit -= 0.4
				adjust()
			end)
			fixed(controls, "↷", 0.25, 0.25, function()
				orbit += 0.4
				adjust()
			end)
			fixed(controls, "＋", 0.5, 0.25, function()
				zoom = math.max(8, zoom - 1.5)
				adjust()
			end)
			fixed(controls, "−", 0.75, 0.25, function()
				zoom = math.min(24, zoom + 1.5)
				adjust()
			end)
			local h = if active
				then s.profile
				else s.profile.hangar[id] or { level = 1, grade = 1, parts = { 0, 0, 0, 0, 0, 0 }, skin = 1 }
			local cfg = o.fleet.tune(o.base, h, id, s.mode == "Rank")
			label(
				string.format(
					"%s  ·  %s 계열   /   %s Lv.%d%s\n최고 %.0f stud/s   가속 %.1f   접지 %.2f   충전 %.2f\n%s    /    %s",
					id,
					o.series.hulls[id][1],
					grades[h.grade],
					h.level,
					if s.mode == "Rank" then " · 랭크 레벨 보정" else "",
					cfg.top,
					cfg.acceleration,
					cfg.grip,
					cfg.chargeRate,
					key("Skill"),
					abilities[cfg.class]
				),
				54
			)
			if owned and not active then
				button("이 기체 장착", function()
					send("Craft", id)
				end, true)
			end
			local band
			for i, k in ipairs(o.fleet.ids) do
				if i % 3 == 1 then
					band = strip(46)
				end
				local state = if k == s.craft then "장착" elseif s.profile.owned[k] then "보유" else "잠김"
				card(band, (i - 1) % 3 + 1, 3, k .. "    " .. state .. "\n" .. o.series.hulls[k][3], function()
					showing = k
					draw()
					list.CanvasPosition = Vector2.zero
				end, id == k)
			end
			if active then
				label(
					string.format(
						"보유   /   %d CR  ·  %d XP  ·  도장 %d",
						s.profile.credits,
						s.profile.xp,
						h.skin
					)
				)
				local partStrip
				for i, name in ipairs(parts) do
					if i % 3 == 1 then
						partStrip = strip(42)
					end
					card(partStrip, (i - 1) % 3 + 1, 3, name .. "\nLv." .. h.parts[i], function()
						part = i
						draw()
					end, i == part)
				end
				button(parts[part] .. " 강화    /    60 CR", function()
					send("Shop", { "Part", part })
				end)
				button("레벨 강화 · 80 CR", function()
					send("Shop", { "Level" })
				end)
				button("승급 · Lv3 · 성공 65% · 실패 포함 120 CR", function()
					send("Shop", { "Promote" })
				end)
				button("도장 변경", function()
					send("Shop", { "Skin" })
				end)
				button(if s.profile.seasonClaim then "시즌 보상 수령됨" else "시즌 보상 · 75 XP", function()
					send("Shop", { "Season" })
				end)
			elseif not owned then
				label("Tern은 두 번 완주하면 열립니다.")
			end
		end
		if input.GamepadEnabled and (focused or not wasVisible) then
			local focus = first or close
			for _, v in ipairs(focusables) do
				if v.Text == oldText then
					focus = v
					break
				end
			end
			gui.SelectedObject = focus
		end
	end
	input.InputBegan:Connect(function(io, gp)
		if gp or input:GetFocusedTextBox() or not s or o.modal() or (s.stage ~= "Queue" and s.stage ~= "Lobby") then
			return
		end
		if io.KeyCode == Enum.KeyCode.G and s.stage == "Lobby" then
			open(if page == "Garage" then "Walk" else "Garage")
		elseif io.KeyCode == Enum.KeyCode.ButtonB then
			open("Walk")
		elseif io.KeyCode == Enum.KeyCode.P or io.KeyCode == Enum.KeyCode.ButtonY then
			open(if page == "Play" or page == "Room" then "Walk" elseif s.stage == "Queue" then "Room" else "Play")
		end
	end)
	local function resize()
		local w, h, k = Deck.layout(screen.AbsoluteSize.X, screen.AbsoluteSize.Y)
		win.Size = UDim2.fromOffset(w, h)
		bar.Size = UDim2.new(k, 0, 0, 44)
		toast.Size = UDim2.fromOffset(w, 36)
		toast.Position = UDim2.new(0.5, 0, 0.012, 50)
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, p)
		if
			(not p or p == o.player)
			and s
			and s.stage == "Lobby"
			and prompt:IsDescendantOf(workspace.FlightDeck)
			and not o.modal()
		then
			local course = prompt.Name:match("^Course_(%a+)$")
			if course and o.series.venues[course] then
				if s.course ~= course then
					send("Course", course)
				end
				open("Play")
			elseif table.find({ "Play", "Rooms", "Garage" }, prompt.Name) then
				open(prompt.Name)
			end
		end
	end)
	return {
		sync = function(state)
			if (state.notice or not s) and state.stage == "Lobby" then
				toastRev += 1
				local mark = toastRev
				toast.Text = state.notice
					or "공용 정거장     /     P 경기    ·    G 차고    ·    "
						.. key("Settings")
						.. " 설정"
				toast.Visible = true
				task.delay(4, function()
					if toastRev == mark then
						toast.Visible = false
					end
				end)
			else
				toast.Visible = false
			end
			local unchanged = s
				and s.version == state.version
				and s.stage == state.stage
				and s.revision == state.revision
				and not state.notice
			if
				unchanged
				and (
					page == "Garage"
					or page == "Play"
					or page == "Walk"
					or page == "Room"
					or (entry and input:GetFocusedTextBox() == entry)
				)
			then
				s = state
				return
			end
			local oldStage = s and s.stage
			s = state
			if oldStage ~= s.stage then
				page = if s.stage == "Queue" then "Room" else "Walk"
				showing = nil
			end
			draw()
		end,
		modal = function()
			if s then
				draw()
			end
		end,
	}
end
return Deck
