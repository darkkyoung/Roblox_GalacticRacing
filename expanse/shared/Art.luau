-- Original Copper Meridian field kit. All coordinates in studs; no external asset IDs.
local A = {}
A.colors = {
	salt = { 208, 180, 133 },
	chalk = { 231, 214, 174 },
	copper = { 168, 94, 59 },
	clay = { 195, 126, 79 },
	shale = { 95, 67, 72 },
	shadow = { 60, 51, 63 },
	oxide = { 140, 71, 53 },
	metal = { 46, 66, 77 },
	ceramic = { 222, 223, 201 },
	glass = { 48, 102, 125 },
	lamp = { 81, 248, 228 },
	gold = { 251, 165, 61 },
	blue = { 66, 122, 154 },
	ink = { 32, 45, 60 },
}
local function mesh()
	local m = { v = {}, faces = {}, strokes = {} }
	function m.vtx(x, y, z)
		table.insert(m.v, { x, y, z })
		return #m.v
	end
	function m.tri(a, b, c, k)
		table.insert(m.faces, { a, b, c, k })
	end
	function m.quad(a, b, c, d, k)
		m.tri(a, b, c, k)
		m.tri(a, c, d, k)
	end
	return m
end
local function beam(m, a: { number }, b: { number }, width: number, depth: number, k: string)
	table.insert(m.strokes, { first = #m.faces + 1, a = a, b = b, width = width, depth = depth, material = k })
	local x, y, z = b[1] - a[1], b[2] - a[2], b[3] - a[3]
	local l = math.sqrt(x * x + y * y + z * z)
	x /= l
	y /= l
	z /= l
	local p, q = x, z
	local h = math.sqrt(p * p + q * q)
	local rx, rz = if h > 0.001 then q / h else 1, if h > 0.001 then -p / h else 0
	local vx, vy, vz = -y * rz, x * rz - z * rx, y * rx
	local rr = {}
	for _, v in ipairs({ a, b }) do
		local r = {}
		for j, sg in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
			local i, k2 = sg[1] * width * 0.5, sg[2] * depth * 0.5
			r[j] = m.vtx(v[1] + rx * i + vx * k2, v[2] + vy * k2, v[3] + rz * i + vz * k2)
		end
		table.insert(rr, r)
	end
	for j = 1, 4 do
		local n = j % 4 + 1
		m.quad(rr[1][j], rr[1][n], rr[2][n], rr[2][j], k)
	end
	m.quad(rr[1][4], rr[1][3], rr[1][2], rr[1][1], k)
	m.quad(rr[2][1], rr[2][2], rr[2][3], rr[2][4], k)
end
-- Exact same coarse/fine field in Blender and runtime. Broad bands indicate loose terrain, never invisible road walls.
function A.paintGrid(t)
	local map = {}
	for _, p in ipairs(t.mapPaths) do
		for _, v in ipairs(p.rows) do
			for ix = math.floor((v.x - 186) / 96), math.floor((v.x + 186) / 96) do
				for iz = math.floor((v.z - 186) / 96), math.floor((v.z + 186) / 96) do
					local k = ix * 1000 + iz
					local d = ((ix + 0.5) * 96 - v.x) ^ 2 + ((iz + 0.5) * 96 - v.z) ^ 2
					if d < (if p.cut then 75 else 125) ^ 2 then
						map[k] = if p.cut then "chalk" else "salt"
					end
				end
			end
		end
	end
	return map
end
function A.field(surface, grid, x0, z0, nx, nz, step)
	local m = mesh()
	local ids = {}
	for i = 0, nx do
		ids[i] = {}
		for j = 0, nz do
			local x, z = x0 + i * step, z0 + j * step
			ids[i][j] = m.vtx(x, surface(x, z), z)
		end
	end
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			local x, z = x0 + (i + 0.5) * step, z0 + (j + 0.5) * step
			local a = math.sin(x / 440 + z / 190)
				+ 0.53 * math.sin(x / 307 - z / 720)
				+ 0.15 * math.cos(x / 53 + z / 84)
			local mat = grid[math.floor(x / 96) * 1000 + math.floor(z / 96)]
				or (if a < -0.95 then "shale" elseif a < -0.22 then "copper" elseif a > 0.77 then "salt" else "clay")
			m.quad(ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], ids[i + 1][j], mat)
		end
	end
	return m
end
function A.outcrop(t, surface)
	local m = mesh()
	local function mesa(x, z, r, h, ang, id)
		local rings = {}
		local y = surface(x, z) - 6
		local levels =
			{ { 1, 0 }, { 1, 0.25 }, { 0.90, 0.31 }, { 0.88, 0.55 }, { 0.99, 0.59 }, { 0.91, 0.70 }, { 0.76, 1 } }
		for k, lv in ipairs(levels) do
			local rr = {}
			for j = 0, 7 do
				local a = j * math.pi / 4 + ang
				local rad = r * lv[1] * (if k == 1 or k == 2 then 1 else 1 - 0.07 * (1 + math.sin(j * 3 + x)) * 0.5)
				rr[j + 1] = m.vtx(
					x + rad * math.cos(a),
					y + h * lv[2] + (if k == 1 then -8 else 1.9 * math.sin(j + 0.1 * z)),
					z + rad * math.sin(a)
				)
			end
			table.insert(rings, rr)
		end
		for k = 1, #rings - 1 do
			for j = 1, 8 do
				local n = j % 8 + 1
				local u, v = rings[k], rings[k + 1]
				m.quad(u[j], v[j], v[n], u[n], ({ "oxide", "salt", "copper", "shale", "clay", "copper" })[k])
			end
		end
		local cap = rings[#rings]
		for j = 2, 7 do
			m.tri(cap[1], cap[j + 1], cap[j], if id == "Needle" then "chalk" else "clay")
		end
	end
	for _, v in ipairs(t.rocks) do
		mesa(v.x, v.z, v.r, v.h, 0.17, v.id)
	end
	for i = 1, 29 do
		local a = i * 2 * math.pi / 29
		mesa(
			math.cos(a) * (3350 + (i * 23) % 290),
			math.sin(a) * (2540 + (i * 89) % 360),
			180 + (i * 31) % 180,
			180 + (i * 61) % 320,
			a,
			"Horizon"
		)
	end
	-- Apron only beyond authoritative terrain. Its inner edge follows the exact field boundary.
	for _, side in ipairs({
		{ -2880, -2112, 2880, -2112 },
		{ 2880, -2112, 2880, 2112 },
		{ 2880, 2112, -2880, 2112 },
		{ -2880, 2112, -2880, -2112 },
	}) do
		for i = 0, 31 do
			local ids = {}
			for _, u in ipairs({ i / 32, (i + 1) / 32 }) do
				local x = side[1] + (side[3] - side[1]) * u
				local z = side[2] + (side[4] - side[2]) * u
				table.insert(ids, m.vtx(x, surface(x, z) - 0.4, z))
				table.insert(ids, m.vtx(x * 1.65, -18, z * 1.65))
			end
			m.quad(ids[1], ids[3], ids[4], ids[2], "clay")
			m.quad(ids[2], ids[4], ids[3], ids[1], "clay")
		end
	end

	return m
end
function A.beacons(t, surface)
	local m = mesh()
	for _, p in ipairs(t.mapPaths) do
		for j = 2, #p.rows - 1, 3 do
			local v = p.rows[j]
			for _, s in ipairs({ -1, 1 }) do
				local off = s * (p.width + 5)
				local x, z = v.x - v.dz * off, v.z + v.dx * off
				local y = surface(x, z)
				local h = if p.cut then 8 else 11
				beam(m, { x, y - 1, z }, { x, y + h, z }, 1.4, 2.6, "metal")
				beam(
					m,
					{ x, y + h, z },
					{ x - v.dz * 3 * s, y + h + 1, z + v.dx * 3 * s },
					2,
					1.3,
					if p.cut then "gold" else "lamp"
				)
			end
		end
	end
	return m
end
function A.landmarks(t, surface: (number, number) -> number, gatesOnly: boolean?)
	local m = mesh()
	local function B(a, b, w, d, k)
		beam(m, a, b, w, d, k)
	end
	-- Sector portals: freestanding angled pylons, not walls.
	for i, e in ipairs(t.sectors) do
		local p = e.main.rows[1]
		for _, s in ipairs({ -1, 1 }) do
			local function v(off: number, h: number, d: number): { number }
				local x, z = p.x - p.dz * off * s + p.dx * d, p.z + p.dx * off * s + p.dz * d
				return { x, surface(p.x, p.z) + h, z }
			end
			B(v(135, -6, 0), v(111, 49, 0), 8, 12, "metal")
			B(v(111, 49, 0), v(93, 59, 0), 7, 9, "ceramic")
			B(v(93, 59, 0), v(84, 61, 0), 7, 3, if e.cut then "gold" else "lamp")
			if i == 1 then
				B(v(111, 49, 0), v(0, 51, 0), 6, 6, "metal")
				B(v(85, 47, 0), v(24, 48, 0), 2, 3, "lamp")
			end
		end
	end
	if gatesOnly then
		return m
	end
	-- Three monumental solar collectors inside the basin, clearly different from the distant mesas.
	for i, loc in ipairs({ { 500, -350 }, { 740, -120 }, { 945, 110 } }) do
		local x, z = loc[1], loc[2]
		local y = surface(x, z)
		B({ x, y - 8, z }, { x, y + 105, z }, 14, 19, "metal")
		B({ x - 42, y, z + 28 }, { x, y + 89, z }, 8, 8, "oxide")
		local cx, cy, cz = x, y + 136, z
		local rim = {}
		for j = 0, 19 do
			local a = j * 2 * math.pi / 20
			rim[j + 1] = { cx + math.cos(a) * 92, cy + math.sin(a) * 58, cz + math.sin(a) * 62 }
		end
		for j, v in ipairs(rim) do
			local n = rim[j % 20 + 1]
			B(v, n, 5, 5, "gold")
			B({ cx, cy - 10, cz - 22 }, v, 3, 4, "metal")
			local a = m.vtx(cx, cy - 9, cz - 19)
			local b = m.vtx(table.unpack(v))
			local c = m.vtx(table.unpack(n))
			m.tri(a, b, c, if j % 4 == 0 then "glass" else "blue")
			m.tri(a, c, b, "metal")
		end
		B({ cx, cy - 10, cz - 22 }, { cx, cy + 51, cz + 59 }, 5, 5, "ceramic")
	end
	return m
end
function A.ship(id)
	local m = mesh()
	local function pod(cx, cy, rings, mat)
		local v = {}
		for _, a in ipairs(rings) do
			local r = {}
			for j = 0, 7 do
				local phi = (j + 0.5) * math.pi / 4
				r[j + 1] = m.vtx(cx + a[2] * math.cos(phi), cy + a[3] * math.sin(phi), a[1])
			end
			table.insert(v, r)
		end
		for i = 1, #v - 1 do
			for j = 1, 8 do
				local n = j % 8 + 1
				m.quad(v[i][j], v[i][n], v[i + 1][n], v[i + 1][j], mat)
			end
		end
		for j = 2, 7 do
			m.tri(v[1][1], v[1][j + 1], v[1][j], mat)
			local r = v[#v]
			m.tri(r[1], r[j], r[j + 1], mat)
		end
	end
	if id == "Sable" then
		pod(0, 0, { { -5.3, 0.74, 0.28 }, { -2.3, 1.85, 0.8 }, { 1.7, 2.05, 0.67 }, { 3.6, 1.42, 0.6 } }, "ceramic")
		for _, s in ipairs({ -1, 1 }) do
			pod(s * 1.95, -0.1, { { -3.2, 0.38, 0.3 }, { -0.6, 0.78, 0.73 }, { 3.5, 0.79, 0.67 } }, "metal")
			pod(s * 1.95, -0.1, { { 3.53, 0.63, 0.52 }, { 3.62, 0.53, 0.42 } }, "lamp")
		end
	elseif id == "Iris" then
		pod(0, -0.14, { { -6.5, 0.12, 0.15 }, { -2.1, 0.61, 0.82 }, { 0.6, 0.68, 0.96 }, { 4, 0.39, 0.46 } }, "oxide")
		for _, s in ipairs({ -1, 1 }) do
			beam(m, { s * 0.42, 0, -1.3 }, { s * 1.22, 0.7, 2.8 }, 0.24, 0.36, "ceramic")
			pod(s * 0.96, -0.15, { { 1.1, 0.26, 0.32 }, { 4.3, 0.41, 0.52 } }, "metal")
			pod(s * 0.96, -0.15, { { 4.31, 0.34, 0.4 }, { 4.52, 0.25, 0.3 } }, "lamp")
		end
	elseif id == "Manta" or id == "Vector" or id == "Anvil" then
		local wide = id == "Manta"
		local split = id == "Vector"
		local w = if wide then 2.72 elseif split then 0.98 else 1.90
		local mat = if wide then "blue" elseif split then "oxide" else "metal"
		pod(
			0,
			0,
			{ { -4.4, 0.26, 0.22 }, { -1.9, if split then 0.51 else 1.25, 0.54 }, { 1.6, 1, 0.58 }, { 3, 0.68, 0.32 } },
			mat
		)
		for _, side in ipairs({ -1, 1 }) do
			local a = m.vtx(side * 0.38, 0.2, -3.7)
			local b = m.vtx(side * (w + 0.29), 0.21, if wide then -2.6 elseif split then -5.5 else -2.1)
			local c = m.vtx(side * (w + 0.34), 0.48, if wide then 0.8 else 2.6)
			local d = m.vtx(side * 0.56, 0.36, 2)
			m.quad(a, b, c, d, "ceramic")
			m.quad(d, c, b, a, mat)
			beam(m, { side * 0.56, 0.36, 2 }, { side * w, 0.45, if wide then -2.5 else 1.1 }, 0.18, 0.15, "gold")
			local tip = if split then -5.8 else -1.95
			local waist = if split then 0.27 else 0.54
			local engineRings = { { tip, 0.1, 0.15 }, { -0.7, waist, 0.45 }, { 3.2, 0.42, 0.42 } }
			pod(side * w, -0.06, engineRings, mat)
			pod(side * w, -0.06, { { 3.2, 0.40, 0.37 }, { 3.4, 0.32, 0.3 } }, "lamp")
			if not split and not wide then
				beam(m, { side * 1.35, 0.2, 1 }, { side * 1.65, 1.05, 2.7 }, 0.35, 0.51, "ceramic")
			end
		end
	else
		pod(0, 0, { { -4.8, 0.17, 0.25 }, { 0.7, 1.18, 0.48 }, { 3, 0.65, 0.38 } }, "blue")
		for _, s in ipairs({ -1, 1 }) do
			local a = m.vtx(s * 0.42, 0.16, -3.2)
			local b = m.vtx(s * 3.2, -0.24, -1.7)
			local c = m.vtx(s * 3.72, 0.48, 4)
			local d = m.vtx(s * 0.82, 0.37, 2.3)
			m.quad(a, b, c, d, "ceramic")
			m.quad(d, c, b, a, "blue")
			pod(s * 2.7, -0.18, { { -0.9, 0.22, 0.17 }, { 2.98, 0.54, 0.33 } }, "metal")
			pod(s * 2.7, -0.18, { { 3, 0.48, 0.26 }, { 3.16, 0.42, 0.21 } }, "lamp")
		end
	end
	pod(
		0,
		0.6,
		{ { -2.5, 0.10, 0.13 }, { -0.62, if id == "Iris" then 0.42 else 0.73, 0.56 }, { 1.22, 0.52, 0.27 } },
		"glass"
	)
	for _, s in ipairs({ -1, 1 }) do
		for j = 1, 3 do
			beam(m, { s * 0.32, 0.53, 1 + j * 0.29 }, { s * 0.64, 0.36, 1.11 + j * 0.29 }, 0.11, 0.085, "gold")
		end
		beam(m, { s * 0.45, 0.70, -1.6 }, { s * 0.54, 0.79, -0.2 }, 0.06, 0.07, "lamp")
		beam(m, { s * 0.62, 0.4, -2.8 }, { s * 0.77, 0.59, -0.7 }, 0.12, 0.1, "gold")
	end
	return m
end
-- Rotated profiles create arcologies and crystalline ridges; race-side footprints match the authoritative octagons.
local function profile(m, x, y, z, r, h, levels, n, seed)
	local prev
	for _, k in ipairs(levels) do
		local row = {}
		for j = 1, n do
			local theta = (j - 1) * 2 * math.pi / n + 0.17
			row[j] =
				m.vtx(x + r * (k[4] or 0) + r * k[1] * math.cos(theta), y + h * k[2], z + r * k[1] * math.sin(theta))
		end
		if prev then
			for j = 1, n do
				local a = j % n + 1
				m.quad(prev[j], row[j], row[a], prev[a], k[3])
			end
		end
		prev = row
	end
	for j = 2, n - 1 do
		m.tri(prev[1], prev[j + 1], prev[j], seed)
	end
end
local metro = {
	{ 1, 0 },
	{ 1, 0.10, "metal" },
	{ 0.79, 0.13, "ceramic" },
	{ 0.79, 0.53, "glass" },
	{ 0.79, 0.55, "lamp" },
	{ 0.79, 0.70, "blue" },
	{ 0.63, 0.74, "ceramic" },
	{ 0.63, 0.94, "glass" },
	{ 0.31, 1, "gold" },
}
local ice = {
	{ 1, 0 },
	{ 0.96, 0.16, "shale" },
	{ 0.83, 0.36, "blue", 0.02 },
	{ 0.65, 0.74, "glass", 0.09 },
	{ 0.21, 0.94, "chalk", 0.17 },
	{ 0.04, 1, "ceramic", 0.19 },
}
function A.forVenue(theme)
	local art = table.clone(A)
	art.colors = table.clone(A.colors)
	if theme ~= "Copper" then
		local palette = if theme == "Metro"
			then {
				salt = { 63, 80, 100 },
				chalk = { 99, 106, 135 },
				copper = { 48, 65, 87 },
				clay = { 64, 73, 102 },
				shale = { 35, 47, 68 },
				glass = { 37, 90, 120 },
				blue = { 55, 73, 115 },
				lamp = { 87, 234, 251 },
				gold = { 255, 160, 114 },
			}
			else {
				salt = { 201, 226, 235 },
				chalk = { 242, 249, 244 },
				copper = { 145, 184, 202 },
				clay = { 176, 206, 222 },
				shale = { 104, 142, 171 },
				blue = { 103, 167, 193 },
				glass = { 101, 191, 208 },
				oxide = { 87, 121, 145 },
				lamp = { 35, 112, 169 },
				gold = { 239, 142, 46 },
			}
		for key, v in pairs(palette) do
			art.colors[key] = v
		end
		function art.outcrop(t, surface, lite)
			local m = mesh()
			local city = theme == "Metro"
			local levels = if lite
				then (if city
					then { { 1, 0 }, { 0.89, 0.82, "glass" }, { 0.60, 1, "metal" } }
					else { { 1, 0 }, { 0.6, 0.64, "blue" }, { 0.04, 1, "chalk", 0.19 } })
				elseif city then metro
				else ice
			for index, v in ipairs(t.rocks) do
				profile(m, v.x, surface(v.x, v.z) - 3, v.z, v.r, v.h, levels, 8, if city then "metal" else "chalk")
				if city and not lite and index % 2 == 0 then
					local y = surface(v.x, v.z) - 3
					for j = 0, 7 do
						local a = j * math.pi / 4 + 0.17
						local x, z = v.x + v.r * 0.797 * math.cos(a), v.z + v.r * 0.797 * math.sin(a)
						beam(
							m,
							{ x, y + v.h * 0.16, z },
							{ x, y + v.h * 0.49, z },
							1.8,
							2.4,
							if j % 3 == 0 then "gold" else "lamp"
						)
					end
				end
			end
			for i = 1, (if lite then 17 else 47) do
				local a = 2 * math.pi * i / (if lite then 17 else 47)
				local x, z = math.cos(a) * (3050 + 29 * (i % 4)), math.sin(a) * (2250 + 43 * (i % 5))
				profile(
					m,
					x,
					surface(x, z) - 18,
					z,
					if city then 76 + (i * 23) % 131 else 224 + (i * 71) % 193,
					190 + (i * 97) % 440,
					levels,
					if city then 6 else 5,
					if city then "glass" else "chalk"
				)
			end
			return m
		end
	end
	function art.signature(t, surface, existing)
		local m = existing or mesh()
		if theme == "Metro" then
			-- Orbital exchange: one split crown punctuates the skyline; secondary towers repeat the window rhythm.
			local y = surface(230, 130)
			for _, side in ipairs({ -1, 1 }) do
				beam(m, { 230 + side * 81, y - 6, 130 }, { 230 + side * 49, y + 298, 130 }, 37, 50, "glass")
				beam(m, { 230 + side * 49, y + 298, 130 }, { 230 + side * 72, y + 378, 130 }, 16, 20, "ceramic")
				beam(m, { 230 + side * 68, y + 20, 101 }, { 230 + side * 42, y + 294, 101 }, 5, 3, "lamp")
			end
			for j = 0, 11 do
				local a = j * math.pi / 6
				local b = (j + 1) * math.pi / 6
				beam(
					m,
					{ 230 + 91 * math.cos(a), y + 273 + 91 * math.sin(a), 129 },
					{ 230 + 91 * math.cos(b), y + 273 + 91 * math.sin(b), 129 },
					9,
					12,
					"gold"
				)
			end
			-- Twin elevated monorails and alternating bridge piers; clear of all signed race paths.
			for i = -3, 3 do
				local x = i * 175
				local pierY = surface(x, 0)
				beam(m, { x, pierY - 4, -30 }, { x, 155, -18 }, 14, 17, "metal")
				for _, z in ipairs({ -44, 5 }) do
					beam(m, { x - 89, 155, z }, { x + 89, 155, z }, 15, 10, "ceramic")
					beam(m, { x - 89, 158, z - 7 }, { x + 89, 158, z - 7 }, 2, 2, "lamp")
				end
			end
		elseif theme == "Fjord" then
			-- Radio horizon: overlapping wind-carved ranges, with a leaning ice needle and a saddle.
			for i = -4, 4 do
				local x, z = i * 330, -1900 - math.cos(i * 0.72) * 120
				profile(m, x, surface(x, z) - 14, z, 155 + (i % 3) * 52, 185 + math.cos(i * 1.5) * 95, ice, 7, "chalk")
			end
			for i = 1, 3 do
				local x, z = -800 + i * 355, 250 + i * 40
				local y = surface(x, z)
				for _, d in ipairs({ -1, 1 }) do
					beam(m, { x + d * 85, y - 4, z }, { x + d * 57, y + 91, z + 7 }, 30, 38, "glass")
					beam(m, { x + d * 57, y + 91, z + 7 }, { x, y + 135, z + 17 }, 22, 26, "chalk")
				end
			end
		else
			for i = 1, 6 do
				local x, z = -940 + 93 * i, -560 + (i % 2) * 76
				local y = surface(x, z)
				beam(m, { x, y - 1, z }, { x, y + 68, z }, 5, 6, "metal")
				for j = 1, 3 do
					local a = 2 * math.pi * j / 3 + i * 0.27
					beam(
						m,
						{ x, y + 68, z },
						{ x + 26 * math.cos(a), y + 68 + 26 * math.sin(a), z + 3 },
						4,
						2,
						"ceramic"
					)
				end
			end
		end
		return m
	end
	function art.landmarks(t, surface)
		return art.signature(t, surface, A.landmarks(t, surface, theme ~= "Copper"))
	end
	function art.parallax(t, surface)
		local m = mesh()
		for _, path in ipairs(t.mapPaths) do
			for j = 3, #path.rows - 1, 5 do
				local v = path.rows[j]
				local d = if j % 2 == 0 then -1 else 1
				local x, z = v.x - v.dz * path.width * 0.72 * d, v.z + v.dx * path.width * 0.72 * d
				for k = 0, 1 do
					local xx, zz = x + k * v.dx * 7, z + k * v.dz * 7
					beam(
						m,
						{ xx, surface(xx, zz) + 0.55, zz },
						{ xx + v.dx * 3 - v.dz * 2 * d, surface(xx, zz) + 0.60, zz + v.dz * 3 + v.dx * 2 * d },
						1.4,
						0.25,
						if path.cut then "gold" else "ceramic"
					)
				end
			end
		end
		return m
	end
	return art
end
return A
