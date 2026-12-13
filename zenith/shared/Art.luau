-- Zenith • original course scenery and homologated craft. All coordinates in studs; no external asset IDs.
local A = { tileSize = 480, tileSteps = 3 }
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
	local map = { dives = t.dives }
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
	-- This course set's launches are aligned with the X axis. Split their
	-- columns identically in every Z tile to avoid cracks without refining
	-- the rest of the world. Keep a small interpolation allowance.
	local cols = {}
	for i = 0, nx - 1 do
		local n = 1
		local x = x0 + i * step
		for _, d in pairs(grid.dives or {}) do
			local u = (x + step * 0.5 - d.x) * d.dx
			if u >= -step * 0.5 and u <= d.span + step * 0.5 then
				n = math.ceil(step / 20)
			end
		end
		for k = 0, n - 1 do
			table.insert(cols, x + k * step / n)
		end
	end
	table.insert(cols, x0 + nx * step)
	local ids = {}
	for i, x in ipairs(cols) do
		ids[i] = {}
		for j = 0, nz do
			local z = z0 + j * step
			local allowance = math.clamp((step / 96) ^ 2 * 1.4, 0.4, 1.4)
			for _, d in pairs(grid.dives or {}) do
				local u = (x - d.x) * d.dx
				if u > -1210 and u < d.span + step and math.abs(z - d.z) < 940 then
					allowance += if u >= -step and u <= d.span + step then 1.5 else 1.0
				end
			end
			ids[i][j] = m.vtx(x, surface(x, z) - allowance, z)
		end
	end
	for i = 1, #cols - 1 do
		for j = 0, nz - 1 do
			local x, z = (cols[i] + cols[i + 1]) / 2, z0 + (j + 0.5) * step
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
	end
	local city, ice = theme == "Metro", theme == "Fjord"
	art.colors.sunlit = if city then { 252, 116, 158 } elseif ice then { 254, 119, 45 } else { 255, 198, 87 }
	art.colors.frost = if city then { 139, 173, 219 } elseif ice then { 158, 223, 236 } else { 255, 202, 143 }
	art.colors.ridge = if city then { 35, 46, 76 } elseif ice then { 68, 108, 149 } else { 122, 61, 54 }
	art.colors.strata = if city then { 77, 101, 151 } elseif ice then { 47, 141, 169 } else { 222, 127, 70 }
	art.colors.deep = if city then { 18, 32, 56 } elseif ice then { 47, 83, 122 } else { 82, 44, 55 }

	-- Art is laid out in the moving frame of the route, so a traversal of a
	-- bend reveals a layered silhouette. Only the gate's clear aperture spans it.
	local function frame(p, y)
		return function(u, h, w)
			return { p.x - p.dz * u + p.dx * (w or 0), y + h, p.z + p.dx * u + p.dz * (w or 0) }
		end
	end
	local function hoop(m, v, cx, cy, cz, r, band, mat, lean, segments)
		local previous
		for j = 0, segments do
			local a = math.pi * 2 * j / segments
			local q = v(cx + r * math.cos(a), cy + r * math.sin(a), cz + (lean or 0) * math.sin(a))
			if previous then
				beam(m, previous, q, band, band, mat)
			end
			previous = q
		end
	end
	local function gate(m, p, y, start, split)
		local v = frame(p, y)
		local w = (p.edge or 57) + 6
		for _, k in ipairs({ -1, 1 }) do
			local signal = if split then "gold" else "lamp"
			beam(m, v(k * (w + 12), -16), v(k * w, 30), 5, 9, "metal")
			beam(m, v(k * (w + 8), 7, -5), v(k * (w + 3), 26, -5), 1.5, 2.5, signal)
			beam(m, v(k * w, 30), v(k * (w - 15), 38), 5, 8, "ceramic")
			beam(m, v(k * (w - 13), 37), v(k * (w - 25), 37), 2.8, 2.8, signal)
			if start then
				beam(m, v(k * (w - 16), 38), v(0, 38), 8, 6, "metal")
				beam(m, v(k * (w - 9), 34, -1), v(k * 8, 34, -1), 2, 1.25, "lamp")
				for col = 0, 5 do
					local slot = k * (3.5 + col * 7)
					local even = (col + (if k == 1 then 0 else 1)) % 2 == 0
					beam(
						m,
						v(slot - 3.43, 39.4, -4.1),
						v(slot + 3.43, 39.4, -4.1),
						0.6,
						2.7,
						if even then "ceramic" else "ink"
					)
					beam(
						m,
						v(slot - 3.43, 36.6, -4.1),
						v(slot + 3.43, 36.6, -4.1),
						0.6,
						2.7,
						if even then "ink" else "ceramic"
					)
				end
			end
		end
	end
	-- Solar iris. The angled plane of the ring reads edge-on as the pilot passes.
	local function collector(m, v, side, anchor)
		local x = side * anchor
		beam(m, v(x, -68), v(x, 162), 17, 17, "metal")
		beam(m, v(x - side * 48, -55), v(x, 145), 7, 9, "oxide")
		hoop(m, v, x, 185, 0, 91, 7, "sunlit", 41, 24)
		hoop(m, v, x, 185, 0, 43, 5, "frost", 19, 12)
		for j = 0, 11 do
			local a = j * math.pi / 6
			local c, s = math.cos(a), math.sin(a)
			beam(
				m,
				v(x + 19 * c, 185 + 19 * s, -17),
				v(x + 87 * c, 185 + 87 * s, 39 * s),
				19,
				5,
				if j % 3 == 0 then "ceramic" else "glass"
			)
		end
		beam(m, v(x, 185, -23), v(x, 185, 6), 22, 22, "lamp")
	end
	-- Air train crossing and luminous dual-mast interchange.
	local function monorail(m, v, side, anchor)
		for _, s in ipairs({ -1, 1 }) do
			local x = anchor * s
			beam(m, v(x, -68), v(x, 114), 14, 21, "metal")
			beam(m, v(x, 49), v(x - s * 45, 110), 8, 11, "ceramic")
			beam(m, v(x, 110), v(x + s * 90, 110), 23, 8, "metal")
			beam(m, v(x, 105), v(x + s * 90, 105), 7, 2, "sunlit")
		end
		beam(m, v(-anchor, 110), v(anchor, 110), 23, 8, "metal")
		beam(m, v(-anchor, 105), v(anchor, 105), 6, 2, "lamp")
		for j = -2, 2 do
			local u = side * 74 + j * 50
			beam(m, v(u - 24, 124), v(u + 24, 124), 18, 19, "ceramic")
			beam(m, v(u - 24, 124), v(u + 24, 124), 19, 9, "glass")
			beam(m, v(u - 23, 119, -10), v(u + 23, 119, -10), 1, 1, "sunlit")
			for k = -2, 2 do
				beam(m, v(u + k * 8, 124, -10), v(u + k * 8 + 6, 124, -10), 0.6, 4, "lamp")
			end
		end
		for _, k in ipairs({ -1, 1 }) do
			local x = anchor * side
			beam(m, v(x + k * 45, 107), v(x + k * 27, 296), 24, 35, "blue")
			beam(m, v(x + k * 43, 120, -19), v(x + k * 27, 295, -19), 4, 3, "lamp")
			beam(m, v(x + k * 27, 296), v(x + k * 76, 382), 20, 16, "ceramic")
		end
		hoop(m, v, anchor * side, 290, -29, 77, 7, "sunlit", 0, 18)
	end
	-- Eroded translucent-colour arch with a steel suspended observatory.
	local function serac(m, v, side, anchor)
		for _, s in ipairs({ -1, 1 }) do
			local w = anchor * s
			for j = 0, 3 do
				local z = j * 21 - 24
				local h = 86 + 19 * math.sin(j * 3 + s)
				beam(
					m,
					v(w + j * s * 9, -65, z),
					v(w - s * 37, h, z - 21),
					28,
					34,
					if j % 2 == 0 then "strata" else "glass"
				)
				beam(m, v(w - s * 37, h, z - 21), v(0, 148, z - 25), 25, 24, if j % 2 == 0 then "frost" else "chalk")
			end
			for j = 0, 4 do
				local x = w * (0.56 - j * 0.1)
				beam(m, v(x, 125, -43), v(x - s * 12, 73 + 20 * math.cos(j * 5), -43), 7, 7, "frost")
			end
		end
		beam(m, v(-57, 157, -20), v(57, 157, -20), 32, 14, "deep")
		beam(m, v(-52, 159, -20), v(52, 159, -20), 33, 4, "sunlit")
		beam(m, v(0, 160, -20), v(side * 2, 221, -20), 4, 4, "ceramic")
		hoop(m, v, 0, 199, -20, 21, 3, "metal", 15, 10)
	end
	local setpiece = if city then monorail elseif ice then serac else collector
	function art.landmarks(t, surface)
		local m = mesh()
		for i, e in ipairs(t.sectors) do
			local p = e.main.rows[1]
			gate(m, p, surface(p.x, p.z), i == 1, e.cut ~= nil)
			if i == 1 or t.dives and t.dives[i] or i == #t.sectors - 1 then
				local q = t.atLane(e.main, math.min(396, e.main.len * 0.23))
				setpiece(
					m,
					frame(q, surface(q.x, q.z)),
					if i % 2 == 0 then -1 else 1,
					if city then 214 elseif ice then 199 else 270
				)
			end
		end
		return m
	end
	function art.signature(t, surface)
		return art.landmarks(t, surface)
	end
	-- Alternating lighting rigs on the outside of each road. Reject a placement
	-- if its footprint would encroach on the other lane during a split or merge.
	function art.parallax(t, surface)
		local m = mesh()
		for i, e in ipairs(t.sectors) do
			if not e.cut then
				local last = -500
				for j, p in ipairs(e.main.rows) do
					if
						j > 2
						and j < #e.main.rows - 1
						and p.s - last >= 134
						and p.roadKind ~= "Tunnel"
						and p.roadKind ~= "Canyon"
					then
						last = p.s
						local k = if math.floor(last / 145 + i) % 2 == 0 then -1 else 1
						local w = (p.edge or 73) + 11
						local v = frame(p, surface(p.x, p.z))
						local h = if p.roadKind == "Bridge" then 11 else 17
						beam(m, v(k * w, -10), v(k * w, h), 1.5, 3, "metal")
						beam(m, v(k * w, h), v(k * (w - 4), h + 3), 1.5, 3, "ceramic")
						beam(m, v(k * (w - 4), h + 3), v(k * (w - 7), h + 3), 1.3, 1.4, "lamp")
						if h == 17 and j % 2 == 0 then
							beam(m, v(k * (w + 2), 7), v(k * (w + 2), 15), 1.5, 2, "sunlit")
						end
					end
				end
			end
		end
		return m
	end
	art.beacons = art.parallax
	-- A long-range skyline, always outside playable extents. The city has lit
	-- antennae and stacked cantilevers, the glacier has folded ridges, and
	-- the mesas carry thin contrasting sediment bands.
	function art.skyline(t)
		local m = mesh()
		for side = 1, 4 do
			local sign = if side % 2 == 1 then 1 else -1
			local dx, dz = t.geo.extentX, t.geo.extentZ
			for j = 0, 16 do
				local i = side * 17 + j
				local offset = 297 + (i * 119) % 350
				local x = if side < 3 then (j / 8 - 1) * dx else sign * (dx + offset)
				local z = if side < 3 then sign * (dz + offset) else (j / 8 - 1) * dz
				local h = 210 + (i * 193) % 605
				local w = if city then 100 + (i * 41) % 170 else 325 + (i * 79) % 285
				local a = math.sin(i * 3.4)
				local v = frame({ x = x, z = z, dx = math.cos(a), dz = math.sin(a) }, 0)
				if city then
					beam(m, v(0, -260), v(0, h), w, w, "ridge")
					beam(m, v(0, h), v(0, h + 57), w * 0.73, w * 0.73, "strata")
					beam(m, v(0, h - 73), v(0, h - 66), w + 2, w + 2, if j % 4 == 0 then "sunlit" else "lamp")
					beam(m, v(0, h + 38), v(0, h + 121), 8, 8, "ceramic")
				elseif ice then
					beam(m, v(0, -236), v(w * 0.4, h * 0.69), w, w, "ridge")
					beam(m, v(w * 0.03, -186), v(w * 0.53, h * 0.96), w * 0.46, w * 0.63, "clay")
					beam(m, v(w * 0.18, h * 0.22), v(w * 0.61, h), w * 0.22, w * 0.55, "chalk")
				else
					beam(m, v(0, -276), v(0, h * 0.71), w, w, "ridge")
					beam(m, v(0, h * 0.70), v(0, h * 0.76), w * 0.95, w * 0.97, "strata")
					beam(m, v(0, h * 0.75), v(0, h), w * 0.76, w * 0.73, "copper")
				end
			end
		end
		return m
	end

	function art.outcrop(t, surface, nearOnly)
		local m = if nearOnly then mesh() else art.skyline(t)
		for _, r in ipairs(t.rocks) do
			local y = surface(r.x, r.z)
			local hazard = r.id == "Needle"
			local profile = if hazard
				then {
					{ 1, -0.46 },
					{ 1, 0.18, "deep" },
					{ 1, 0.27, "sunlit" },
					{ 0.98, 0.45, "metal" },
					{
						0.96,
						0.51,
						"sunlit",
					},
					{
						0.56,
						1,
						"ink",
					},
				}
				elseif city then {
					{ 1, -1 },
					{ 1, 0.26, "metal" },
					{ 0.9, 0.31, "ceramic" },
					{ 0.9, 0.73, "glass" },
					{ 0.89, 0.77, "lamp" },
					{ 0.66, 1, "blue" },
				}
				elseif ice then {
					{ 1, -1 },
					{ 1, 0.11, "ridge" },
					{ 0.78, 0.38, "strata" },
					{ 0.52, 0.76, "glass" },
					{ 0.17, 0.92, "frost" },
					{ 0.04, 1, "chalk" },
				}
				else {
					{ 1, -1 },
					{ 1, 0.29, "oxide" },
					{ 0.91, 0.33, "frost" },
					{ 0.87, 0.60, "ridge" },
					{ 0.98, 0.72, "strata" },
					{ 0.78, 1, "clay" },
				}
			local prev
			for k, lv in ipairs(profile) do
				local row = {}
				for j, p in ipairs(r.ring) do
					local spread = lv[1]
					local uplift = if k > 2 and not hazard and not city then 0.047 * r.h * math.sin(j * 9 + r.x) else 0
					local drift = if ice and k > 2 and not hazard then 0.10 * r.r * (k - 2) else 0
					row[j] =
						m.vtx(r.x + spread * (p.x - r.x) + drift, y + r.h * lv[2] + uplift, r.z + spread * (p.z - r.z))
				end
				if prev then
					for j = 1, 8 do
						local n = j % 8 + 1
						m.quad(prev[j], row[j], row[n], prev[n], lv[3])
					end
				end
				prev = row
			end
			for j = 2, 7 do
				m.tri(prev[1], prev[j + 1], prev[j], if hazard then "sunlit" elseif ice then "chalk" else "clay")
			end
		end
		return m
	end
	return art
end
return A
