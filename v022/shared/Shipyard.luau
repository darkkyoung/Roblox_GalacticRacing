-- Local +Z is exhaust, Y up. Each recipe makes a watertight panel set plus
-- a native assembly for clients without an EditableMesh budget.
local S = {}
S.ids = { "Sable", "Iris", "Tern", "Manta", "Vector", "Anvil" }
-- The same socket coordinates drive the rotor, the flame and the wake.
S.sockets = {
	Sable = { 1.91, 3.78 },
	Iris = { 0.91, 4.24 },
	Tern = { 2.57, 3.11 },
	Manta = { 1.68, 2.90 },
	Vector = { 1.50, 3.46 },
	Anvil = { 1.82, 3.72 },
}
local liveries = {
	Sable = { { 234, 238, 226 }, { 255, 161, 28 }, { 69, 240, 255 } },
	Iris = { { 209, 29, 54 }, { 255, 101, 64 }, { 255, 195, 120 } },
	Tern = { { 35, 85, 215 }, { 255, 184, 34 }, { 97, 224, 255 } },
	Manta = { { 32, 173, 162 }, { 142, 255, 202 }, { 97, 252, 222 } },
	Vector = { { 187, 226, 38 }, { 239, 247, 207 }, { 175, 252, 75 } },
	Anvil = { { 78, 100, 122 }, { 255, 108, 28 }, { 255, 150, 62 } },
}
-- Sections run nose to exhaust. All forms use the same vertices for the
-- triangle mesh, the part renderer and the baked hangar lighting pass.
local design = {
	Sable = { 5.34, 0.47, 1.03, -3.68, 0.73, 2.97, 1.33, 3.49, 0.84 },
	Iris = { 5.85, 0.13, 0.79, -2.1, 0.57, 2.29, 2.34, 3.87, 1.34 },
	Tern = { 4.78, 0.61, 0.93, -3.07, 0.64, 3.56, -0.92, 2.83, 0.75 },
	Manta = { 4.64, 0.27, 1.18, -2.6, 0.72, 3.78, 0.56, 3.12, 0.28 },
	Vector = { 5.8, 0.17, 0.82, -4.24, 0.55, 2.76, 3.27, 4.09, 1.46 },
	Anvil = { 4.43, 0.86, 1.22, -3.85, 0.83, 3.29, 1.28, 3.47, 1.12 },
}
function S.ship(id)
	local liver = liveries[id]
	local nose, tip, beam, prow, pod, span, sweep, stern, fin = table.unpack(design[id])
	local offset, tail = table.unpack(S.sockets[id])
	local colors = {
		enamel = liver[1],
		gold = liver[2],
		lamp = liver[3],
		glass = { 22, 49, 69 },
		rim = { 58, 104, 117 },
		carbon = { 32, 40, 51 },
		dark = { 13, 18, 26 },
		alloy = { 117, 134, 146 },
		silver = { 188, 196, 194 },
		ceramic = { 213, 213, 200 },
		porcelain = { 238, 237, 222 },
		hot = { 202, 246, 253 },
		tail = { 255, 56, 34 },
	}
	local m = { colors = colors, v = {}, faces = {}, native = {} }
	local function point(x, y, z)
		table.insert(m.v, { x, y, z })
		return #m.v
	end
	local function tri(mat, a, b, c)
		table.insert(m.faces, { a, b, c, mat })
	end
	local function quad(mat, a, b, c, d)
		tri(mat, a, b, c)
		tri(mat, a, c, d)
	end
	-- Chamfered five-sided axial sections with separate lower cladding.
	local function body(stations, mat, edge, lower)
		local first, previous
		for _, p in ipairs(stations) do
			local z, x, w, h, b, k = table.unpack(p)
			local q = k or 0.65
			local ring = {
				point(x - w * q, h, z),
				point(x + w * q, h, z),
				point(x + w, h * 0.57 + b * 0.43, z),
				point(x + w * 0.83, b, z),
				point(x - w * 0.83, b, z),
				point(x - w, h * 0.57 + b * 0.43, z),
			}
			if previous then
				for i = 1, 6 do
					local j = i % 6 + 1
					quad(
						if i == 1 then mat elseif i == 2 or i == 6 then edge else lower,
						previous[i],
						ring[i],
						ring[j],
						previous[j]
					)
				end
			else
				first = ring
			end
			previous = ring
		end
		for i = 2, 5 do
			tri(edge, first[1], first[i], first[i + 1])
			tri(lower, previous[1], previous[i + 1], previous[i])
		end
	end
	-- Aligned fittings use one native part each, including axially oriented engine collars.
	local function fitting(kind, mat, a, b, w, h)
		local x, y, z = b[1] - a[1], b[2] - a[2], b[3] - a[3]
		local r = math.sqrt(x * x + z * z)
		local l = math.sqrt(x * x + y * y + z * z)
		local ux, uz = z / r, -x / r
		local vx, vy, vz = uz * y / l, r / l, -ux * y / l
		local rings = {}
		local count = if kind == "Cylinder" then 16 else 4
		local begin = #m.faces
		for _, p in ipairs({ a, b }) do
			local ring = {}
			for j = 0, count - 1 do
				local angle = 2 * math.pi * (j + 0.5) / count
				local size = if count == 4 then 0.70710678 else 0.5
				local u, v = math.cos(angle) * w * size, math.sin(angle) * h * size
				table.insert(ring, point(p[1] + ux * u + vx * v, p[2] + vy * v, p[3] + uz * u + vz * v))
			end
			table.insert(rings, ring)
		end
		local f, g = rings[1], rings[2]
		for i = 1, count do
			local j = i % count + 1
			quad(mat, f[i], f[j], g[j], g[i])
		end
		for i = 2, count - 1 do
			tri(mat, f[1], f[i + 1], f[i])
			tri(mat, g[1], g[i], g[i + 1])
		end
		table.insert(m.native, { kind, mat, a, b, w, h, begin + 1, #m.faces })
	end
	local function strip(mat, a, b, w, h)
		fitting("Block", mat, a, b, w, h)
	end
	-- Keel, ceramic fairing, tinted canopy and spine.
	body({
		{ -nose, 0, tip, -0.08, -0.23 },
		{ -1.34, 0, beam, 0.41, -0.55 },
		{ 1.18, 0, beam * 1.05, 0.52, -0.58 },
		{
			stern,
			0,
			beam * 0.54,
			0.12,
			-0.26,
		},
	}, "enamel", "enamel", "carbon")
	body({
		{ -1.86, 0, 0.29, 0.37, 0.26 },
		{ -0.45, 0, beam * 0.69, 0.98, 0.32 },
		{ 0.58, 0, beam * 0.71, 1.08, 0.41 },
		{ 1.76, 0, beam * 0.54, 0.65, 0.27 },
		{ 2.46, 0, 0.31, 0.38, 0.21 },
	}, "glass", "rim", "dark")
	strip("gold", { 0, -0.048, -nose + 0.02 }, { 0, 0.38, -1.68 }, tip * 0.52, 0.035)
	strip("dark", { 0, 0.99, -0.42 }, { 0, 1.094, 0.58 }, 0.075, 0.045)
	strip("gold", { 0, 1.096, 0.58 }, { 0, 0.663, 1.76 }, 0.086, 0.04)
	strip("dark", { 0, 0.657, 1.76 }, { 0, 0.14, stern }, 0.46, 0.08)
	strip("tail", { -0.37, 0.035, stern + 0.025 }, { 0.37, 0.035, stern + 0.025 }, 0.065, 0.095)
	for side = -1, 1, 2 do
		local function x(v)
			return side * v
		end
		local sx = x(offset)
		local frontX = x(if id == "Iris" then 1.13 elseif id == "Tern" then 2.09 else offset * 0.88)
		local mount = if id == "Iris" then 1.38 else offset
		local wingRoot = if id == "Manta" then -2.94 elseif id == "Tern" then -2.27 else -1.32
		local wingTip = if id == "Manta" then 1.64 elseif id == "Anvil" then 1.57 else 0.63
		-- Swept blades, accent spar, inset carbon understructure.
		local a = point(x(0.55), 0.05, wingRoot)
		local b = point(x(span), 0.16, sweep)
		local c = point(x(span - 0.08), 0.22, sweep + wingTip)
		local d = point(x(0.59), 0.06, stern - 0.24)
		if side > 0 then
			quad("enamel", d, c, b, a)
		else
			quad("enamel", a, b, c, d)
		end
		strip("carbon", { x(0.54), -0.015, wingRoot }, { x(span), 0.085, sweep }, 0.19, 0.13)
		strip("gold", { x(0.52), 0.082, wingRoot + 0.08 }, { x(span), 0.18, sweep + 0.08 }, 0.085, 0.053)
		strip("carbon", { x(0.59), 0.015, stern - 0.24 }, { x(span - 0.08), 0.177, sweep + wingTip }, 0.17, 0.112)
		strip("lamp", { x(span), 0.177, sweep }, { x(span - 0.08), 0.24, sweep + wingTip }, 0.096, 0.064)
		strip("carbon", { x(0.31), -0.18, -0.28 }, { x(mount), -0.16, 0.25 }, 0.92, 0.27)
		strip("alloy", { x(0.37), -0.14, 1.33 }, { x(mount), -0.14, 1.52 }, 0.53, 0.32)
		-- Engine pods. Sweep, width and cowling profile vary by chassis.
		local p = if id == "Vector" or id == "Iris" then 0.17 else 0.49
		body({
			{ prow, frontX, pod * p, -0.03, -0.22 },
			{ -0.67, sx, pod, 0.39, -0.48 },
			{ tail - 1.04, sx, pod * 0.96, 0.48, -0.59 },
			{ tail - 0.41, sx, pod * 0.86, 0.27, -0.52 },
		}, "enamel", "ceramic", "carbon")
		strip("gold", { frontX, 0.007, prow + 0.02 }, { sx, 0.422, -0.67 }, pod * 0.23, 0.042)
		strip("gold", { sx, 0.424, -0.67 }, { sx, 0.511, tail - 1.06 }, pod * 0.23, 0.042)
		strip("dark", { frontX, -0.116, prow - 0.008 }, { frontX, -0.09, prow + 0.068 }, pod * p * 1.45, 0.132)
		strip("hot", { frontX, -0.084, prow - 0.036 }, { frontX, -0.084, prow - 0.007 }, pod * p * 1.2, 0.044)
		strip("carbon", { sx + x(pod * 0.93), 0.19, -0.52 }, { sx + x(pod * 0.89), 0.235, tail - 1.04 }, 0.112, 0.095)
		for j = 0, 4 do
			local z = 0.08 + j * 0.18
			local y = 0.412 + (z + 0.67) * 0.09 / (tail - 0.37)
			strip("dark", { sx + x(pod * 0.19), y, z }, { sx + x(pod * 0.57), y, z + 0.08 }, 0.086, 0.034)
		end
		-- Canted rudders with a split gold edge and floating tail lamps.
		local root = tail - 1.44
		local xx = sx + x(pod * 0.4)
		local outer = xx + x(fin * 0.32)
		local r1 = point(xx, 0.35, root)
		local r2 = point(outer, 0.36 + fin, tail - 0.37)
		local r3 = point(outer, 0.34 + fin, tail + 0.08)
		local r4 = point(xx, 0.3, tail - 0.43)
		quad("carbon", r1, r2, r3, r4)
		strip("gold", { outer, 0.36 + fin, tail - 0.37 }, { outer, 0.34 + fin, tail + 0.08 }, 0.071, 0.065)
		strip("alloy", { xx, 0.35, root }, { outer, 0.36 + fin, tail - 0.37 }, 0.076, 0.055)
		strip(
			"tail",
			{ sx - x(pod * 0.48), 0.347, tail - 0.47 },
			{ sx + x(pod * 0.46), 0.347, tail - 0.47 },
			0.092,
			0.074
		)
		for _, v in ipairs({
			{ "dark", -0.77, -0.32, 1.77 },
			{ "alloy", -0.36, -0.23, 1.6 },
			{ "gold", -0.23, -0.15, 1.53 },
			{ "carbon", -0.15, -0.035, 1.44 },
			{ "lamp", -0.035, 0.01, 1.2 },
			{ "dark", 0.01, 0.029, 0.88 },
			{ "hot", 0.029, 0.043, 0.61 },
		}) do
			fitting("Cylinder", v[1], { sx, -0.12, tail + v[2] }, { sx, -0.12, tail + v[3] }, pod * v[4], pod * v[4])
		end
		strip("silver", { x(tip * 0.88), -0.099, -nose }, { x(beam * 0.89), 0.12, -1.43 }, 0.063, 0.042)
		strip("gold", { x(beam * 0.88), 0.28, -0.99 }, { x(beam * 0.88), 0.305, 0.7 }, 0.049, 0.047)
		if id == "Tern" or id == "Anvil" then
			strip("carbon", { x(0.69), 0.43, 0.98 }, { x(span - 0.23), 0.65, 1.89 }, 0.53, 0.11)
			strip("gold", { x(0.69), 0.50, 1.12 }, { x(span - 0.23), 0.72, 2.03 }, 0.09, 0.042)
		end
	end
	return m
end
-- Far native rivals, derived from the same prow, pod axes, span, livery and exhaust centres.
function S.distant(id)
	local nose, _, beam, prow, pod, span, sweep, stern, fin = table.unpack(design[id])
	local offset, tail = table.unpack(S.sockets[id])
	local color = liveries[id]
	local pieces = {}
	local function add(mat, a, b, w, h)
		table.insert(pieces, { "Block", mat, a, b, w, h, 1, 0 })
	end
	add("enamel", { 0, -0.11, -nose }, { 0, 0, stern }, beam * 1.45, 0.72)
	add("glass", { 0, 0.52, -1.12 }, { 0, 0.65, 1.58 }, beam, 0.71)
	for side = -1, 1, 2 do
		local x = side * offset
		add("enamel", { x, -0.11, prow }, { x, -0.09, tail }, pod * 1.8, 0.85)
		add("gold", { x, 0.34, prow }, { x, 0.36, tail }, pod * 0.45, 0.09)
		add("enamel", { 0, 0.01, 0.25 }, { span * side, 0.1, sweep + 0.33 }, 1.44, 0.22)
		add("carbon", { x, 0.27, tail - 1.04 }, { x + side * fin * 0.32, fin + 0.34, tail }, 0.1, 0.55)
		add("lamp", { x, -0.12, tail }, { x, -0.12, tail + 0.06 }, pod * 1.42, 0.53)
	end
	return {
		native = pieces,
		faces = {},
		colors = {
			enamel = color[1],
			gold = color[2],
			lamp = color[3],
			glass = { 22, 49, 69 },
			carbon = { 32, 40, 51 },
		},
	}
end
return S
