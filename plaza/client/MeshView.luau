local asset = game:GetService("AssetService")
local V = Vector3.new
local View = {}
local meshOK = true
local releases = setmetatable({}, { __mode = "k" })
local function check(job)
	if job and not job.alive then
		error("retired scene", 0)
	end
end
local function paint(p, col, mat)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Color = Color3.fromRGB(table.unpack(col[mat]))
	p.CastShadow = not (mat == "lamp" or mat == "reflector" or mat == "amber" or mat == "line" or mat == "sunlit")
	p.Material = if not p.CastShadow and mat ~= "line"
		then Enum.Material.Neon
		elseif mat == "metal" or mat == "gold" then Enum.Material.Metal
		else Enum.Material.SmoothPlastic
end

local function stroke(parent, col, bar)
	local a, b = V(table.unpack(bar.a)), V(table.unpack(bar.b))
	local delta = b - a
	if delta.Magnitude < 0.001 then
		return
	end
	local d = delta.Unit
	local h = math.sqrt(d.X * d.X + d.Z * d.Z)
	local right = if h > 0.0001 then V(d.Z / h, 0, -d.X / h) else V(1, 0, 0)
	local p = Instance.new("Part")
	paint(p, col, bar.material)
	p.CanQuery = true
	p.Name = bar.material
	p.Size = V(bar.width, bar.depth, delta.Magnitude)
	p.CFrame = CFrame.fromMatrix((a + b) / 2, right, d:Cross(right), d)
	p.Parent = parent
end
local function wedge(a, b, c, parent, col, mat)
	local ab, ac, bc = b - a, c - a, c - b
	if ab:Dot(ab) > ac:Dot(ac) and ab:Dot(ab) > bc:Dot(bc) then
		c, a = a, c
	elseif ac:Dot(ac) > bc:Dot(bc) then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local cross = ac:Cross(ab)
	if cross.Magnitude < 0.00001 then
		return
	end
	local right, back = cross.Unit, bc.Unit
	local up = back:Cross(right)
	for k = 1, 2 do
		local endp = if k == 1 then b else c
		local len = math.abs((endp - a):Dot(back))
		if len < 0.001 then
			continue
		end
		local w = Instance.new("WedgePart")
		paint(w, col, mat)
		w.Name = mat
		w.Size = V(0.05, math.max(0.05, math.abs(ab:Dot(up))), math.max(0.05, len))
		w.CFrame =
			CFrame.fromMatrix((a + endp) / 2, if k == 1 then right else -right, up, if k == 1 then back else -back)
		w.Parent = parent
	end
end
-- Suppress the back of double-sided panels only in the wedge renderer.
local function faceKey(f)
	local lo, hi = math.min(f[1], f[2], f[3]), math.max(f[1], f[2], f[3])
	return lo .. ":" .. (f[1] + f[2] + f[3] - lo - hi) .. ":" .. hi
end
local function group(parent, faces, verts, col, mat, job)
	check(job)
	if meshOK then
		local em, part
		local ok, err = pcall(function()
			em = assert(asset:CreateEditableMesh(), "EditableMesh unavailable")
			local map = {}
			local lo, hi = V(math.huge, math.huge, math.huge), V(-math.huge, -math.huge, -math.huge)
			for _, f in ipairs(faces) do
				for j = 1, 3 do
					local p = verts[f[j]]
					lo = lo:Min(p)
					hi = hi:Max(p)
				end
			end
			local mid = (lo + hi) / 2
			for _, f in ipairs(faces) do
				for j = 1, 3 do
					local i = f[j]
					if not map[i] then
						map[i] = em:AddVertex(verts[i] - mid)
					end
				end
				em:AddTriangle(map[f[1]], map[f[2]], map[f[3]])
			end
			part = asset:CreateMeshPartAsync(Content.fromObject(em))
			check(job)
			local p = part
			paint(p, col, mat)
			p.Name = mat
			p.CFrame = CFrame.new(mid)
			p.Parent = parent
			local function release()
				if em then
					if job then
						job.resources[em] = nil
					end
					em:Destroy()
					em = nil
				end
			end
			if job then
				job.resources[em] = release
			end
			if job then
				releases[parent] = releases[parent] or {}
				table.insert(releases[parent], release)
			else
				parent.Destroying:Once(release)
			end
		end)
		if ok then
			return
		end
		if part then
			part:Destroy()
		end
		if em then
			em:Destroy()
		end
		check(job)
		meshOK = false
		warn("[GR] Local mesh unavailable; using authored triangles: " .. tostring(err))
	end
	local seen = {}
	for _, f in ipairs(faces) do
		local key = faceKey(f)
		if seen[key] then
			continue
		end
		seen[key] = true
		wedge(verts[f[1]], verts[f[2]], verts[f[3]], parent, col, mat)
	end
