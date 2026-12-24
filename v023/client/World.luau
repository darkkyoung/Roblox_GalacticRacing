-- No collision or position queries on the rendered road. All pilots use the same cubic sheet.
local W = {}
local Film = require(script.Parent.Film)
local Strata = require(script.Parent.Strata)
local channels = {
	rock = "stone",
	clay = "stone",
	crown = "stone",
	oxide = "stone",
	shale = "stone",
	panel = "alloy",
	hull = "alloy",
	steel = "alloy",
	tarmac = "road",
	asphalt = "road",
	salt = "sand",
	field = "sand",
	path = "sand",
	sand = "sand",
	dust = "sand",
	duneLight = "sand",
	duneDark = "sand",
}
-- Only attach extra texture instances near the driver. Share the four source images.
local function materials(b, enabled, pool)
	if not b.surfaces or b.detailed == enabled then
		return
	end
	b.detailed = enabled
	for _, v in ipairs(b.surfaces) do
		if enabled and Film.get(v[2]) then
			local t = table.remove(pool)
			if t then
				t.ColorMapContent = Film.get(v[2])
				t.Face = v[3]
				t.StudsPerTileU = v[4]
				t.StudsPerTileV = v[4]
				t.Transparency = v[5]
				t.Parent = v[1]
				v.texture = t
			else
				v.texture = Film.surface(table.unpack(v))
			end
		elseif v.texture then
			v.texture.Parent = nil
			table.insert(pool, v.texture)
			v.texture = nil
		end
	end
end
local V = Vector3.new
local service = game:GetService("AssetService")
-- Stream small fallback parts in local cells. The visibility threshold exceeds
-- the fog distance plus the cell radius and a full update interval. The global
-- terrain and large landmarks stay loaded. Physics uses Circuit at all distances.
local views = {}
local cell = 160
local stages = {}
local function machine(t, o, parts, age, kit, palette)
	for _, entry in ipairs(parts) do
		local v = entry.v
		if entry.once then
			continue
		end
		local c, x, y, z, a, b, alpha = kit.pose(t, o, v, age)
		local part = entry.part
		if v[9] ~= "light" or entry.initial == nil then
			part.CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, a, 0) * CFrame.Angles(0, 0, b)
		end
		entry.initial = true
		if c ~= entry.color then
			part.Color = palette[c]
			entry.color = c
		end
		if alpha ~= entry.alpha then
			part.Transparency = alpha
			entry.alpha = alpha
		end
		if v[9] == "fixed" then
			entry.once = true
		end
	end
end
function W.focus(root, x, z, age)
	local stage = stages[root]
	if stage and age then
		for _, v in ipairs(stage.rigs) do
			local p = v.o.p
			local range = (p.x - x) ^ 2 + (p.z - z) ^ 2
			if range < 840 ^ 2 and (range < 310 ^ 2 or math.abs(age - v.age) > 0.05) then
				machine(stage.t, v.o, v.parts, age, stage.kit, stage.palette)
				v.age = age
			end
		end
	end
	local view = views[root]
	if not view then
		return 0, 0
	end
	local total = #view.cells
	-- Skip small updates. The hysteresis exceeds both the step and a frame at peak speed.
	if (x - view.x) ^ 2 + (z - view.z) ^ 2 < 34 ^ 2 then
		return view.hidden, total
	end
	view.x, view.z = x, z
	for _, b in ipairs(view.cells) do
		local r2 = (x - b.x) ^ 2 + (z - b.z) ^ 2
		if r2 < 390 ^ 2 then
			materials(b, true, view.pool)
		elseif r2 > 475 ^ 2 then
			materials(b, false, view.pool)
		end
		if b.visible and r2 > 980 ^ 2 then
			b.visible = false
			view.hidden += 1
			b.group.Parent = nil
		elseif not b.visible and r2 < 900 ^ 2 then
			b.visible = true
			view.hidden -= 1
			b.group.Parent = root
		end
	end
	return view.hidden, total
