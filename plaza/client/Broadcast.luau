-- A shared-clock exhibition. No networking, economy, accounts or real race state.
local B = {}
B.names = { "루멘", "아크", "시엘", "노바", "유노", "링스", "미라", "오닉스" }
local colors = {
	{ 67, 245, 208 },
	{ 250, 179, 85 },
	{ 118, 195, 254 },
	{ 244, 124, 146 },
	{ 205, 169, 255 },
	{ 221, 244, 118 },
	{ 248, 246, 237 },
	{ 109, 142, 248 },
}
local courses = { "Loop", "Metro", "Fjord" }
local venues = { "적동 자오선", "청람 환승구", "유리빙하 협만" }
function B.frame(now)
	local n = math.floor(now / 144)
	local elapsed = now % 144 - 12
	local grid = {}
	for i = 1, 8 do
		local finish = 112 + 5 * math.sin(n * 1.738 + i * 21.31) + 2 * math.sin(i * 3.41 + n * 0.38)
		local u = math.clamp(elapsed / finish, 0, 1)
		local d = u * 10 + 0.082 * math.sin(math.pi * u) * math.sin(41 * u + i * 4 + n)
		grid[i] = { id = i, progress = d, finish = finish }
	end
	table.sort(grid, function(a, b)
		if a.progress == b.progress then
			if a.progress == 0 or a.finish == b.finish then
				return a.id < b.id
			end
			return a.finish < b.finish
		end
		return a.progress > b.progress
	end)
	return n % 3 + 1, elapsed, grid
end
function B.new(playerGui, charts)
	local rgb = Color3.fromRGB
	local mint = rgb(69, 241, 207)
	local tracks = {}
	for _, k in ipairs(courses) do
		local path = {}
		for _, p in ipairs(charts[k]) do
			if not p[3] then
				table.insert(path, p)
			end
		end
		table.insert(tracks, path)
	end
	local selected = nil
	local function element(parent, kind, x, y, w, h, c)
		local v = Instance.new(kind)
		v.Size = UDim2.fromScale(w, h)
		v.Position = UDim2.fromScale(x, y)
		v.BackgroundColor3 = c
		v.BorderSizePixel = 0
		v.Parent = parent
		return v
	end
	local function label(parent, x, y, w, h, c)
		local v = element(parent, "TextLabel", x, y, w, h, c)
		v.BackgroundTransparency = 1
		v.TextScaled = true
		v.TextColor3 = c
		v.TextXAlignment = Enum.TextXAlignment.Left
		v.Font = Enum.Font.GothamBold
		return v
	end
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Back
	surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	surface.CanvasSize = Vector2.new(1170, 510)
	surface.LightInfluence = 0
	surface.MaxDistance = 175
	surface.Parent = playerGui
	local function display(parent)
		local root = element(parent, "Frame", 0, 0, 1, 1, rgb(10, 24, 41))
		local heading = label(root, 0.04, 0.05, 0.58, 0.083, mint)
		local status = label(root, 0.65, 0.05, 0.32, 0.083, rgb(255, 207, 120))
		local map = element(root, "Frame", 0.035, 0.19, 0.55, 0.75, rgb(19, 41, 63))
		local pins, rows = {}, {}
		for i, c in ipairs(colors) do
			local col = rgb(table.unpack(c))
			local pin = label(map, 0, 0, 0.061, 0.10, rgb(7, 20, 31))
			pin.BackgroundTransparency = 0
			pin.BackgroundColor3 = col
			pin.TextXAlignment = Enum.TextXAlignment.Center
			pin.AnchorPoint = Vector2.new(0.5, 0.5)
			pin.ZIndex = 2
			pin.Text = tostring(i)
			pins[i] = pin
			rows[i] = label(root, 0.63, 0.17 + (i - 1) * 0.098, 0.35, 0.079, col)
		end
		local course, layer
		return function(k, time, grid)
			local path = tracks[k]
			if k ~= course then
				course = k
				if layer then
					layer:Destroy()
				end
				layer = element(map, "Frame", 0, 0, 1, 1, map.BackgroundColor3)
				for _, p in ipairs(path) do
					element(layer, "Frame", p[1], p[2], 0.011, 0.016, rgb(111, 155, 182))
				end
				heading.Text = "시범 중계    /    " .. venues[k]
			end
			status.Text = if time < 0
				then ("출발  %02d초"):format(math.ceil(-time))
				elseif grid[1].progress >= 10 then "우승   " .. B.names[grid[1].id]
				else ("LAP    %02d  /  10"):format(math.floor(grid[1].progress) + 1)
			for rank, v in ipairs(grid) do
				local i = v.id
				local u = (v.progress % 1) * #path
				local j = math.floor(u)
				local a, b, f = path[j + 1], path[(j + 1) % #path + 1], u - j
				local pin = pins[i]
				pin.Position = UDim2.fromScale(a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f + 0.017 * (i - 4.5))
				pin.ZIndex = if selected == i then 4 else 2
				pin.Size = if selected == i then UDim2.fromScale(0.085, 0.14) else UDim2.fromScale(0.06, 0.095)
				local line = rows[rank]
				line.TextColor3 = pin.BackgroundColor3
				line.Text = ("%d    %02d   %s    %s"):format(
					rank,
					i,
					B.names[i],
					if selected == i then "응원" elseif v.progress == 10 then ("%.2f"):format(v.finish) else ""
				)
			end
		end
	end
	local board, detail, last = display(surface), nil, -1
	return {
		names = B.names,
		cheer = function(i)
			selected = if selected == i then nil else i
		end,
		fan = function()
			return selected
		end,
		mount = function(parent)
			detail = display(parent)
			last = -1
		end,
		unmount = function()
			detail = nil
		end,
		update = function(now, active)
			if surface.Enabled ~= active then
				surface.Enabled = active
			end
			if not active or now - last < 1 / 15 then
				return
			end
			last = now
			local k, elapsed, grid = B.frame(now)
			local deck = workspace:FindFirstChild("FlightDeck")
			local panel = deck and deck:FindFirstChild("PlazaScreen")
			if surface.Adornee ~= panel then
				surface.Adornee = panel
			end
			if panel then
				board(k, elapsed, grid)
			end
			if detail then
				detail(k, elapsed, grid)
			end
		end,
	}
end
return B
