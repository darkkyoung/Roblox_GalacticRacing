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
	local m = { v = {}, faces = {} }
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
local function beam(m, a, b, width, depth, k)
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
function A.landmarks(t, surface)
	local m = mesh()
	local function B(a, b, w, d, k)
		beam(m, a, b, w, d, k)
	end
	-- Sector portals: freestanding angled pylons, not walls.
	for i, e in ipairs(t.sectors) do
		local p = e.main.rows[1]
		for _, s in ipairs({ -1, 1 }) do
			local function v(off, h, d)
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
		beam(m, { s * 0.62, 0.4, -2.8 }, { s * 0.77, 0.59, -0.7 }, 0.12, 0.1, "gold")
	end
	return m
end
return A
