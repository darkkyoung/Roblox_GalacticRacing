-- Only constructed by the opt-in Studio place. No imported models or assets.
return function(parent, track, rs)
	local world = Instance.new("Folder")
	world.Name = "GR_TestCircuit"
	world.Parent = parent
	local function part(p, n, size, cf, color, mat)
		local v = Instance.new("Part")
		v.Name = n
		v.Anchored = true
		v.CanCollide = false
		v.CanTouch = false
		v.CanQuery = false
		v.Size = size
		v.CFrame = cf
		v.Color = Color3.fromRGB(table.unpack(color))
		v.Material = mat or Enum.Material.SmoothPlastic
		v.TopSurface = Enum.SurfaceType.Smooth
		v.BottomSurface = Enum.SurfaceType.Smooth
		v.Parent = p
		return v
	end
	local function beam(n, a, b, width, height, col, extra, offset)
		local dir = (b - a).Unit
		local up = (Vector3.yAxis - dir * dir.Y).Unit
		return part(
			world,
			n,
			Vector3.new(width, height, (b - a).Magnitude + extra),
			CFrame.lookAt((a + b) / 2 + up * offset, b + up * offset, up),
			col
		)
	end
	for i, s in ipairs(track.segments) do
		local a, b = Vector3.new(s.a.x, s.a.y, s.a.z), Vector3.new(s.b.x, s.b.y, s.b.z)
		beam("Deck" .. i, a, b, track.width * 2, 1, { 58, 68, 83 }, 4, -0.5)
		for t = 6, s.len - 3, 18 do
			local p = a:Lerp(b, t / s.len)
			beam("Guide", p, p + (b - a).Unit * 3, 0.34, 0.08, { 187, 199, 198 }, 0, 0.09)
		end
	end
	for i, w in ipairs(track.rails) do
		beam(
			"Boundary" .. i,
			Vector3.new(w.ax, w.ay, w.az),
			Vector3.new(w.bx, w.by, w.bz),
			0.65,
			2.5,
			if i % 2 == 0 then { 47, 160, 180 } else { 195, 113, 72 },
			0.25,
			1.25
		)
	end
	for i, g in ipairs(track.gates) do
		local base = Vector3.new(g.x, g.y, g.z)
		local forward = Vector3.new(g.dx, 0, g.dz)
		local cf = CFrame.lookAt(base, base + forward)
		local col = if i == #track.gates then { 246, 197, 76 } else { 116, 224, 191 }
		part(world, "GateLine" .. i, Vector3.new(g.w * 2, 0.10, 0.72), cf * CFrame.new(0, 0.15, 0), col)
		for _, k in ipairs({ -1, 1 }) do
			local pole = part(world, "Beacon" .. i, Vector3.new(1, 6, 1), cf * CFrame.new(k * (g.w + 0.5), 3, 0), col)
			local sign = Instance.new("BillboardGui")
			sign.Size = UDim2.fromOffset(74, 25)
			sign.StudsOffset = Vector3.new(0, 4, 0)
			sign.MaxDistance = 120
			sign.Parent = pole
			local l = Instance.new("TextLabel")
			l.Size = UDim2.fromScale(1, 1)
			l.Text = if i == #track.gates then "FINISH" else string.format("%02d", i)
			l.TextColor3 = Color3.fromRGB(240, 250, 245)
			l.BackgroundColor3 = Color3.fromRGB(33, 47, 56)
			l.Font = Enum.Font.GothamBold
			l.TextScaled = true
			l.Parent = sign
		end
	end
	local hull = part(world, "AuthorityBody", Vector3.new(4.5, 1.1, 6.8), CFrame.new(), { 255, 255, 255 })
	hull.Transparency = 1
	local ship = Instance.new("Model")
	ship.Name = "KestrelTemplate"
	local root = part(ship, "Pivot", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), { 0, 0, 0 })
	root.Transparency = 1
	ship.PrimaryPart = root
	part(ship, "Keel", Vector3.new(2.3, 0.8, 6.9), CFrame.new(), { 181, 184, 177 })
	part(ship, "Cockpit", Vector3.new(1.5, 0.6, 2.2), CFrame.new(0, 0.56, 0.2), { 44, 81, 99 })
	for _, k in ipairs({ -1, 1 }) do
		part(ship, "Runner", Vector3.new(0.8, 0.6, 4.6), CFrame.new(1.65 * k, -0.18, 0.6), { 217, 148, 74 })
		part(
			ship,
			"Exhaust",
			Vector3.new(0.56, 0.32, 0.3),
			CFrame.new(1.65 * k, -0.15, 3),
			{ 83, 236, 213 },
			Enum.Material.Neon
		)
	end
	for name, offset in pairs({ CameraTarget = Vector3.new(0, 0.8, -1.5), Exhaust = Vector3.new(0, 0, 3.4) }) do
		local att = Instance.new("Attachment")
		att.Name = name
		att.Position = offset
		att.Parent = root
	end
	ship.Parent = rs
	return hull
end
