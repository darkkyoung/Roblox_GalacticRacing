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
	for i, p in ipairs(data.v) do
		points[i] = V(table.unpack(p))
	end
	for _, f in ipairs(data.faces) do
		groups[f[4]] = groups[f[4]] or {}
		table.insert(groups[f[4]], f)
	end
	for mat, faces in pairs(groups) do
		group(m, faces, points, col, mat)
	end
	m.Parent = parent
	return m
end
function View.world(t, Art, Course, props, parent)
	local world = Instance.new("Folder")
	world.Name = "OrbitalFoundry"
	world.Parent = parent
	if meshOK then
		View.mesh("Basin", Art.basin(), Art.colors, world)
	else
		local floor = Instance.new("Part")
		paint(floor, Art.colors, "dust")
		floor.Name = "BasinFloor"
		floor.Size = V(1480, 4, 1152)
		floor.CFrame = CFrame.new(0, -14, 0)
		floor.Parent = world
	end
	View.mesh("KilnRibbon", Art.road(t, Course.surface), Art.colors, world)
	for _, v in ipairs(props(t)) do
		local p = Instance.new(if v[10] == "crag" then "WedgePart" else "Part")
		p.Name = v[1]
		paint(p, Art.colors, v[8])
		local cf = CFrame.new(v[2], v[3], v[4]) * CFrame.Angles(0, v[9], 0)
		if v[10] == "tank" then
			p.Shape = Enum.PartType.Cylinder
			p.Size = V(v[6], v[5], v[7])
			p.CFrame = cf * CFrame.Angles(0, 0, math.pi / 2)
		else
			p.Size = V(v[5], v[6], v[7])
			p.CFrame = cf
		end
		p.Parent = world
	end
	local gates = {}
	for i, g in ipairs(t.gates) do
		local pole = Instance.new("Part")
		paint(pole, Art.colors, "metal")
		pole.Transparency = 1
		pole.Position = V(g.x - g.dz * 24, g.y + 8, g.z + g.dx * 24)
		pole.Parent = world
		gates[i] = pole
		local b = Instance.new("BillboardGui")
		b.Adornee = pole
		b.Size = UDim2.fromOffset(100, 30)
		b.MaxDistance = 150
		b.Parent = pole
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.Text = if i == 8 then "FINISH" else string.format("SECTOR  %02d  ›", i)
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.BackgroundColor3 = Color3.fromRGB(22, 37, 42)
		label.TextColor3 = Color3.fromRGB(119, 244, 214)
		label.Parent = b
	end
	return function(course)
		for i, g in ipairs(course.gates) do
			gates[i].Position = V(g.x - g.dz * 24, g.y + 8, g.z + g.dx * 24)
		end
	end
end
return View
