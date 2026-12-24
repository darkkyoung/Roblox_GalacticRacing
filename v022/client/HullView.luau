-- Isolated from the terrain renderer. Never replace a failed hull with a
-- wedge for every triangle or turn off mesh streaming for the whole course.
local H = {}
local asset = game:GetService("AssetService")
local V = Vector3.new
local available = true
local Film = require(script.Parent.Film)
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
	if mat == "glass" or mat == "rim" then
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
		local points, ids, uv = {}, {}, {}
		local tex = if key == "carbon" or key == "alloy" then Film.get("alloy") else nil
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
			if tex then
				uv[j] = mesh:AddUV(Vector2.new((p.X + p.Y * 0.75) / 3, p.Z / 3))
			end
		end
		for _, f in ipairs(faces) do
			local fid = mesh:AddTriangle(ids[f[1]], ids[f[2]], ids[f[3]])
			if tex then
				mesh:SetFaceUVs(fid, { uv[f[1]], uv[f[2]], uv[f[3]] })
			end
		end
		local part = asset:CreateMeshPartAsync(Content.fromObject(mesh))
		pcall(function()
			part.DoubleSided = true
		end)
		if tex then
			pcall(function()
				part.TextureContent = tex
			end)
		end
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
		local inward = ac:Cross(ab).Unit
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
				p.CFrame = CFrame.fromMatrix((a + q) / 2 + inward * (h * 0.5), right * sign, up, back * sign)
				if (mat == "enamel" or mat == "ceramic") and length * math.abs(ab:Dot(up)) > 1.35 then
					Film.surface(
						p,
						"alloy",
						if inward:Dot(right) * sign > 0 then Enum.NormalId.Left else Enum.NormalId.Right,
						5,
						0.86
					)
				end
			end
		end
	end
	local covered = {}
	for _, record in ipairs(data.native) do
		for i = record[7], record[8] do
			covered[i] = true
		end
	end
	for i, face in ipairs(data.faces) do
		if not covered[i] then
			local function v(j)
				return V(table.unpack(data.v[face[j]]))
			end
			panel(face[4], v(1), v(2), v(3), 0.025)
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
				if (mat == "carbon" or mat == "alloy") and length > 0.75 then
					Film.surface(p, "alloy", Enum.NormalId.Top, 2.4, 0.51)
				end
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
function H.distant(id, data)
	local model = blank(id)
	native(model, data)
	return model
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
return H
