-- No collision or position queries on the rendered road. All pilots use the same cubic sheet.
local W = {}
local V = Vector3.new
local service = game:GetService("AssetService")
function W.build(t, kit, root, alive, progress, forceParts)
	local pal = kit.palette(t.id)
	local work = 0
	local palette = {}
	for c, col in pairs(pal) do
		palette[c] = Color3.fromRGB(math.floor(col / 65536), math.floor(col / 256) % 256, col % 256)
	end
	local function tickBuild()
		work += 1
		if work % 135 == 0 then
			progress(work)
			task.wait()
			assert(alive(), "route closed")
		end
	end
	local function paint(p, c)
		p.Name = c
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = c == "sill" or c == "steel" or c == "glow" or c == "rock"
		p.Color = palette[c]
		p.Material = if c == "glow"
				or c == "lamp"
				or c == "sign"
			then Enum.Material.Neon
			elseif c == "steel" then Enum.Material.Metal
			else Enum.Material.SmoothPlastic
		p.CastShadow = c == "steel" or c == "sill" or c == "rock" or c == "crown"
	end
	local function part(c, frame, size, kind)
		tickBuild()
		local p = Instance.new(kind or "Part")
		paint(p, c)
		p.Size = size
		p.CFrame = frame
		p.Parent = root
	end
	local faces, boxes = {}, {}
	kit.build(t, function(c, a, b, d, e, tag)
		table.insert(faces, { c, V(table.unpack(a)), V(table.unpack(b)), V(table.unpack(d)), V(table.unpack(e)), tag })
	end, function(...)
		table.insert(boxes, { ... })
	end)
	local layer = Instance.new("Folder")
	layer.Name = "Road"
	layer.Parent = root
	local function meshes()
		local groups = {}
		for _, f in ipairs(faces) do
			local v = f[2]
			local k = f[1] .. ":" .. math.floor(v.X / 1350) .. ":" .. math.floor(v.Z / 1350)
			groups[k] = groups[k] or {}
			table.insert(groups[k], f)
		end
		local n = 0
		for _, group in pairs(groups) do
			assert(alive(), "route closed")
			local lo, hi = V(math.huge, math.huge, math.huge), V(-math.huge, -math.huge, -math.huge)
			for _, f in ipairs(group) do
				for j = 2, 5 do
					lo = lo:Min(f[j])
					hi = hi:Max(f[j])
				end
			end
			local mesh = assert(service:CreateEditableMesh(), "mesh budget")
			layer.Destroying:Once(function()
				mesh:Destroy()
			end)
			local mid = (hi + lo) / 2
			-- Share seam vertices within each material. Preserve flat shading for rocks.
			local shared = {}
			local function vertex(v, tag)
				if tag == "cliff" or tag == "lid" then
					return mesh:AddVertex(v - mid)
				end
				local id = shared[v]
				if not id then
					id = mesh:AddVertex(v - mid)
					shared[v] = id
				end
				return id
			end
			for _, f in ipairs(group) do
				local a, b, c = vertex(f[2], f[6]), vertex(f[3], f[6]), vertex(f[4], f[6])
				local function tri(x, y, z)
					if f[6] == "cliff" or f[6] == "lid" then
						mesh:AddTriangle(x, y, z)
					else
						mesh:AddTriangle(z, y, x)
					end
					if f[6] == "arrow" or f[6] == "wall" or f[6] == "rail" then
						mesh:AddTriangle(x, y, z)
					end
				end
				tri(a, b, c)
				if f[4] ~= f[5] then
					tri(a, c, vertex(f[5], f[6]))
				end
			end
			local p = service:CreateMeshPartAsync(Content.fromObject(mesh))
			if not alive() then
				p:Destroy()
				error("route closed")
			end
			paint(p, group[1][1])
			p.CFrame = CFrame.new(mid)
			p.Parent = layer
			n += 1
			if n % 8 == 0 then
				progress(n)
				task.wait()
			end
		end
	end
	local function triangle(c, a, b, d)
		local ab, ac, bc = b - a, d - a, d - b
		if ab.Magnitude > math.max(ac.Magnitude, bc.Magnitude) then
			a, d = d, a
		elseif ac.Magnitude > bc.Magnitude then
			a, b = b, a
		end
		ab, ac, bc = b - a, d - a, d - b
		local right, back = ac:Cross(ab).Unit, bc.Unit
		local up = back:Cross(right)
		for i, q in ipairs({ b, d }) do
			local base = math.abs((q - a):Dot(back))
			if base > 0.005 then
				local sign = if i == 1 then 1 else -1
				part(
					c,
					CFrame.fromMatrix((a + q) / 2 - V(0, 0.2, 0), right * sign, up, back * sign),
					V(0.4, math.abs(ab:Dot(up)), base),
					"WedgePart"
				)
			end
		end
	end
	local success, reason = false, "manual"
	if not forceParts then
		success, reason = pcall(meshes)
	end
	if not success then
		layer:Destroy()
		if not alive() then
			return
		end
		warn("[Apex] Native road", reason)
		local cliff = 0
		for index, f in ipairs(faces) do
			local c, a, b, d, e, tag = table.unpack(f)
			if tag == "floor" then
				triangle(c, a, b, d)
				triangle(c, a, d, e)
			elseif tag == "cliff" then
				-- One pillar per face is expensive; retain silhouettes with a single spire per ring.
				if cliff % 6 == 0 then
					local center
					-- A ring is followed by its matching lid carrying the exact top centre.
					center = faces[index + 1][4]
					local r = math.max(14, math.sqrt((b.X - center.X) ^ 2 + (b.Z - center.Z) ^ 2))
					part(
						c,
						CFrame.new(center.X, (a.Y + b.Y) * 0.5, center.Z),
						V(r * 1.25, math.max(1, b.Y - a.Y), r * 1.25)
					)
				end
				cliff += 1
			elseif tag == "arrow" then
				part(c, CFrame.lookAt((a + b + d + e) / 4, (b + d) / 2), V(1, 1.6, 5))
			elseif tag == "wall" or tag == "rail" or tag == "curb" then
				local u, v = (a + e) / 2, (b + d) / 2
				local tall = tag == "rail" or tag == "wall"
				local w = if tall then 0.46 else 1.7
				part(
					c,
					CFrame.lookAt((u + v) / 2, v),
					V(w, if tall then (e - a).Magnitude else 0.16, (v - u).Magnitude + 0.14)
				)
			end
		end
	end
	for _, v in ipairs(boxes) do
		local c, x, y, z, w, h, d, a, b = table.unpack(v)
		if w > 2048 then
			for i = -1, 1 do
				for j = -1, 1 do
					part(c, CFrame.new(x + i * w / 3, y, z + j * d / 3), V(w / 3, h, d / 3))
				end
			end
		else
			part(c, CFrame.new(x, y, z) * CFrame.Angles(0, a, 0) * CFrame.Angles(0, 0, b), V(w, h, d))
		end
	end
	return if success then "Mesh" else "Native"
end
return W