end
function View.mesh(name, data, col, parent, job)
	check(job)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	local root = Instance.new("Part")
	root.Name = "Origin"
	root.Size = V(0.1, 0.1, 0.1)
	root.Transparency = 1
	paint(root, col, "metal")
	root.Parent = m
	m.PrimaryPart = root
	local groups, points = {}, {}
	-- Single native parts replace entire cuboid face sets when meshes are
	-- unavailable. In particular this keeps the replicated fleet affordable.
	local skip = {}
	if not meshOK and data.strokes then
		for _, bar in ipairs(data.strokes) do
			stroke(m, col, bar)
			for j = bar.first, bar.first + (bar.count or 12) - 1 do
				skip[j] = true
			end
		end
	end
	for index, f in ipairs(data.faces) do
		if skip[index] then
			continue
		end
		for j = 1, 3 do
			local i = f[j]
			if not points[i] then
				points[i] = V(table.unpack(data.v[i]))
			end
		end
		groups[f[4]] = groups[f[4]] or {}
		table.insert(groups[f[4]], f)
	end
	for mat, faces in pairs(groups) do
		group(m, faces, points, col, mat, job)
	end
	return m
end
-- Fixed, low-cost distant scenery. Four intersecting rectangles fill a regular
-- octagon exactly, preserving each visible slalom footprint in the native path.
local function scenery(t, art, geo, parent, job)
	local city = t.venue.theme == "Metro"
	local ice = t.venue.theme == "Fjord"
	local function box(name, x, y, z, w, h, d, mat, angle, kind)
		local p = Instance.new(kind or "Part")
		paint(p, art.colors, mat)
		p.Name = name
		p.CanQuery = true
		p.Size = V(w, h, d)
		p.CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, angle or 0, 0)
		p.Parent = parent
	end
	-- A continuous horizon under the rolling relief, including the lip of the
	-- outer basin. Never feeds into collision, camera or steering.
	for i = -4, 3 do
		for j = -3, 2 do
			box("Horizon", 1920 * (i + 0.5), -94, 1920 * (j + 0.5), 1920, 6, 1920, if city then "deep" else "shale")
		end
	end
	for _, data in ipairs({ art.skyline(t), art.landmarks(t, geo.surface) }) do
		for _, s in ipairs(data.strokes) do
			stroke(parent, art.colors, s)
		end
		task.wait()
		check(job)
	end
	for i, r in ipairs(t.rocks) do
		local y = geo.surface(r.x, r.z)
		local hazard = r.id == "Needle"
		local h = if hazard then r.h * 0.6 elseif ice then r.h * 0.32 else r.h * 0.69
		local skirt = if hazard then 10 else 92
		local function ring(lo, hi, scale, mat)
			local a, b = r.r * scale * 2 * math.cos(math.pi / 8), r.r * scale * 2 * math.sin(math.pi / 8)
			for j = 0, 3 do
				box(r.id, r.x, y + (lo + hi) * 0.5, r.z, a, hi - lo, b, mat, -0.17 - math.pi / 8 - j * math.pi / 4)
			end
		end
		ring(-skirt, h, 1, if hazard then "metal" elseif ice then "ridge" elseif city then "glass" else "oxide")
		if hazard then
			ring(3, 6, 1.01, "amber")
			ring(h * 0.78, h * 0.94, 1.01, "sunlit")
			ring(h, r.h, 0.71, "ink")
			box("Light", r.x, y + r.h, r.z, r.r * 0.7, 1, r.r * 0.7, "amber")
		elseif ice then
			-- Two complementary wedges meet at the same knife edge.
			for _, side in ipairs({ -1, 1 }) do
				box(
					"Ice pinnacle",
					r.x,
					y + h + (r.h - h) * 0.5,
					r.z + side * r.r * 0.4,
					r.r * 1.24,
					r.h - h,
					0.8 * r.r,
					if side > 0 then "frost" else "strata",
					if side > 0 then math.pi else 0,
					"WedgePart"
				)
			end
		elseif city then
			ring(h, h + 3, 0.94, "lamp")
			box("Tower", r.x, y + (r.h + h) * 0.5, r.z, r.r * 1.18, r.h - h, r.r * 1.18, "blue", 0.17)
			box("Spire", r.x, y + r.h, r.z, r.r * 0.87, 3, r.r * 0.87, "ceramic", 0.17)
		else
			ring(h, h + 4, 0.97, "strata")
			ring(h + 4, r.h, 0.79, "clay")
		end
		if i % 24 == 0 then
			task.wait()
			check(job)
		end
	end
