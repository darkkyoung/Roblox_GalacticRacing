local asset = game:GetService("AssetService")
local V = Vector3.new
local View = {}
local meshOK = true
local function paint(p, col, mat)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Color = Color3.fromRGB(table.unpack(col[mat]))
	p.Material = if mat == "lamp"
		then Enum.Material.Neon
		elseif mat == "metal" or mat == "gold" then Enum.Material.Metal
		else Enum.Material.SmoothPlastic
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
local function group(parent, faces, verts, col, mat)
	if meshOK then
		local em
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
			local p = asset:CreateMeshPartAsync(Content.fromObject(em))
			paint(p, col, mat)
			p.Name = mat
			p.CFrame = CFrame.new(mid)
			p.Parent = parent
			parent.Destroying:Once(function()
				em:Destroy()
			end)
		end)
		if ok then
			return
		end
		if em then
			em:Destroy()
		end
		meshOK = false
		warn("[GR] Local mesh unavailable; using authored triangles: " .. tostring(err))
	end
	for _, f in ipairs(faces) do
		wedge(verts[f[1]], verts[f[2]], verts[f[3]], parent, col, mat)
	end
end
function View.mesh(name, data, col, parent)
	local m = Instance.new("Model")
	m.Name = name
	local root = Instance.new("Part")
	root.Name = "Origin"
	root.Size = V(0.1, 0.1, 0.1)
	root.Transparency = 1
	paint(root, col, "metal")
	root.Parent = m
	m.PrimaryPart = root
	local groups, points = {}, {}
	for _, f in ipairs(data.faces) do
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
		group(m, faces, points, col, mat)
	end
	m.Parent = parent
	return m
