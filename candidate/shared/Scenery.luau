-- Compact instance kit, shared with Blender. Cube/cylinder shape local Y is up.
return function(t)
	local out = {}
	local function prop(n, x, y, z, sx, sy, sz, mat, a, shape)
		table.insert(out, { n, x, y, z, sx, sy, sz, mat, a or 0, shape or "box" })
	end
	for i = 0, 61 do
		local p = t.sample(t.length * i / 62)
		local side = if i % 3 == 0 then -1 else 1
		local off = side * (52 + (i * 53) % 96)
		local x, z = p.x - p.dz * off, p.z + p.dx * off
		if i % 4 == 0 then
			local h = 30 + (i * 13) % 38
			prop("Kiln", x, h / 2 - 5, z, 20, h, 20, "metal", 0, "tank")
			prop("Collar", x, h - 8, z, 21, 2, 21, "gold", 0, "tank")
			prop("Vent", x, h - 1, z, 11, 9, 11, "oxide", 0, "tank")
		else
			local h = 20 + (i * 23) % 54
			local w = 23 + (i * 7) % 27
			prop("Basalt", x, h / 2 - 14, z, w, h, w * 0.76, "rock", i * 0.84, "crag")
			prop("Stratum", x, h * 0.78 - 13, z, w * 0.9, h * 0.12, w * 0.71, "oxide", i * 0.84, "crag")
		end
	end
	for i = 0, 47 do
		local p = t.sample(t.length * i / 48)
		local side = if i % 2 == 0 then 1 else -1
		local x, z = p.x - p.dz * 23.6 * side, p.z + p.dx * 23.6 * side
		local a = math.atan2(-p.dx, -p.dz)
		prop("Signal", x, p.y + 2, z, 1.1, 6, 1.4, "metal", a)
		prop("SignalLamp", x, p.y + 5, z, 1.3, 0.65, 1.6, "lamp", a)
	end
	for i = 0, 25 do
		local p = t.sample(t.length * i / 26)
		local rot = math.atan2(-p.dx, -p.dz)
		for _, k in ipairs({ -1, 1 }) do
			local x, z = p.x - p.dz * 15 * k, p.z + p.dx * 15 * k
			local h = p.y + 11
			prop("Viaduct", x, h / 2 - 12, z, 2.5, h, 4.6, "metal", rot)
		end
		prop("Crossmember", p.x, p.y - 1.2, p.z, 40, 1.5, 3.7, "oxide", rot)
		if i % 5 == 2 then
			for _, k in ipairs({ -1, 1 }) do
				prop("TrussFoot", p.x - p.dz * k * 27, p.y + 5, p.z + p.dx * k * 27, 2.5, 13, 3.1, "metal", rot)
			end
			prop("TransitBeam", p.x, p.y + 12, p.z, 56, 1.5, 2.4, "metal", rot)
			prop("TransitID", p.x, p.y + 11.1, p.z, 17, 0.32, 2.6, "gold", rot)
		end
	end
	local p = t.sample(0)
	local a = math.atan2(-p.dx, -p.dz)
	for _, s in ipairs({ -1, 1 }) do
		prop("GridPier", p.x - p.dz * s * 24, p.y + 7, p.z + p.dx * s * 24, 3, 17, 4, "metal", a)
	end
	prop("GridBridge", p.x, p.y + 15, p.z, 52, 3, 3.5, "oxide", a)
	prop("StartLight", p.x, p.y + 13.3, p.z, 36, 0.4, 1, "lamp", a)
	for i = 0, 11 do
		local k = (i - 5.5) * 3
		prop(
			"Grid",
			p.x - p.dz * k,
			p.y + 0.07,
			p.z + p.dx * k,
			2.98,
			0.08,
			1.2,
			if i % 2 == 0 then "ceramic" else "metal",
			a
		)
	end
	return out
end