end
local function markers(t, art, world)
	for _, sign in ipairs(t.signs) do
		local p = sign.p
		local x, z = p.x + p.dz * (p.edge + 5), p.z - p.dx * (p.edge + 5)
		local y = t.geo.surface(p.x, p.z) + 10
		local anchor = Instance.new("Part")
		paint(anchor, art.colors, "metal")
		anchor.Size = V(0.72, 20, 0.72)
		anchor.CFrame = CFrame.new(x, y - 4, z)
		anchor.Name = "Route marker"
		anchor.Parent = world
		local tag = Instance.new("BillboardGui")
		tag.Size = UDim2.fromOffset(126, 28)
		tag.StudsOffset = V(0, 7, 0)
		tag.MaxDistance = 330
		tag.Parent = anchor
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = Color3.fromRGB(15, 26, 42)
		label.BackgroundTransparency = 0.1
		label.BorderSizePixel = 0
		label.TextColor3 = if sign.cut then Color3.fromRGB(255, 194, 98) else Color3.fromRGB(174, 246, 238)
		label.TextScaled = true
		label.Text = sign.text
		label.Font = Enum.Font.GothamBold
		label.Parent = tag
	end
end
-- Stream authored geometry in a rolling window. Tiles are keyed from the
-- origin, not an assumed world size. Their field vertices agree exactly.
function View.world(t, art, geo, parent, _insertVisual, job, road)
	check(job)
	local world = Instance.new("Folder")
	world.Name = t.venue.theme
	world.Parent = parent
	local grid = art.paintGrid(t)
	local span = art.tileSize
	local cells = {}
	local function id(i, j)
		return i * 8192 + j
	end
	local function cell(x, z)
		local i, j = math.floor(x / span), math.floor(z / span)
		local k = id(i, j)
		if not cells[k] then
			cells[k] = { i = i, j = j, bars = {}, faces = {} }
		end
		return cells[k]
	end
	local function prepare()
		job.status = "항로와 구조물"
		local deck, shell, trim = road.build(t)
		-- Roof chords follow both edges of the turning tunnel. A rectangle
		-- approximating the chord would expose daylight between two panels.
		local offset = #deck.v
		for _, p in ipairs(shell.v) do
			table.insert(deck.v, p)
		end
		for _, bar in ipairs(shell.strokes) do
			if bar.depth < 1 then
				for k = bar.first, bar.first + bar.count - 1 do
					local face = shell.faces[k]
					table.insert(deck.faces, { offset + face[1], offset + face[2], offset + face[3], face[4] })
				end
			else
				table.insert(cell(bar.a[1], bar.a[3]).bars, bar)
			end
		end
		for _, f in ipairs(deck.faces) do
			local p = deck.v[math.min(f[1], f[2], f[3])]
			table.insert(cell(p[1], p[3]).faces, f)
		end
		for _, list in ipairs({ trim, art.parallax(t, geo.surface) }) do
			for _, bar in ipairs(list.strokes) do
				table.insert(cell(bar.a[1], bar.a[3]).bars, bar)
			end
		end
		return deck.v
	end
	local deckVertices = prepare()
	local gx, gz = t.sections[1].x, t.sections[1].z
	local active = {}
	-- The scene builder owns the only yielding worker. Do not release a
	-- partly built tile to another generation when the player cancels.
	local streaming = false
	local workCost = 0
	local function budget(n)
		workCost += n
		if workCost >= (if streaming then 85 else 370) then
			workCost = 0
			task.wait()
		end
		return job.alive
	end
	local function buildTile(c)
		check(job)
		local m = Instance.new("Folder")
		m.Name = "Tile_" .. c.i .. "_" .. c.j
		m.Parent = world
		local function draw(name, data)
			if not meshOK and streaming then
				-- Large dive groups may contain hundreds of triangle pieces.
				-- Draw directly below this tile and yield in bounded packets.
				local done = {}
				local function vec(i)
					return V(table.unpack(data.v[i]))
				end
				for _, f in ipairs(data.faces) do
					local key = faceKey(f)
					if not done[key] then
						done[key] = true
						wedge(vec(f[1]), vec(f[2]), vec(f[3]), m, art.colors, f[4])
						if not budget(2) then
							return
						end
					end
				end
				return
			end
			local part = View.mesh(name, data, art.colors, m, job)
			if releases[part] then
				for _, release in ipairs(releases[part]) do
					table.insert(c.release, release)
				end
				releases[part] = nil
			end
		end
		c.release = {}
		if #c.faces > 0 then
			draw("Ribbon", { v = deckVertices, faces = c.faces })
			if not job.alive then
				return
			end
		end
		for _, bar in ipairs(c.bars) do
			stroke(m, art.colors, bar)
			if not budget(1) then
				return
			end
		end
		local field =
			art.field(geo.bed, grid, c.i * span, c.j * span, art.tileSteps, art.tileSteps, span / art.tileSteps)
		draw("Ground", field)
		if not job.alive then
			return
		end
		c.model = m
		active[c] = true
	end
	local function discard(c)
		for _, release in ipairs(c.release) do
			release()
		end
		c.release = nil
		c.model:Destroy()
		c.model = nil
		active[c] = nil
	end
	local function distance2(c)
		return (c.i + 0.5 - gx / span) ^ 2 + (c.j + 0.5 - gz / span) ^ 2
	end
	local function around()
		local ix, iz = math.floor(gx / span), math.floor(gz / span)
		local work = {}
		for i = ix - 4, ix + 4 do
			for j = iz - 4, iz + 4 do
				local c = cell(i * span, j * span)
				if not c.model and distance2(c) <= 3.38 ^ 2 then
					table.insert(work, c)
				end
			end
		end
		table.sort(work, function(a, b)
			return distance2(a) < distance2(b)
		end)
		return work
	end
	local queue = around()
	for i, c in ipairs(queue) do
		job.status = "지형 " .. i .. " / " .. #queue
		buildTile(c)
		check(job)
		if i % 4 == 0 then
			task.wait()
			check(job)
		end
	end
	job.status = "관측탑과 경계 표식"
	scenery(t, art, geo, world, job)
	markers(t, art, world)
	local function stream()
		streaming = true
		while job.alive do
			workCost = 0
			local work = around()
			for i = 1, math.min(2, #work) do
				if not job.alive then
					break
				end
				buildTile(work[i])
			end
			if not job.alive then
				return
			end
			for c in pairs(active) do
				if distance2(c) > 3.80 ^ 2 then
					discard(c)
				end
			end
			task.wait(0.04)
		end
	end
	return {
		update = function(x, z)
			gx, gz = x, z
		end,
		stream = stream,
	}
end
return View
