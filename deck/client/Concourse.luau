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
local scenery = {
	Loop = "염전 • 암벽 협곡 • 산업 터널",
	Metro = "광장 • 환승로 • 고가교",
	Fjord = "빙원 • 협만 교량 • 빙벽",
	Run = "자오선 • 편도 7구간",
}
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local ink, slate, light, teal, gold =
	rgb(16, 29, 42), rgb(36, 58, 74), rgb(225, 239, 240), rgb(31, 106, 108), rgb(255, 190, 114)
function Deck.layout(w, h)
	return math.max(1, math.min(w - 16, 580)), math.max(1, math.min(h - 66, 570)), if w < 500 then 0.96 else 0.70
end
function Deck.new(o)
	local screen, send = o.screen, o.send
	local s, page = nil, "Walk"
	local showing, model, cam, orbit, zoom = nil, nil, nil, 0.45, 14
	local gui = game:GetService("GuiService")
	local input = game:GetService("UserInputService")
	local function widget(kind, parent)
		local x = Instance.new(kind)
		x.Parent = parent
		x.BorderSizePixel = 0
		x.BackgroundColor3 = ink
		if kind == "TextLabel" or kind == "TextButton" or kind == "TextBox" then
			x.TextColor3 = light
			x.Font = Enum.Font.GothamMedium
			x.TextSize = 15
			x.TextWrapped = true
		end
		return x
	end
	local bar = widget("Frame", screen)
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.fromScale(0.5, 0.012)
	bar.Visible = false
	local title = widget("TextLabel", bar)
	title.Size = UDim2.fromScale(0.43, 1)
	title.TextSize = 13
	local win = widget("Frame", screen)
	win.AnchorPoint = Vector2.new(0.5, 0.5)
	win.Position = UDim2.new(0.5, 0, 0.5, 20)
	win.Active = true
	win.Visible = false
	local cap = widget("TextLabel", win)
	cap.Size = UDim2.new(0.78, 0, 0, 38)
	cap.BackgroundColor3 = teal
	local list = widget("ScrollingFrame", win)
	list.Position = UDim2.fromOffset(8, 44)
	list.Size = UDim2.new(1, -16, 1, -52)
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 5)
	layout.Parent = list
	local function style(b)
		b.BackgroundColor3 = slate
		b.Selectable = true
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 6)
		c.Parent = b
	end
	local toast = widget("TextLabel", screen)
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 46)
	toast.Size = UDim2.new(0.8, 0, 0, 34)
	toast.Visible = false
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
		b.Activated:Connect(cb)
		return b
	end
	local play = fixed(bar, "경기", 0.43, 0.19, function()
		open(if s.stage == "Queue" then "Room" else "Play")
	end)
	local garage = fixed(bar, "차고", 0.62, 0.19, function()
		open("Garage")
	end)
	fixed(bar, "설정 K", 0.81, 0.19, function()
		open("Walk")
		o.settings()
	end)
	local close = fixed(win, "닫기", 0.80, 0.20, function()
		open("Walk")
		if input.GamepadEnabled then
			gui.SelectedObject = play
		end
	end)
	close.Size = UDim2.new(0.2, -2, 0, 38)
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
			b.BackgroundColor3 = teal
		end
		b.Activated:Connect(fn)
		first = first or b
		return b
	end
	local function context(op, value)
		send(op, { id = s.roomId, rev = s.revision, value = value })
	end
	local function chart(k)
		local box = row("Frame", 116)
		local v = o.series.venues[k]
		box.BackgroundColor3 = slate
		local map = widget("Frame", box)
		map.Position = UDim2.fromScale(0.02, 0.05)
		map.Size = UDim2.fromScale(0.43, 0.90)
		map.BackgroundTransparency = 1
		for _, p in ipairs(o.charts[k]) do
			local d = widget("Frame", map)
			d.Size = UDim2.fromOffset(3, 3)
			d.Position = UDim2.fromScale(p[1], p[2])
			d.BackgroundColor3 = if p[3] then gold else rgb(97, 225, 208)
		end
		local note = widget("TextLabel", box)
		note.Position = UDim2.fromScale(0.47, 0)
		note.Size = UDim2.fromScale(0.51, 1)
		note.BackgroundTransparency = 1
		note.Text = v.code .. "\n" .. v.title .. "\n" .. scenery[k]
	end
	local part = 1
	local rememberCode = ""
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
		title.Text = string.format("FLIGHT DECK\n%s   ·   %d CR", s.craft, s.profile.credits)
		play.Text = if s.stage == "Queue" then "대기방" else "경기"
		for _, v in ipairs(list:GetChildren()) do
			if v ~= layout then
				v:Destroy()
			end
		end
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
		})[page] or "FLIGHT DECK"
		if s.notice then
			label(s.notice, 40).TextColor3 = gold
		end
		if page == "Play" then
			chart(s.course)
			button(
				if s.mode == "Trial"
						or s.mode == "Practice"
						or s.mode == "Survey"
					then "출격   /   " .. names[s.mode]
					else "빠른 참가   /   " .. names[s.mode],
				function()
					send("Quick")
				end,
				true
			)
			button("공개 방 목록 · 방 만들기 · 코드 참가", function()
				open("Rooms")
			end)
			label("방식 선택   /   멀티플레이에는 AI가 없습니다.")
			for _, v in ipairs(modes) do
				button((if s.mode == v[1] then "●   " else "") .. v[2] .. "    " .. v[3], function()
					send("Mode", v[1])
				end, s.mode == v[1])
			end
			label("항로 선택   /   청록 본선 · 금색 지름길")
			for _, k in ipairs(o.series.keys) do
				button(o.series.venues[k].title .. "    " .. scenery[k], function()
					send("Course", k)
				end, s.course == k)
			end
			label(
				"연습: ↑ 가속 · ←/→ 조향 · Ctrl 펄스 · Space 추진 · R 복구. 변경된 키는 K에서 확인하세요.",
				50
			)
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
			for i, who in ipairs(s.roster) do
				if who.user == o.player.UserId then
					ready = who.ready
				end
				local line = label(
					("          %s%s  ·  %s / %s   %s%s"):format(
						if i == 1 then "방장 " else "",
						who.name,
						who.craft,
						o.fleet.grades[who.grade],
						if who.ready then "준비" else "대기",
						if who.team then "  팀" .. who.team else ""
					),
					38
				)
				local face = Instance.new("ImageLabel")
				face.BackgroundTransparency = 1
				face.Size = UDim2.fromOffset(34, 34)
				if who.user > 0 then
					face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. who.user .. "&w=48&h=48"
				else
					face.Visible = false
				end
				face.Parent = line
			end
			button(if ready then "준비 취소" else "준비 완료", function()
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
			local view = row("ViewportFrame", 146)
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
					"%s  ·  %s 계열   /   %s Lv.%d\n최고 %.0f stud/s   가속 %.1f   접지 %.2f%s",
					id,
					o.series.hulls[id][1],
					o.fleet.grades[h.grade],
					h.level,
					cfg.top,
					cfg.acceleration,
					cfg.grip,
					if s.mode == "Rank" then " · 랭크 레벨 보정" else ""
				),
				54
			)
			if owned and not active then
				button("이 기체 장착", function()
					send("Craft", id)
				end, true)
			end
			for _, k in ipairs(o.fleet.ids) do
				button(
					(if k == s.craft then "장착  " elseif not s.profile.owned[k] then "잠김  " else "보유  ")
						.. k
						.. "   /   "
						.. o.series.hulls[k][3],
					function()
						showing = k
						draw()
					end,
					id == k
				)
			end
			if active then
				label(
					string.format(
						"재고   /   %d CR  ·  %d XP  ·  도장 %d",
						s.profile.credits,
						s.profile.xp,
						h.skin
					)
				)
				button("부품 선택   /   " .. o.fleet.parts[part] .. " Lv." .. h.parts[part], function()
					part = part % 6 + 1
					draw()
				end)
				button("선택 부품 강화 · 60 CR", function()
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
				label("턴은 두 번 완주하면 열립니다.")
			end
		end
		if input.GamepadEnabled and (focused or not wasVisible) then
			local focus = first or close
			for _, v in ipairs(list:GetChildren()) do
				if v:IsA("TextButton") and v.Text == oldText then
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
		elseif io.KeyCode == Enum.KeyCode.P or io.KeyCode == Enum.KeyCode.ButtonY then
			open(if s.stage == "Queue" then "Room" else "Play")
		end
	end)
	local function resize()
		local w, h, k = Deck.layout(screen.AbsoluteSize.X, screen.AbsoluteSize.Y)
		win.Size = UDim2.fromOffset(w, h)
		bar.Size = UDim2.new(k, 0, 0, 40)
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
			open(prompt.Name)
		end
	end)
	return {
		sync = function(state)
			if (state.notice or not s) and state.stage == "Lobby" then
				toastRev += 1
				local mark = toastRev
				toast.Text = state.notice or "공용 격납고 · 자유 이동   /   P 경기 · G 차고 · K 설정"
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
			if unchanged and (page == "Garage" or page == "Play" or page == "Walk") then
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