end
function W.build(t, kit, root, alive, progress, forceParts)
	local cells, lookup, byGroup = {}, {}, {}
	local function trim(position)
		local x, z = math.floor(position.X / cell), math.floor(position.Z / cell)
		local key = x .. ":" .. z
		local group = lookup[key]
		if not group then
			group = Instance.new("Folder")
			group.Name = "Detail_" .. key
			group.Parent = root
			lookup[key] = group
			table.insert(cells, { group = group, x = (x + 0.5) * cell, z = (z + 0.5) * cell, visible = true })
			byGroup[group] = cells[#cells]
		end
		return group
	end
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
	local function decorate(part, key, face, scale, opacity)
		if not key then
			return
		end
		local b = byGroup[part.Parent]
		if not b then
			return
		end
		b.surfaces = b.surfaces or {}
		table.insert(b.surfaces, { part, key, face, scale, opacity })
	end
	local function paint(p, c)
		p.Name = c
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = c == "sill"
			or c == "steel"
			or c == "glow"
			or c == "rock"
			or c == "shale"
			or c == "panel"
			or c == "hull"
		p.Color = palette[c]
		p.Material = if c == "glow"
				or c == "lamp"
				or c == "hazard"
				or c == "boost"
				or c == "energy"
			then Enum.Material.Neon
			elseif t.id == 4 and (c == "rock" or c == "crown" or c == "oxide") then Enum.Material.Sandstone
			elseif t.id == 4 and (c == "salt" or c == "chalk" or c == "saltVein") then Enum.Material.Limestone
			elseif t.id == 4 and (c == "sand" or c == "duneLight" or c == "duneDark") then Enum.Material.Sand
			elseif t.id == 4 and (c == "tarmac" or c == "asphalt" or c == "seam") then Enum.Material.Asphalt
			elseif t.id == 4 and c == "glass" then Enum.Material.SmoothPlastic
			elseif c == "path" or c == "field" or c == "dust" or c == "ridge" then (if t.id == 1
					or t.id == 4
				then Enum.Material.Sand
				elseif t.id == 3 then Enum.Material.Snow
				else Enum.Material.Concrete)
			elseif c == "shale" or c == "clay" or c == "rock" then Enum.Material.Slate
			elseif c == "steel" or c == "hull" or c == "panel" or c == "copper" then Enum.Material.Metal
			else Enum.Material.SmoothPlastic
		p.CastShadow = c == "steel"
			or c == "sill"
			or c == "rock"
			or c == "crown"
			or c == "panel"
			or c == "hull"
			or c == "shale"
			or c == "slit"
	end
	local native = false
	local function part(c, frame, size, kind, decorative)
		tickBuild()
		local p = Instance.new(kind or "Part")
		paint(p, c)
		p.Size = size
		p.CFrame = frame
		p.Parent = if decorative or (native and math.max(size.X, size.Z) < 190 and (t.id == 4 or c ~= "field"))
			then trim(frame.Position)
			else root
		return p
	end
	local faces, boxes = {}, {}
	kit.build(t, function(c, a, b, d, e, tag)
		if c == "water" then
			return
		end
		table.insert(faces, { c, V(table.unpack(a)), V(table.unpack(b)), V(table.unpack(d)), V(table.unpack(e)), tag })
	end, function(...)
		table.insert(boxes, { ... })
	end)
	local layer = Instance.new("Folder")
	layer.Name = "Road"
	layer.Parent = root
	local function baked(v)
		return t.id == 4 and v[1] ~= "board" and math.max(v[5], v[6], v[7]) <= 190
	end
	-- Small tileable albedo maps are shared across all cells. Mesh and image budgets are independent.
	local function meshes()
		local surfaces = {}
		for c, key in pairs(channels) do
			surfaces[c] = Film.get(key)
		end
		local groups = {}
		local function append(k, f)
			groups[k] = groups[k] or {}
			table.insert(groups[k], f)
		end
		for _, f in ipairs(faces) do
			local v = f[2]
			local k = f[1] .. ":" .. math.floor(v.X / 1350) .. ":" .. math.floor(v.Z / 1350)
			append(k, f)
		end
		-- Static art batches. Neither moving hazards nor the collision
		-- authorities are included. Native fallback retains every original box.
		-- Use smaller spatial cells for architecture than for the road.
		for _, v in ipairs(boxes) do
			if not baked(v) then
				continue
			end
			local c, x, y, z, w, h, d, a, b = table.unpack(v)
			local ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b), math.sin(b)
			local vertices = {}
			for _, i in ipairs({ -1, 1 }) do
				for _, j in ipairs({ -1, 1 }) do
					for _, k in ipairs({ -1, 1 }) do
						local u, vv, zz = i * w / 2, j * h / 2, k * d / 2
						local xx, yy = u * cb - vv * sb, u * sb + vv * cb
						table.insert(vertices, V(x + xx * ca + zz * sa, y + yy, z - xx * sa + zz * ca))
					end
				end
			end
			local key = "box:" .. c .. ":" .. math.floor(x / 360) .. ":" .. math.floor(z / 360)
			for _, f in ipairs({
				{ 1, 2, 4, 3 },
				{ 5, 7, 8, 6 },
				{ 1, 5, 6, 2 },
				{ 3, 4, 8, 7 },
				{ 1, 3, 7, 5 },
				{
					2,
					6,
					8,
					4,
				},
			}) do
				append(key, { c, vertices[f[1]], vertices[f[2]], vertices[f[3]], vertices[f[4]], "structure" })
			end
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
			local mat = group[1][1]
			local tex = surfaces[mat]
			local map = channels[mat]
			local uv = {}
			local function add(v)
				local id = mesh:AddVertex(v - mid)
				if tex then
					uv[id] = mesh:AddUV(
						if map == "stone"
							then Vector2.new((v.X + 0.7 * v.Z) / 56, -v.Y / 52)
							elseif map == "alloy" then Vector2.new(
								(v.X + v.Y * 0.63) / 12,
								(v.Z - v.Y * 0.57) / 12
							)
							else Vector2.new(v.X / 22, v.Z / 22)
					)
				end
				return id
			end
			local function face(a, b, c)
				local fid = mesh:AddTriangle(a, b, c)
				if tex then
					mesh:SetFaceUVs(fid, { uv[a], uv[b], uv[c] })
				end
			end
			local function vertex(v, tag)
				if tag == "cliff" or tag == "lid" or tag == "structure" then
					return add(v)
				end
				local id = shared[v]
				if not id then
					id = add(v)
					shared[v] = id
				end
				return id
			end
			for _, f in ipairs(group) do
				local a, b, c = vertex(f[2], f[6]), vertex(f[3], f[6]), vertex(f[4], f[6])
				local function tri(x, y, z)
					if f[6] == "cliff" or f[6] == "lid" or f[6] == "structure" then
						face(x, y, z)
					else
						face(z, y, x)
					end
					if f[6] == "shell" or f[6] == "arrow" or f[6] == "wall" or f[6] == "rail" then
						face(x, y, z)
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
			if tex then
				pcall(function()
					if
						map ~= "road"
						and Strata.apply(
							p,
							map,
							palette[mat]:Lerp(Color3.fromRGB(255, 255, 255), if mat == "shale" then 0.18 else 0.65)
						)
					then
						p.Color = Color3.fromRGB(255, 255, 255)
						return
					end
					p.TextureContent = tex
					local shade = if map == "stone"
						then 0.44
						elseif map == "sand" then 0.49
						elseif map == "road" then 0.69
						else 0.39
					p.Color = palette[mat]:Lerp(Color3.fromRGB(255, 244, 228), shade)
				end)
			end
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
		if ac:Cross(ab).Magnitude < 1e-6 then
			return
		end
		local right, back = ac:Cross(ab).Unit, bc.Unit
		local normal = if right.Y < 0 then -right else right
		local up = back:Cross(right)
		for i, q in ipairs({ b, d }) do
			local base = math.abs((q - a):Dot(back))
			if base > 0.005 then
				local sign = if i == 1 then 1 else -1
				local piece = part(
					c,
					CFrame.fromMatrix((a + q) * 0.5 - normal * 0.12, right * sign, up, back * sign),
					V(0.24, math.abs(ab:Dot(up)), base),
					"WedgePart"
				)
				decorate(
					piece,
					channels[c],
					if normal:Dot(right) * sign > 0 then Enum.NormalId.Right else Enum.NormalId.Left,
					18,
					if c == "salt" then 0.83 else 0.56
				)
			end
		end
	end
	local success, reason = false, "manual"
	if not forceParts then
		success, reason = pcall(meshes)
	end
	if not success then
		native = true
		layer:Destroy()
		if not alive() then
			return
		end
		warn("[OVERDRIVE] Native road", reason)
		-- The fallback keeps the floor triangles precise. Outer terrain has
		-- a cheaper profile of three overlapping, oriented shoulders per side.
		local function slab(c, a, b, d, e, depth, padding, decorative)
			local span = b + d - a - e
			local across = e + d - a - b
			local axis = span:Cross(across)
			if axis.Magnitude < 0.00001 then
				return
			end
			local along = span.Unit
			local right = axis.Unit:Cross(along)
			local length = math.max((b - a).Magnitude, (d - e).Magnitude)
			local width = math.abs(right:Dot(across)) * 0.5
			local pos = (a + b + d + e) * 0.25
			-- Local X and Z run across and along the road respectively.
			local up = along:Cross(right)
			if up.Y < 0 then
				up = -up
				right = -right
			end
			local piece = part(
				c,
				CFrame.fromMatrix(pos - up * (depth * 0.5 + 0.13), right, up, along),
				V(width + padding, depth, length + padding),
				nil,
				decorative
			)
			if width > 4 then
				decorate(piece, channels[c], Enum.NormalId.Top, if channels[c] == "alloy" then 14 else 38, 0.36)
			end
		end
		local cliff = 0
		for index, f in ipairs(faces) do
			local c, a, b, d, e, tag = table.unpack(f)
			if c == "saltVein" then
				continue
			end
			if tag == "dune" then
				slab(c, a, b, d, e, 100, 108, true)
			elseif tag == "shell" then
				slab(c, a, b, d, e, 2, 0.45, false)
			elseif tag == "floor" or tag == "bypass" then
				triangle(c, a, b, d)
				triangle(c, a, d, e)
			elseif tag == "strata" and c == "crown" then
				slab(c, a, b, d, e, 0.66, 0.18, true)
			elseif tag == "bank" then
				local last = faces[index + 2]
				if (e - last[2]).Magnitude < (a - last[5]).Magnitude then
					slab(c, a, b, last[4], last[5], 4, 1.6, false)
				else
					slab(c, last[2], last[3], d, e, 4, 1.6, false)
				end
			elseif tag == "bluff" then
				local last = faces[index + 1]
				if (e - last[2]).Magnitude < (a - last[5]).Magnitude then
					slab(c, a, b, last[4], last[5], 11, 7, false)
				else
					slab(c, last[2], last[3], d, e, 11, 7, false)
				end
			elseif tag == "skirt" then
				slab(c, a, b, d, e, 14, 6, false)
			elseif tag == "liner" or tag == "haunch" or tag == "canopy" then
				slab(c, a, b, d, e, 2, 1.7, false)
			elseif tag == "cliff" then
				-- One pillar per face is expensive; retain silhouettes with a single spire per ring.
				if cliff % 6 == 0 then
					local center
					-- A ring is followed by its matching lid carrying the exact top centre.
					center = faces[index + 1][4]
					local r = math.max(14, math.sqrt((b.X - center.X) ^ 2 + (b.Z - center.Z) ^ 2))
					if t.id == 4 then
						local rock = part(
							c,
							CFrame.new(center.X, (a.Y + b.Y) * 0.5, center.Z) * CFrame.Angles(0, 0, math.pi / 2),
							V(math.max(1, b.Y - a.Y), r * 1.65, r * 1.65),
							nil,
							true
						)
						rock.Shape = Enum.PartType.Cylinder
					else
						part(
							c,
							CFrame.new(center.X, (a.Y + b.Y) * 0.5, center.Z),
							V(r * 1.25, math.max(1, b.Y - a.Y), r * 1.25)
						)
					end
				end
				cliff += 1
			elseif tag == "mark" or tag == "glyph" or tag == "trim" then
				-- A lit rectangular stroke on the local banked plane.
				if tag == "glyph" then
					a, b, d, e = b, d, e, a
				end
				local back = (a + e - b - d).Unit
				local across = (e - a + d - b) * 0.5
				local up = back:Cross(across).Unit
				local width = math.max(0.1, math.abs(back:Cross(up):Dot(across)))
				part(
					c,
					CFrame.lookAt((a + b + d + e) / 4, (b + d) / 2, up),
					V(width, 0.11, (a + e - b - d).Magnitude / 2 + 0.08),
					nil,
					true
				)
			elseif tag == "arrow" then
				part(c, CFrame.lookAt((a + b + d + e) / 4, (b + d) / 2), V(1, 1.6, 5), nil, true)
			elseif tag == "wall" or tag == "rail" or tag == "curb" then
				local u, v = (a + e) / 2, (b + d) / 2
				local tall = tag == "rail" or tag == "wall"
				local w = if tall then 0.46 else 1.7
				part(
					c,
					CFrame.lookAt((u + v) / 2, v),
					V(w, if tall then (e - a).Magnitude else 0.16, (v - u).Magnitude + 0.14),
					nil,
					tag ~= "wall"
				)
			end
		end
	end
	if not success then
		-- Three primitive cylinders preserve the same post silhouette, warning stripe and beacon.
		for _, post in ipairs(t.posts) do
			local p = t.sample(post.d)
			local at = V(p.x - p.dz * post.side, t.height(post.d, post.side), p.z + p.dx * post.side)
			local function column(c, h, r, y)
				local barrel = part(
					c,
					CFrame.new(at + V(0, y, 0)) * CFrame.Angles(0, 0, math.pi / 2),
					V(h, r * 2, r * 2),
					nil,
					c == "sign" or c == "hazard"
				)
				barrel.Shape = Enum.PartType.Cylinder
			end
			column(
				if t.zone(post.d) == "Plain" or t.zone(post.d) == "Rift" then "shale" else "sill",
				post.height + 3,
				post.radius,
				(post.height - 3) / 2
			)
			column("hazard", 1.6, post.radius + 0.14, 3.6)
			column("sign", 1.15, post.radius + 0.1, post.height - 0.725)
		end
	end
	local gate = 0
	for _, v in ipairs(boxes) do
		if success and baked(v) then
			continue
		end
		local c, x, y, z, w, h, d, a, b = table.unpack(v)
		if w > 2048 then
			for i = -1, 1 do
				for j = -1, 1 do
					part(c, CFrame.new(x + i * w / 3, y, z + j * d / 3), V(w / 3, h, d / 3))
				end
			end
		else
			local item = part(c, CFrame.new(x, y, z) * CFrame.Angles(0, a, 0) * CFrame.Angles(0, 0, b), V(w, h, d))
			if channels[c] == "alloy" and w * h > 95 and h > 3 then
				for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
					decorate(item, "alloy", face, 13, 0.5)
				end
			end
			if c == "board" then
				gate += 1
				local face = Instance.new("SurfaceGui")
				face.Face = Enum.NormalId.Back
				face.CanvasSize = Vector2.new(790, 96)
				face.LightInfluence = 0.08
				face.MaxDistance = 390
				face.Parent = item
				local title = Instance.new("TextLabel")
				title.Size = UDim2.fromScale(1, 1)
				title.BackgroundTransparency = 1
				title.TextColor3 = Color3.fromRGB(255, 222, 165)
				title.Font = Enum.Font.GothamBold
				title.TextScaled = true
				title.Text = ({ "01    /    MIRROR FORD", "02    /    DEEP SHAFT", "03    /    SUNSET LEAP" })[gate]
				title.Parent = face
			end
		end
	end
	-- The entire crossing uses one plane. Its top is exactly on the driving surface.
	local ford = t.sample(1500)
	local center = V(ford.x, ford.y, ford.z)
	local sheet =
		part("water", CFrame.lookAt(center - V(0, 0.04, 0), center + V(ford.dx, -0.04, ford.dz)), V(94, 0.08, 360))
	sheet.Material = Enum.Material.SmoothPlastic
	sheet.Transparency = 0.52
	sheet.Reflectance = 0.14
	sheet.CastShadow = false
	local bed = part("shale", sheet.CFrame * CFrame.new(0, -10, 0), V(98, 1, 362))
	bed.CastShadow = false
	local rigs = {}
	local function add(o)
		local parts = {}
		for _, v in ipairs(kit.rig(o.style)) do
			local body = part(v[1], CFrame.new(o.p.x, o.p.y, o.p.z), V(v[5], v[6], v[7]))
			if v[10] == "Ball" then
				body.Shape = Enum.PartType.Ball
			end
			body.CanQuery = true
			body.CastShadow = false
			table.insert(parts, { part = body, v = v })
		end
		machine(t, o, parts, 0, kit, palette)
		table.insert(rigs, { o = o, parts = parts, age = 0 })
	end
	for _, o in ipairs(t.movers) do
		add(o)
	end
	for _, l in ipairs(t.lanes) do
		if l.kind == "Gate" then
			add({ style = 10, side = l.side, p = t.sample(l.from), grade = t.bank(l.from) })
		end
	end
	if alive() then
		stages[root] = { t = t, rigs = rigs, kit = kit, palette = palette }
		root.Destroying:Once(function()
			stages[root] = nil
		end)
	end
	if not success and alive() then
		local pool = {}
		views[root] = { pool = pool, x = math.huge, z = math.huge, cells = cells, hidden = 0 }
		root.Destroying:Once(function()
			views[root] = nil
			for _, texture in ipairs(pool) do
				texture:Destroy()
			end
			table.clear(pool)
			for _, b in ipairs(cells) do
				if not b.visible then
					b.group:Destroy()
				end
			end
			table.clear(cells)
		end)
		local start = t.sample(0)
		W.focus(root, start.x, start.z)
	end
	return if success then "Mesh" else "Native"
end
return W
