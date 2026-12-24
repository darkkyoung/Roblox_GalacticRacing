-- Client-local set dressing. No part in this layer is queried by driving or camera collisions.
local M = {}
local V, CF, rgb = Vector3.new, CFrame, Color3.fromRGB
local L = game:GetService("Lighting")
local Film = require(script.Parent.Film)
local Strata = require(script.Parent.Strata)
local function mirror(v)
	return V(v.X, -v.Y, v.Z)
end
local function plane(cf, h)
	-- Reflect around a horizontal plane, then reverse local X to keep a proper rotation.
	return CF.fromMatrix(
		mirror(cf.Position) + V(0, 2 * h, 0),
		-mirror(cf.RightVector),
		mirror(cf.UpVector),
		-mirror(cf.LookVector)
	)
end
function M.new(world, t, shipyard, hull, finish)
	local root = Instance.new("Folder")
	root.Name = "RedwashScenery"
	root.Parent = world
	local cloth, spires, ripples, cars, mirrors = {}, {}, {}, {}, {}
	local function frame(d, u, h)
		local p = t.sample(d)
		local pos = V(p.x - u * p.dz, t.height(d, u) + h, p.z + u * p.dx)
		return CF.lookAt(pos, pos + V(p.dx, 0, p.dz))
	end
	local function prop(name, cf, size, color, material, kind)
		local part = Instance.new(kind or "Part")
		part.Name = name
		part.Anchored = true
		part.CanQuery = false
		part.CanTouch = false
		part.CanCollide = false
		part.Color = color
		part.Material = material or Enum.Material.SmoothPlastic
		part.Size = size
		part.CFrame = cf
		part.Parent = root
		return part
	end
	local water = t.sample(1500).y
	local function reflected(item)
		local copy = item:Clone()
		copy.CFrame = plane(item.CFrame, water)
		copy.CastShadow = false
		copy.Color = item.Color:Lerp(rgb(41, 96, 108), 0.35)
		copy.Parent = root
		return copy
	end
	-- 5. Directional shadows plus a soft contact footprint under the local hovercraft.
	local shadow = prop("Contact", CF.new(), V(6.6, 0.035, 10.5), rgb(27, 14, 20))
	shadow.Transparency = 1
	shadow.CastShadow = false
	local contact = Film.get("Shadow")
	if contact then
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Top
		gui.LightInfluence = 0
		gui.CanvasSize = Vector2.new(128, 128)
		gui.Parent = shadow
		local image = Instance.new("ImageLabel")
		image.Size = UDim2.fromScale(1, 1)
		image.BackgroundTransparency = 1
		image.ImageContent = contact
		image.Parent = gui
	end
	-- 6. Thin, jointed signal pennants. Backlit cloth takes on transmitted red-gold light.
	for j, d in ipairs({
		94,
		382,
		818,
		1150,
		1350,
		1440,
		1530,
		1620,
		1930,
		2970,
		3380,
		3810,
		4420,
		5660,
		6070,
		6450,
		7995,
		8220,
	}) do
		local side = if j % 2 == 0 then -1 else 1
		local wet = d > 1320 and d < 1680
		local base = frame(d, (t.half(d) + (if wet then -1.35 else 2.6)) * side, 0)
		local pole = prop("Mast", base * CF.new(0, 11, 0), V(0.43, 25, 0.43), rgb(75, 58, 46), Enum.Material.Metal)
		if wet then
			local foot = prop("FordPylon", base * CF.new(0, 3.3, 0), V(2.5, 6.6, 2.5), rgb(183, 74, 36))
			local light =
				prop("FordLamp", base * CF.new(0, 5.75, 0), V(2.6, 0.88, 2.6), rgb(255, 189, 65), Enum.Material.Neon)
			reflected(foot)
			reflected(light)
			reflected(pole)
		end
		local pieces = {}
		for k = 1, 6 do
			local p =
				prop("Silk", base * CF.new(k * side * 1.65, 19, 0), V(1.76, 6.7 - 0.47 * k, 0.075), rgb(208, 55, 23))
			p.Transparency = 0.085
			table.insert(pieces, p)
		end
		table.insert(cloth, { base = base, side = side, parts = pieces })
	end
	-- 7/8. Riverbed cobbles under the glassy ford. Caustic field scrolls in surface coordinates.
	local texture = Strata.get("caustic")
	for i = 1, 54 do
		local side = if i % 2 == 0 then 1 else -1
		local size = 3.2 + math.sin(i * 12) * 1.4
		local cf = frame(1326 + (i * 61) % 348, side * (12 + (i * 19) % 30), -3.9 + math.sin(i) * 0.91)
		local rock = prop(
			"RiverStone",
			cf * CF.Angles(0.19, i, 0.09),
			V(size * 2.6, size * 0.85, size * 1.9),
			rgb(36 + 4 * (i % 5), 78, 77),
			Enum.Material.Slate
		)
		rock.CastShadow = false
		if texture then
			local pat = Instance.new("Texture")
			local ok = pcall(function()
				pat.ColorMapContent = texture
				pat.Face = Enum.NormalId.Top
				pat.StudsPerTileU = 12
				pat.StudsPerTileV = 10
				pat.Transparency = 0.28
				pat.Parent = rock
			end)
			if ok then
				table.insert(ripples, pat)
			else
				pat:Destroy()
			end
		end
	end
	-- 9. Edge beams follow the bevel on every obsidian tooth.
	for i, d in ipairs({
		342,
		459,
		762,
		958,
		1106,
		1951,
		2180,
		2380,
		2650,
		2840,
		3125,
		3540,
		3670,
		4330,
		4730,
		5070,
		5255,
		5655,
		5955,
		6210,
		6410,
		6690,
		8050,
	}) do
		local side = if d > 2000 and d < 2950
			then -1
			elseif d > 4400 and d < 5500 then 1
			else (if i % 2 == 1 then 1 else -1)
		for j = 1, 2 do
			local height = 25 + (i * 7 + j * 19) % 41
			local w = 6 + j * 2
			local cf = frame(d + j * 9, (t.half(d + j * 9) + 12 + j * 4) * side, height * 0.5 - 5)
				* CF.Angles(0, 0.19 * j, 0.095 * side)
			local spike = prop(
				"Obsidian",
				cf,
				V(w, height, 14),
				rgb(56 + 10 * j, 39 + 5 * j, 46 + 5 * j),
				Enum.Material.Slate,
				"WedgePart"
			)
			Film.surface(spike, "stone", if side == 1 then Enum.NormalId.Left else Enum.NormalId.Right, 18, 0.63)
			local a = Instance.new("Attachment")
			a.Position = V(-side * w * 0.5, -height * 0.5, -7)
			a.Parent = spike
			local b = Instance.new("Attachment")
			b.Position = V(-side * w * 0.5, height * 0.5, 7)
			b.Parent = spike
			local beam = Instance.new("Beam")
			beam.Attachment0 = a
			beam.Attachment1 = b
			beam.FaceCamera = true
			beam.Segments = 1
			beam.Width0 = 0.07
			beam.Width1 = 0.29
			beam.LightEmission = 0.55
			beam.Color = ColorSequence.new(rgb(252, 121, 58), rgb(255, 222, 151))
			beam.Parent = spike
			table.insert(spires, { beam = beam, pos = cf.Position, n = cf.RightVector * -side })
		end
	end
	-- 10. A local plume at each canyon mouth supplements atmospheric scattering.
	local dust = {}
	local function cloud(d, side)
		local obj = prop("DustVeil", frame(d, (t.half(d) + 24) * side, 9), V(1, 1, 1), rgb(202, 130, 76))
		obj.Transparency = 1
		obj.CastShadow = false
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Rate = 3
		e.Lifetime = NumberRange.new(2.8, 4.2)
		e.Speed = NumberRange.new(4, 11)
		e.Size = NumberSequence.new(19, 51)
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.45, 0.84),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.RotSpeed = NumberRange.new(-14, 14)
		e.SpreadAngle = Vector2.new(50, 50)
		e.Color = ColorSequence.new(rgb(178, 94, 47), rgb(241, 175, 105))
		e.Acceleration = V(6, 1, -3)
		e.Enabled = false
		e.Parent = obj
		table.insert(dust, { em = e, pos = obj.Position })
	end
	for i, d in ipairs({ 285, 643, 915, 1900, 2080, 3020, 3460, 3900, 4320, 5510, 6110, 6440, 6810, 7940 }) do
		cloud(d, if i % 2 == 0 then -1 else 1)
	end
	-- 11. The glow source stays at the nozzle, including on low quality.
	local flare = prop("BoostLight", CF.new(), V(0.1, 0.1, 0.1), rgb(37, 167, 255))
	flare.Transparency = 1
	flare.CastShadow = false
	local light = Instance.new("PointLight")
	light.Range = 15
	light.Brightness = 0
	light.Shadows = false
	light.Color = rgb(54, 184, 255)
	light.Parent = flare
	local elapsed, nextTick, burst = 0, 0, 0
	local function actor(q, pose, main)
		local d = q.d % t.length
		local item = mirrors[q.id]
		if d < 1321 or d > 1679 or q.wreck > 0 then
			if item then
				item.Parent = nil
			end
			return
		end
		if not item then
			item = hull.distant(q.craft, shipyard.distant(q.craft))
			finish(item, q.skin)
			for _, p in ipairs(item:GetChildren()) do
				if p:IsA("BasePart") then
					p.CastShadow = false
					p.Color = p.Color:Lerp(rgb(38, 93, 109), 0.36)
				end
			end
			item.Name = "WaterReflection"
			mirrors[q.id] = item
		end
		item:PivotTo(plane(pose, water))
		item.Parent = root
		cars[q.id] = true
	end
	local function draw(dt, q, camera, low, bloom)
		elapsed += dt
		local d = q.d % t.length
		for id, item in pairs(mirrors) do
			if not cars[id] then
				item.Parent = nil
			end
		end
		table.clear(cars)
		local boost = q.boost > 0 and q.wreck == 0
		burst += ((if boost then 1 else 0) - burst) * (1 - math.exp(-dt * (if boost then 16 else 8)))
		if bloom then
			bloom.Intensity = if low then 0 else 0.014 + burst * 0.094
		end
		light.Brightness = burst * (if low then 0.35 else 1.42)
		if burst > 0.01 then
			flare.CFrame = CF.new(q.x - 3.9 * math.cos(q.yaw), q.y - 0.5, q.z - 3.9 * math.sin(q.yaw))
		end
		if not q.air and q.rail == 0 and not q.bridge and q.wreck == 0 then
			local p = t.sample(d)
			local side = (q.z - p.z) * p.dx - (q.x - p.x) * p.dz
			local up = V(-p.dx * p.slope + p.dz * t.bank(d), 1, -p.dz * p.slope - p.dx * t.bank(d)).Unit
			local center = V(q.x, t.height(d, side) + 0.14, q.z)
			local right = V(math.cos(q.yaw), 0, math.sin(q.yaw)):Cross(up).Unit
			shadow.CFrame = CF.fromMatrix(center, right, up, right:Cross(up))
		else
			shadow.CFrame = CF.new(0, -200, 0)
		end
		if elapsed < nextTick then
			return
		end
		nextTick = elapsed + (if low then 0.105 else 0.041)
		local eye = camera.CFrame.Position
		local sun = L:GetSunDirection()
		for i, f in ipairs(cloth) do
			if (eye - f.base.Position).Magnitude > 390 then
				continue
			end
			local cf = f.base * CF.new(0, 19, 0)
			for k, p in ipairs(f.parts) do
				local wind = 0.36 * math.sin(5 * elapsed - k * 0.87 + i) + 0.18 * math.cos(7 * elapsed - k * 0.56)
				local seg = cf * CF.Angles(0, wind, 0)
				p.CFrame = seg * CF.new(0.84 * f.side, 0, 0)
				cf = seg * CF.new(1.68 * f.side, 0, 0)
				local normal = seg.LookVector
				local view = (eye - p.Position).Unit
				local transmission = math.clamp(-normal:Dot(sun) * normal:Dot(view), 0, 1)
				local warm = if k == 2 then rgb(252, 184, 77) else rgb(191, 51, 22)
				p.Color = warm:Lerp(rgb(255, 213, 111), transmission ^ 0.6)
				p.Material = if transmission > 0.34 then Enum.Material.Neon else Enum.Material.Fabric
			end
		end
		for _, v in ipairs(spires) do
			local delta = eye - v.pos
			v.beam.Enabled = delta.Magnitude < 380 and not low
			if v.beam.Enabled then
				local fresnel = 0.045 + 0.955 * (1 - math.min(1, math.abs(v.n:Dot(delta.Unit)))) ^ 5
				v.beam.Transparency = NumberSequence.new(0.93 - 0.86 * fresnel)
			end
		end
		for _, v in ipairs(dust) do
			v.em.Enabled = not low and (eye - v.pos).Magnitude < 430
		end
		if d > 1100 and d < 1830 then
			for i, pat in ipairs(ripples) do
				pat.OffsetStudsU = (elapsed * 1.58 + 0.53 * math.sin(i + elapsed * 2.4)) % 12
				pat.OffsetStudsV = (elapsed * 0.73 + 0.59 * math.cos(i + elapsed * 1.8)) % 10
			end
		end
	end
	local function destroy()
		for _, m in pairs(mirrors) do
			m:Destroy()
		end
		table.clear(mirrors)
		root:Destroy()
	end
	return { actor = actor, draw = draw, destroy = destroy }
end
return M
