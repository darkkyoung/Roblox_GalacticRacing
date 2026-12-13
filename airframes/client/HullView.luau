-- Isolated from the terrain renderer. Never replace a failed hull with a
-- wedge for every triangle or turn off mesh streaming for the whole course.
local H = {}
local asset = game:GetService("AssetService")
local V = Vector3.new
local available = true
local function paint(p, data, mat)
	p.Name = mat
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Color = Color3.fromRGB(table.unpack(data.colors[mat]))
	local shine = mat == "hot" or mat == "lamp" or mat == "tail"
	p.CastShadow = not shine
	p.Material = if shine
		then Enum.Material.Neon
		elseif mat == "alloy" or mat == "carbon" then Enum.Material.Metal
		else Enum.Material.SmoothPlastic
	if mat == "glass" then
		p.Reflectance = 0.19
	end
end
local function detailed(model, data)
	local materials = {}
	for _, f in ipairs(data.faces) do
		local key = f[4]
		materials[key] = materials[key] or {}
		table.insert(materials[key], f)
	end
	for key, faces in pairs(materials) do
		local mesh = assert(asset:CreateEditableMesh(), "EditableMesh unavailable")
		model.Destroying:Once(function()
			mesh:Destroy()
		end)
		local points, ids = {}, {}
		local lo, hi = V(math.huge, math.huge, math.huge), V(-math.huge, -math.huge, -math.huge)
		for _, f in ipairs(faces) do
			for i = 1, 3 do
				local j = f[i]
				if not points[j] then
					local p = V(table.unpack(data.v[j]))
					points[j] = p
					lo, hi = lo:Min(p), hi:Max(p)
				end
			end
		end
		local mid = (lo + hi) / 2
		for j, p in pairs(points) do
			ids[j] = mesh:AddVertex(p - mid)
		end
		for _, f in ipairs(faces) do
			mesh:AddTriangle(ids[f[1]], ids[f[2]], ids[f[3]])
		end
		local part = asset:CreateMeshPartAsync(Content.fromObject(mesh))
		part.Parent = model
		paint(part, data, key)
		part.CFrame = CFrame.new(mid)
	end
end
local function native(model, data)
	local function part(class, mat)
		local p = Instance.new(class)
		paint(p, data, mat)
		p.Parent = model
		return p
	end
	local function panel(mat, a, b, c, h)
		local ab, ac, bc = b - a, c - a, c - b
		if ab.Magnitude > math.max(ac.Magnitude, bc.Magnitude) then
			a, c = c, a
		elseif ac.Magnitude > bc.Magnitude then
			a, b = b, a
		end
		ab, ac, bc = b - a, c - a, c - b
		local right, back = ac:Cross(ab).Unit, bc.Unit
		local up = back:Cross(right)
		for i, q in ipairs({ b, c }) do
			local length = math.abs((q - a):Dot(back))
			if length > 0.001 then
				local p = part("WedgePart", mat)
				p.Size = V(h, math.abs(ab:Dot(up)), length)
				local sign = if i == 1 then 1 else -1
				p.CFrame = CFrame.fromMatrix((a + q) / 2 - V(0, h * 0.5, 0), right * sign, up, back * sign)
			end
		end
	end
	for _, record in ipairs(data.native) do
		local kind, mat, aa, bb, w, h = table.unpack(record)
		local a, b = V(table.unpack(aa)), V(table.unpack(bb))
		if kind == "Panel" then
			panel(mat, a, b, V(table.unpack(w)), h)
		else
			local mid, d, length = (a + b) / 2, (b - a).Unit, (b - a).Magnitude
			local right = V(d.Z, 0, -d.X).Unit
			local up = d:Cross(right)
			local p = part(if kind == "Wedge" then "WedgePart" else "Part", mat)
			if kind == "Cylinder" then
				p.Shape = Enum.PartType.Cylinder
				p.Size = V(length, h, w)
				p.CFrame = CFrame.fromMatrix(mid, d, up, -right)
			else
				p.Size = V(w, h, length)
				p.CFrame = CFrame.fromMatrix(mid, right, up, d)
				if kind == "Ball" then
					local mesh = Instance.new("SpecialMesh")
					mesh.MeshType = Enum.MeshType.Sphere
					mesh.Parent = p
				end
			end
		end
	end
end
local function blank(name)
	local m = Instance.new("Model")
	m.Name = name
	local p = Instance.new("Part")
	p.Name = "Origin"
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Transparency = 1
	p.Size = V(0.1, 0.1, 0.1)
	p.CFrame = CFrame.new()
	p.Parent = m
	m.PrimaryPart = p
	return m
end
function H.build(id, data)
	local m = blank(id)
	if available then
		local ok, reason = pcall(detailed, m, data)
		if ok then
			return m, "Mesh"
		end
		m:Destroy()
		available = false
		warn("[Airframes] Using native hulls: " .. tostring(reason))
		m = blank(id)
	end
	native(m, data)
	return m, "Native"
end
function H.finish(m, skin, ghost)
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") then
			if ghost then
				p.Transparency = math.max(0.65, p.Transparency)
			elseif p.Name == "gold" then
				if skin == 2 then
					p.Color = Color3.fromRGB(89, 225, 203)
				elseif skin == 3 then
					p.Color = Color3.fromRGB(220, 116, 194)
				end
			end
		end
	end
end
-- Local showroom copies are not pilots. No collisions, wakes, network identity or race slots.
function H.showroom(templates, ids)
	local folder = Instance.new("Folder")
	folder.Name = "GR_Showroom"
	local stands = { { 16000, 11, -25.7, 211, 2.13 }, { 15901, 9, -47, 203, 2.37 }, { 15901, 9, 15, 303, 2.37 } }
	local last = nil
	local function sync(stage, id, skin, clock)
		if stage ~= "Lobby" and stage ~= "Queue" then
			if last then
				folder:ClearAllChildren()
				last = nil
			end
			return
		end
		if not templates[id] then
			return
		end
		local turn = math.floor(clock / 30) % 5
		local key = id .. ":" .. tostring(skin) .. ":" .. turn
		if key == last then
			return
		end
		local pool = {}
		for _, other in ipairs(ids) do
			if not templates[other] then
				return
			end
			if other ~= id then
				table.insert(pool, other)
			end
		end
		last = key
		folder:ClearAllChildren()
		for i, craft in ipairs({ id, pool[turn + 1], pool[(turn + 2) % 5 + 1] }) do
			local stand = stands[i]
			local model = templates[craft]:Clone()
			if i == 1 then
				H.finish(model, skin, false)
			end
			model:ScaleTo(stand[5])
			model:PivotTo(CFrame.new(stand[1], stand[2], stand[3]) * CFrame.Angles(0, math.rad(stand[4]), 0))
			model.Parent = folder
		end
		folder.Parent = workspace
	end
	return {
		sync = sync,
		destroy = function()
			folder:Destroy()
		end,
	}
end
return H