end
-- Spatial batches stay under MeshPart size limits; higher resolution terrain follows the observer.
function View.world(t, Art, Course, parent, insertVisual)
	local world = Instance.new("Folder")
	world.Name = t.venue.theme
	world.Parent = parent
	local grid = Art.paintGrid(t)
	local tiles = {}
	local dx, dz = Course.extentX, Course.extentZ
	local span = 384
	local function land(ix, iz, sub)
		return View.mesh(
			"Ground_" .. ix .. "_" .. iz,
			Art.field(Course.surface, grid, ix * span - dx, iz * span - dz, sub, sub, span / sub),
			Art.colors,
			world
		)
	end
	local function batch(name, data, fallback)
		local chunks = {}
		-- Each authored prism is twelve faces in GLB, but one native Part in no-mesh mode.
		local skips = {}
		if not meshOK and data.strokes then
			for _, stroke in ipairs(data.strokes) do
				local a, b = V(table.unpack(stroke.a)), V(table.unpack(stroke.b))
				local direction = (b - a).Unit
				local h = math.sqrt(direction.X ^ 2 + direction.Z ^ 2)
				local right = if h > 0.001 then V(direction.Z / h, 0, -direction.X / h) else V(1, 0, 0)
				local p = Instance.new("Part")
				p.Name = name
				p.Size = V(stroke.width, stroke.depth, (b - a).Magnitude)
				p.CFrame = CFrame.fromMatrix((a + b) / 2, right, direction:Cross(right), direction)
				paint(p, Art.colors, stroke.material)
				p.Parent = world
				for f = stroke.first, stroke.first + 11 do
					skips[f] = true
				end
			end
		end
		for index, f in ipairs(data.faces) do
			if skips[index] then
				continue
			end
			local v = data.v[f[1]]
			local key = math.floor(v[1] / 640) * 100 + math.floor(v[3] / 640)
			local c = chunks[key]
			if not c then
				c = { v = data.v, faces = {} }
				chunks[key] = c
			end
			table.insert(c.faces, f)
		end
		for key, c in pairs(chunks) do
			View.mesh(name .. key, c, Art.colors, world)
			if not meshOK and fallback then
				task.wait()
			end
		end
	end
	for ix = 0, 14 do
		tiles[ix] = {}
		for iz = 0, 10 do
			tiles[ix][iz] = { model = land(ix, iz, 1), lod = 1 }
		end
	end
	if meshOK then
		batch("Mesa", Art.outcrop(t, Course.surface), true)
		batch("SolarWorks", Art.landmarks(t, Course.surface), true)
		batch("Guide", Art.beacons(t, Course.surface), true)
	else
		-- Lightweight native substitutes: solid octagonal obstacles stay in exactly the same footprint.
		local function primitive(name, pos, size, mat, cf, kind)
			local p = Instance.new("Part")
			paint(p, Art.colors, mat)
			p.Name = name
			p.Size = size
			p.CFrame = cf or CFrame.new(pos)
			if kind then
				p.Shape = kind
			end
			p.Parent = world
			-- Fallback primitives can differ from authoring meshes. Index their actual world bounds.
			if insertVisual then
				local h = size * 0.5
				local r, u, b = p.CFrame.RightVector, p.CFrame.UpVector, p.CFrame.LookVector
				local function extent(i)
					return math.abs(r[i]) * h.X + math.abs(u[i]) * h.Y + math.abs(b[i]) * h.Z
				end
				local c = p.Position
				local x, y, z = extent("X"), extent("Y"), extent("Z")
				insertVisual({ c.X - x, c.Y - y, c.Z - z, c.X + x, c.Y + y, c.Z + z })
			end
			return p
		end
		if t.venue.theme ~= "Copper" then
			batch("District", Art.outcrop(t, Course.surface, true), true)
		else
			for _, v in ipairs(t.rocks) do
				local y = Course.surface(v.x, v.z)
				-- Triangulated low profile uses the actual collision ring, rather than a bounding box.
				local m = { v = {}, faces = {} }
				for _, k in ipairs({ 0, 1 }) do
					for _, a in ipairs(v.ring) do
						table.insert(
							m.v,
							{ v.x + (a.x - v.x) * (1 - k * 0.17), y - 3 + k * v.h, v.z + (a.z - v.z) * (1 - k * 0.17) }
						)
					end
				end
				for j = 1, 8 do
					local n = j % 8 + 1
					table.insert(m.faces, { j, j + 8, n + 8, "copper" })
					table.insert(m.faces, { j, n + 8, n, "oxide" })
				end
				for j = 2, 7 do
					table.insert(m.faces, { 9, 9 + j, 8 + j, "clay" })
				end
				View.mesh("Butte", m, Art.colors, world)
			end
		end
		if t.venue.theme == "Copper" then
			for _, q in ipairs({ { 500, -350 }, { 740, -120 }, { 945, 110 } }) do
				local x, z = q[1], q[2]
				local y = Course.surface(x, z)
				primitive("Solar mast", V(x, y + 45, z), V(11, 100, 11), "metal")
				primitive(
					"Tilted collector",
					nil,
					V(5, 131, 131),
					"blue",
					CFrame.new(x, y + 118, z) * CFrame.Angles(0, 0.5, 0.8),
					Enum.PartType.Cylinder
				)
			end
		end
		for _, e in ipairs(t.sectors) do
			local start = e.main.rows[1]
			for _, side in ipairs({ -1, 1 }) do
				local x, z = start.x - start.dz * side * 130, start.z + start.dx * side * 130
				local y = Course.surface(x, z)
				primitive("Sector mast", V(x, y + 18, z), V(7, 36, 7), "metal")
				primitive("Sector signal", V(x, y + 37, z), V(9, 3, 9), if e.cut then "gold" else "lamp")
			end
		end
		for _, lane in ipairs(t.mapPaths) do
			for j = 3, #lane.rows - 1, 5 do
				local v = lane.rows[j]
				local side = if j % 2 == 0 then -1 else 1
				local x, z = v.x - v.dz * side * lane.width * 0.72, v.z + v.dx * side * lane.width * 0.72
				local pos = V(x, Course.surface(x, z) + 0.5, z)
				primitive(
					"Inlay",
					nil,
					V(1.3, 0.22, 4.8),
					if lane.cut then "gold" else "ceramic",
					CFrame.lookAt(pos, pos + V(v.dx, 0, v.dz))
				)
			end
			for j = 2, #lane.rows, 3 do
				local v = lane.rows[j]
				for _, side in ipairs({ -1, 1 }) do
					local x, z = v.x - v.dz * side * lane.width, v.z + v.dx * side * lane.width
					local y = Course.surface(x, z)
					primitive("Guide", V(x, y + 5, z), V(2, 12, 2), "metal")
					primitive("Tip", V(x, y + 12, z), V(3.8, 2.4, 3.8), if lane.cut then "gold" else "lamp")
				end
			end
		end
	end
	if not meshOK then
		batch("Landmark", Art.signature(t, Course.surface), true)
	end
	if meshOK then
		batch("EdgeInlay", Art.parallax(t, Course.surface), true)
	end
	local running = true
	local gx, gz = t.sections[1].x, t.sections[1].z
	task.spawn(function()
		while running do
			local cx, cz = math.floor((gx + dx) / span), math.floor((gz + dz) / span)
			local work = {}
			for ix = 0, 14 do
				for iz = 0, 10 do
					local tile = tiles[ix][iz]
					local dist = math.max(math.abs(cx - ix), math.abs(cz - iz))
					local lod = if dist <= 1 then 8 elseif dist <= 2 then 4 elseif dist <= 4 then 2 else 1
					if tile.lod ~= lod then
						table.insert(work, { ix, iz, lod, dist })
					end
				end
			end
			table.sort(work, function(a, b)
				return a[4] < b[4]
			end)
			for i = 1, math.min(5, #work) do
				if not running then
					break
				end
				local v = work[i]
				local tile = tiles[v[1]][v[2]]
				local old = tile.model
				tile.model = land(v[1], v[2], v[3])
				tile.lod = v[3]
				old:Destroy()
			end
			task.wait(0.05)
		end
		world:Destroy()
	end)
	return function(x, z)
		gx, gz = x, z
	end, function()
		running = false
		world.Parent = nil
	end
end
return View
