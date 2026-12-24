-- Mesh coordinates in Roblox space; CCW outward. Same vertices consumed by Studio and Blender.
local A = {}
A.colors = {
	asphalt = { 44, 55, 65 },
	ceramic = { 212, 213, 182 },
	oxide = { 179, 77, 46 },
	lamp = { 64, 239, 210 },
	metal = { 69, 91, 98 },
	glass = { 30, 91, 112 },
	gold = { 255, 173, 58 },
	rock = { 107, 68, 61 },
	dust = { 161, 104, 75 },
	basalt = { 76, 61, 64 },
	sand = { 186, 134, 91 },
}
local function mesh()
	local m = { v = {}, faces = {} }
	function m.vert(x, y, z)
		table.insert(m.v, { x, y, z })
		return #m.v
	end
	function m.tri(a, b, c, mat)
		table.insert(m.faces, { a, b, c, mat })
	end
	function m.quad(a, b, c, d, mat)
		m.tri(a, b, c, mat)
		m.tri(a, c, d, mat)
	end
	return m
end
function A.road(t, surface, lod)
	local m = mesh()
	local cross = {
		{ -22, 1.6 },
		{ -21, 1.6 },
		{ -21, 0 },
		{ -19.8, 0 },
		{ -19.3, 0 },
		{ 0, 0 },
		{ 19.3, 0 },
		{ 19.8, 0 },
		{
			21,
			0,
		},
		{
			21,
			1.6,
		},
		{
			22,
			1.6,
		},
	}
	local mats = { "metal", "gold", "oxide", "ceramic", "asphalt", "asphalt", "ceramic", "oxide", "gold", "metal" }
	local rings = {}
	local n = #t.sections - 1
	for i = 1, n, lod or 1 do
		local p = t.sections[i]
		local r = {}
		for _, v in ipairs(cross) do
			local x, z = p.x - p.dz * v[1], p.z + p.dx * v[1]
			table.insert(r, m.vert(x, surface(x, z) + v[2], z))
		end
		table.insert(rings, r)
	end
	for i, a in ipairs(rings) do
		local b = rings[i % #rings + 1]
		for j = 1, #cross - 1 do
			m.quad(a[j], a[j + 1], b[j + 1], b[j], mats[j])
		end
	end
	return m
end
function A.basin()
	local m = mesh()
	local rows = {}
	for i = 0, 30 do
		local a = {}
		for j = 0, 24 do
			local x, z = (i - 15) * 50, (j - 12) * 48
			local bank = math.clamp((math.abs(x) / 680) ^ 4 + (math.abs(z) / 515) ^ 4, 0, 1)
			local y = -12 + 3 * math.sin(x / 57) * math.cos(z / 68) + bank * (48 + 28 * math.sin(z / 70 + x / 82))
			a[j + 1] = m.vert(x, y, z)
		end
		rows[i + 1] = a
	end
	for i = 1, 30 do
		for j = 1, 24 do
			local a, b = rows[i], rows[i + 1]
			local hue = math.sin(i * 0.54 + j * 0.28) + 0.53 * math.cos(j * 0.81 - i * 0.35)
			m.quad(a[j], a[j + 1], b[j + 1], b[j], if hue > 1 then "sand" elseif hue < -0.72 then "rock" else "dust")
		end
	end
	return m
end
function A.ship(id)
	local m = mesh()
	local wing = if id == "Iris" then 1.34 elseif id == "Tern" then 0.8 else 1
	local long = if id == "Tern" then 1.18 else 1
	local skin = if id == "Iris" then "oxide" elseif id == "Tern" then "metal" else "ceramic"
	local function loft(cx, cy, rows, mat)
		local rings = {}
		for _, r in ipairs(rows) do
			local ring = {}
			for j = 0, 7 do
				local a = math.pi * (j + 0.5) / 4
				table.insert(ring, m.vert(cx + r[2] * math.cos(a), cy + r[3] * math.sin(a), r[1] * long))
			end
			table.insert(rings, ring)
		end
		for i = 1, #rings - 1 do
			for j = 1, 8 do
				local k = j % 8 + 1
				m.quad(rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j], mat)
			end
		end
		for j = 2, 7 do
			m.tri(rings[1][1], rings[1][j + 1], rings[1][j], mat)
			local r = rings[#rings]
			m.tri(r[1], r[j], r[j + 1], mat)
		end
	end
	loft(0, 0, { { -4.9, 0.16, 0.11 }, { -2.3, 1.13, 0.46 }, { 0.7, 1.42, 0.62 }, { 3.1, 1.07, 0.45 } }, skin)
	loft(0, 0.48, { { -2.3, 0.12, 0.06 }, { -0.65, 0.71, 0.53 }, { 1.12, 0.82, 0.57 }, { 1.8, 0.45, 0.12 } }, "glass")
	for _, s in ipairs({ -1, 1 }) do
		loft(
			s * 1.57 * wing,
			-0.16,
			{ { -3.4, 0.15, 0.12 }, { -0.85, 0.54, 0.47 }, { 2.75, 0.63, 0.55 }, { 3.38, 0.45, 0.39 } },
			"metal"
		)
		loft(s * 1.57 * wing, -0.16, { { 3.39, 0.42, 0.33 }, { 3.56, 0.31, 0.25 } }, "lamp")
		local a = m.vert(s * 0.72, 0, -0.8)
		local b = m.vert(s * 2.92 * wing, -0.02, 1.95)
		local c = m.vert(s * 2.39 * wing, 0.68, 3.09)
		local d = m.vert(s * 0.84, 0.16, 2.4)
		if s == 1 then
			m.quad(a, d, c, b, "gold")
		else
			m.quad(a, b, c, d, "gold")
		end
	end
	return m
end
return A
