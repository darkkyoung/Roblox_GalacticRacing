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
local function make(id)
	local l = assert(liveries[id], id)
	local m = {
		v = {},
		faces = {},
		native = {},
		parts = {},
		colors = {
			enamel = l[1],
			gold = l[2],
			lamp = l[3],
			alloy = { 137, 155, 172 },
			porcelain = { 233, 239, 241 },
			carbon = { 33, 44, 59 },
			void = { 10, 16, 26 },
			glass = { 23, 63, 88 },
			hot = { 219, 248, 255 },
			tail = { 255, 46, 54 },
		},
	}
	local function primitive(kind, mat, a, b, w, h, roll)
		table.insert(m.native, { kind, mat, a, b, w, h, roll or 0 })
	end
	local label = "Monocoque"
	local function section(name)
		label = name
	end
	local function point(x, y, z)
		table.insert(m.v, { x, y, z })
		return #m.v
	end
	local function tri(a, b, c, mat)
		table.insert(m.faces, { a, b, c, mat, label })
	end
	local function close(rings, mat)
		local n = #rings[1]
		for k = 2, #rings do
			local a, b = rings[k - 1], rings[k]
			for i = 1, n do
				local j = i % n + 1
				tri(a[i], a[j], b[j], mat)
				tri(a[i], b[j], b[i], mat)
			end
		end
		local a, b = rings[1], rings[#rings]
		for j = 2, n - 1 do
			tri(a[1], a[j + 1], a[j], mat)
			tri(b[1], b[j], b[j + 1], mat)
		end
		table.insert(m.parts, { label, mat, #m.faces - 2 * n * #rings + 5, #m.faces })
	end
	-- Section format: station Z, half-span, half-height, centre Y, centre X.
	-- Eight-sided chine or sixteen-sided rolled profile.
	local function loft(mat, rows, style, compact)
		local rings = {}
		local round = style == "round" or style == "bubble"
		for i, r in ipairs(rows) do
			local z, w, h, y, x = r[1], r[2], r[3], r[4] or 0, r[5] or 0
			local ids = {}
			if round then
				for j = 0, 15 do
					local a = j * math.pi / 8
					table.insert(ids, point(x + w * math.cos(a), y + h * math.sin(a), z))
				end
			else
				local c = if style == "square" then 0.84 else 0.64
				for _, p in ipairs({
					{ 1, 0.43 },
					{ c, 1 },
					{ -c, 1 },
					{ -1, 0.43 },
					{ -1, -0.48 },
					{ -0.74, -1 },
					{
						0.74,
						-1,
					},
					{
						1,
						-0.48,
					},
				}) do
					table.insert(ids, point(x + w * p[1], y + h * p[2], z))
				end
			end
			table.insert(rings, ids)
			if i > 1 and compact ~= false and style ~= "bubble" then
				local a = rows[i - 1]
				local kind = if round then "Cylinder" else "Block"
				local ax, ay = a[5] or 0, a[4] or 0
				local u, v = a[2] + w, a[3] + h
				if not round and a[3] < h * 0.48 then
					kind = "Wedge"
					v = 2 * h
				end
				primitive(kind, mat, { ax, ay, a[1] }, { x, y, z }, u, v)
			end
		end
		if style == "bubble" then
			local r = rows[3]
			primitive("Ball", mat, { 0, r[4], rows[1][1] }, { 0, r[4], rows[#rows][1] }, 2 * r[2], 2 * r[3])
		end
		close(rings, mat)
	end
	-- A flat cut panel running between arbitrary stations.
	local function strip(mat, a, b, w, h, fine)
		local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
		local horiz = math.sqrt(dx * dx + dz * dz)
		local len = math.sqrt(horiz * horiz + dy * dy)
		local rx, rz = dz / horiz, -dx / horiz
		local ux, uy, uz = rz * dy / len, horiz / len, -rx * dy / len
		local rings = {}
		for i, p in ipairs({ a, b }) do
			local row = {}
			for _, s in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
				local x, y = s[1] * w * 0.5, s[2] * h * 0.5
				table.insert(row, point(p[1] + x * rx + y * ux, p[2] + y * uy, p[3] + x * rz + y * uz))
			end
			rings[i] = row
		end
		close(rings, mat)
		if not fine or label == "Race trim" then
			primitive("Block", mat, a, b, w, h)
		end
	end
	-- Planform cut from solid stock. Convex outline in x/z, optional dihedral.
	local function foil(mat, side, outline, h)
		local signed = 0
		for i, p in ipairs(outline) do
			local q = outline[i % #outline + 1]
			signed += side * (p[1] * q[2] - q[1] * p[2])
		end
		local rings = { {}, {} }
		for i = 1, #outline do
			local p = outline[if signed < 0 then i else #outline - i + 1]
			for j = 1, 2 do
				table.insert(rings[j], point(side * p[1], p[3] + (j - 1.5) * h, p[2]))
			end
		end
		close(rings, mat)
		-- Native path uses matched wedges across the full outline.
		for i = 2, #outline - 1 do
			local row = rings[2]
			table.insert(m.native, { "Panel", mat, m.v[row[1]], m.v[row[i]], m.v[row[i + 1]], h })
		end
	end
	local function lens(mat, x, y, z1, z2, w, h, kind, compact)
		loft(mat, { { z1, w, h, y, x }, { z2, w, h, y, x } }, kind or "round", compact)
	end
	local function canopy(z, k, w, h, y)
		section("Flight deck")
		local function shape(pad, offset)
			local r = {}
			for _, p in ipairs({
				{ -1, 0.14, 0.08, -0.08 },
				{ -0.54, 0.76, 0.62, 0.15 },
				{ -0.04, 1, 1, 0.29 },
				{
					0.59,
					0.85,
					0.84,
					0.25,
				},
				{
					1,
					0.54,
					0.32,
					0.04,
				},
			}) do
				table.insert(r, { z + p[1] * k, w * p[2] + pad, h * p[3], y + p[4] * h + offset })
			end
			return r
		end
		loft("carbon", shape(0.097, -0.08), "bubble")
		local glass = shape(0, 0)
		loft("glass", glass, "bubble")
		for _, s in ipairs({ -1, 1 }) do
			strip("alloy", { s * w * 0.18, y, z - k }, { s * w * 0.99, y + 0.08, z }, 0.067, 0.07)
			strip("carbon", { s * w * 0.99, y + 0.08, z }, { s * w * 0.61, y, z + k }, 0.095, 0.10)
			strip(
				"porcelain",
				{ s * w * 0.75, y + h * 0.44, z - k * 0.54 },
				{ s * w * 0.93, y + h * 0.69, z - 0.04 * k },
				0.036,
				0.033,
				true
			)
		end
		local band = glass[4]
		loft("carbon", {
			{ band[1] - 0.05, band[2] + 0.032, band[3] + 0.034, band[4] },
			{
				band[1] + 0.042,
				band[2] + 0.032,
				band[3] + 0.034,
				band[4],
			},
		}, "round", false)
	end
	local function louvers(y, z, w, n, dy)
		section("Cooling")
		strip("void", { 0, y, z - 0.1 }, { 0, y + dy * (n - 1), z + 0.177 * n }, w + 0.075, 0.08)
		for i = 0, n - 1 do
			strip(
				if i == 0 then "gold" else "alloy",
				{ -w / 2, y + 0.052 + i * dy, z + i * 0.177 },
				{ w / 2, y + 0.052 + i * dy, z + i * 0.177 },
				0.088,
				0.062
			)
		end
	end
	local function lightbar(y, z, w)
		section("Tail")
		strip("void", { -w, y, z }, { w, y, z }, 0.17, 0.27)
		strip("tail", { -w * 0.89, y, z + 0.094 }, { w * 0.89, y, z + 0.094 }, 0.044, 0.078)
		for _, s in ipairs({ -1, 1 }) do
			strip("hot", { s * w * 0.62, y, z + 0.12 }, { s * w * 0.83, y, z + 0.12 }, 0.024, 0.046, true)
		end
	end
	local function turbine(s, r, ratio, style)
		local x, z = s * S.sockets[id][1], S.sockets[id][2]
		local y, h = -0.12, r * ratio
		local shape = style or "round"
		section(if s < 0 then "Port drive" else "Starboard drive")
		local function ring(mat, a, b, ra, rb, detail)
			loft(mat, { { z + a * r, ra * r, ra * h, y, x }, { z + b * r, rb * r, rb * h, y, x } }, shape, detail)
		end
		ring("carbon", -2.3, -0.68, 0.83, 1.07)
		ring("alloy", -1.43, -1.30, 1.02, 1.04)
		ring("gold", -1.17, -0.94, 1.06, 1.09)
		ring("void", -0.68, -0.27, 1.07, 0.93)
		ring("alloy", -0.41, -0.18, 0.997, 0.985)
		ring("carbon", -0.18, -0.11, 0.985, 0.9)
		ring("void", -0.11, -0.08, 0.88, 0.87, false)
		ring("lamp", -0.08, -0.045, 0.77, 0.75)
		ring("void", -0.045, -0.026, 0.59, 0.60)
		ring("hot", -0.026, 0, 0.43, 0.37)
		if shape == "round" then
			for i = 0, 11 do
				local a = math.pi * i / 6
				local function q(scale, d)
					return { x + math.cos(a) * scale * r, y + math.sin(a) * scale * h, z + r * d }
				end
				strip("carbon", q(1.076, -0.91), q(0.926, -0.38), 0.083, 0.073, true)
			end
		else
			for i = -1, 1 do
				strip(
					"void",
					{ x + r * i * 0.32, y - h * 0.69, z + 0.01 },
					{ x + r * i * 0.32 + 0.014, y + h * 0.69, z + 0.01 },
					0.034,
					0.04,
					true
				)
			end
		end
	end
	local function intake(x, y, z, r, h, style)
		section("Inlets")
		lens("alloy", x, y, z, z + 0.16, r, h, style)
		lens("void", x, y, z - 0.055, z, r * 0.87, h * 0.87, style)
		lens("lamp", x, y, z - 0.073, z - 0.056, r * 0.55, h * 0.10, "square")
		for i = -2, 2 do
			local u = x + i * r * 0.24
			strip("carbon", { u, y - h * 0.57, z - 0.065 }, { u, y + h * 0.57, z - 0.044 }, 0.04, 0.052, true)
		end
	end
	local function sail(s, x, z, y, w, h)
		section("Stabilizers")
		loft("enamel", {
			{ z, 0.05, 0.06, y, x * s },
			{ z + w * 0.67, 0.087, h * 0.5, y + h * 0.46, (x + 0.16) * s },
			{ z + w, 0.045, h * 0.39, y + h * 0.57, (x + 0.26) * s },
		}, "square")
		strip(
			"gold",
			{ s * (x + 0.16), y + h * 0.97, z + w * 0.67 },
			{ s * (x + 0.26), y + h * 0.97, z + w },
			0.108,
			0.069
		)
	end
	local function ticks(s, x, y, z, step, count)
		for j = 0, count - 1 do
			strip(
				if j == 0 then "gold" else "porcelain",
				{ s * x, y, z + step * j },
				{ s * (x + 0.27), y, z - 0.095 + step * j },
				0.067,
				0.038,
				true
			)
		end
	end
	-- Raised race numerals follow the deck rake. No decals or texture IDs.
	local function numeral(n, x, y, z, w, slope, mat)
		section("Race trim")
		local bars = {
			{ { -1, -2 }, { 1, -2 } },
			{ { 1, -2 }, { 1, 0 } },
			{ { 1, 0 }, { 1, 2 } },
			{ { 1, 2 }, { -1, 2 } },
			{ { -1, 2 }, { -1, 0 } },
			{ { -1, 0 }, { -1, -2 } },
			{ { -1, 0 }, { 1, 0 } },
		}
		local digits = { "23", "12754", "12347", "6237", "16347", "165437" }
		for k in digits[n]:gmatch(".") do
			local pair = bars[tonumber(k)]
			local function station(a)
				return { x + w * (a[1] - a[2] * 0.15), y + a[2] * w * slope, z + a[2] * w }
			end
			strip(mat, station(pair[1]), station(pair[2]), w * 0.46, 0.022, true)
		end
	end
	if id == "Sable" then
		-- Endurance prototype, wheel-pant fairings and a floating split spoiler.
		loft("carbon", {
			{ -5.24, 0.67, 0.09, -0.34 },
			{ -2.1, 1.39, 0.32, -0.27 },
			{ 1.68, 1.65, 0.31, -0.3 },
			{ 3.03, 0.85, 0.2, -0.28 },
		})
		loft("enamel", {
			{ -5.18, 0.59, 0.11, -0.18 },
			{ -3.39, 0.86, 0.32, -0.07 },
			{ -0.64, 1.12, 0.52, 0.02 },
			{ 1.38, 1.21, 0.51 },
			{
				2.79,
				0.82,
				0.35,
			},
		})
		strip("gold", { 0, -0.045, -5.17 }, { 0, 0.54, -0.94 }, 0.33, 0.065)
		canopy(-0.38, 1.72, 0.696, 0.64, 0.48)
		louvers(0.50, 1.48, 0.97, 6, -0.022)
		lightbar(0.08, 2.77, 0.78)
		for _, s in ipairs({ -1, 1 }) do
			section("Flank")
			foil(
				"carbon",
				s,
				{ { 0.56, -4.18, -0.22 }, { 2.35, -3.7, -0.21 }, { 2.6, 1.83, -0.16 }, { 0.7, 2.59, -0.15 } },
				0.18
			)
			loft("enamel", {
				{ -4.19, 0.34, 0.092, -0.15, s * 1.93 },
				{ -3.10, 0.61, 0.39, 0.037, s * 1.92 },
				{ -1.84, 0.74, 0.59, 0.042, s * 1.92 },
				{ -0.23, 0.62, 0.48, 0.014, s * 1.91 },
				{ 0.12, 0.53, 0.32, 0, s * 1.9 },
			})
			strip("carbon", { s * 1.94, 0.24, -3.47 }, { s * 1.94, 0.618, -1.97 }, 0.48, 0.076)
			strip("hot", { s * 1.73, 0.36, -3.23 }, { s * 2.12, 0.36, -3.23 }, 0.12, 0.071)
			strip("gold", { s * 2.43, 0.1, -3.34 }, { s * 2.55, 0.20, -0.44 }, 0.143, 0.27)
			for j = 1, 4 do
				local z = -1.68 + j * 0.205
				local h = 0.635 - (z + 1.84) * 0.085
				strip("carbon", { 1.585 * s, h, z }, { 2.21 * s, h + 0.006, z - 0.1 }, 0.105, 0.042, true)
			end
			strip("carbon", { 2.605 * s, 0.176, 0.943 }, { 2.605 * s, 0.124, 2.445 }, 0.13, 0.28)
			strip("gold", { 2.67 * s, 0.165, 1.11 }, { 2.67 * s, 0.165, 1.86 }, 0.035, 0.119, true)
			strip("carbon", { 1.36 * s, 0.443, 1.08 }, { 1.36 * s, 0.48, 2.35 }, 0.115, 0.139)
			strip("void", { 1.68 * s, 0.285, -3.487 }, { 2.16 * s, 0.285, -3.487 }, 0.29, 0.103)
			strip("hot", { 1.72 * s, 0.344, -3.55 }, { 2.12 * s, 0.344, -3.55 }, 0.076, 0.022)
			numeral(1, 1.92 * s - 0.146, 0.618, 1.78, 0.146, 0.018, "carbon")
			intake(s * 1.91, -0.10, 0.02, 0.57, 0.45)
			loft("enamel", {
				{ 0.14, 0.59, 0.51, -0.1, 1.91 * s },
				{ 1.09, 0.76, 0.66, -0.09, 1.91 * s },
				{
					2.76,
					0.68,
					0.62,
					-0.09,
					1.91 * s,
				},
			})
			strip("gold", { s * 1.9, 0.515, 0.80 }, { s * 1.9, 0.561, 2.75 }, 0.30, 0.063)
			strip("carbon", { s * 0.99, 0.28, 1.68 }, { s * 1.38, 0.92, 2.71 }, 0.135, 0.17)
			foil(
				"carbon",
				s,
				{ { 0.08, 2.45, 0.91 }, { 2.29, 2.79, 0.99 }, { 2.28, 3.32, 1.02 }, { 0.08, 2.97, 0.94 } },
				0.11
			)
			strip("gold", { s * 0.105, 1.01, 2.94 }, { s * 2.27, 1.095, 3.30 }, 0.105, 0.051)
			turbine(s, 0.592, 1)
		end
	elseif id == "Iris" then
		-- Narrow red record breaker, recessed spine and two dorsal vanes.
		loft("carbon", {
			{ -6.48, 0.10, 0.09, -0.20 },
			{ -2.99, 0.61, 0.41, -0.2 },
			{ 0.64, 0.95, 0.55, -0.24 },
			{
				3.38,
				0.61,
				0.31,
				-0.19,
			},
		})
		loft("enamel", {
			{ -6.36, 0.075, 0.085, -0.105 },
			{ -3.72, 0.46, 0.35, 0.047 },
			{ -0.83, 0.77, 0.48, 0.20 },
			{
				1.54,
				0.76,
				0.43,
				0.20,
			},
			{
				3.67,
				0.25,
				0.26,
				0.13,
			},
		})
		strip("void", { 0, 0.03, -6.14 }, { 0, 0.444, -3.48 }, 0.146, 0.049)
		strip("gold", { 0, 0.43, -3.5 }, { 0, 0.62, -1.78 }, 0.122, 0.056)
		numeral(2, 0, 0.522, -3.10, 0.155, 0.096, "porcelain")
		canopy(-0.37, 1.80, 0.51, 0.54, 0.59)
		louvers(0.64, 1.59, 0.63, 6, -0.023)
		lightbar(0.07, 3.52, 0.32)
		for _, s in ipairs({ -1, 1 }) do
			section("Sweep")
			foil(
				"enamel",
				s,
				{ { 0.19, -5.12, -0.23 }, { 1.43, -0.27, -0.20 }, { 1.27, 2.95, -0.15 }, { 0.43, 2.37, -0.16 } },
				0.18
			)
			strip("porcelain", { s * 0.34, 0.12, -4.65 }, { s * 1.27, 0.19, -0.36 }, 0.116, 0.11)
			strip("carbon", { s * 0.58, -0.014, -3.11 }, { s * 1.31, -0.065, -0.26 }, 0.13, 0.16)
			strip("hot", { s * 0.71, 0.162, -2.94 }, { s * 0.84, 0.178, -2.30 }, 0.068, 0.054)
			intake(s * 0.913, -0.1, -0.62, 0.38, 0.41)
			loft("enamel", {
				{ -0.52, 0.386, 0.43, -0.08, s * 0.91 },
				{ 0.37, 0.455, 0.52, -0.092, s * 0.93 },
				{ 2.35, 0.48, 0.51, -0.11, s * 0.91 },
				{ 3.59, 0.434, 0.44, -0.12, s * 0.91 },
			})
			strip("gold", { s * 1.374, -0.04, 0.56 }, { s * 1.33, -0.02, 3.36 }, 0.082, 0.157)
			strip("void", { s * 1.305, 0.015, -0.11 }, { s * 1.354, 0.092, 2.17 }, 0.075, 0.18)
			for j = 1, 5 do
				strip(
					"porcelain",
					{ s * 0.852, 0.463, 0.215 + 0.176 * j },
					{ s * 1.146, 0.459, 0.094 + 0.176 * j },
					0.072,
					0.042,
					true
				)
			end
			strip("gold", { s * 0.54, 0.454, -2.595 }, { s * 0.69, 0.610, -1.24 }, 0.069, 0.042, true)
			sail(s, 0.75, 1.02, 0.32, 2.35, 1.01)
			strip("porcelain", { s * 0.87, 0.85, 2.16 }, { s * 0.99, 1.09, 3.28 }, 0.142, 0.094)
			turbine(s, 0.432, 1.04)
		end
	elseif id == "Tern" then
		-- Outboard drives carried on an open triangular truss.
		loft("carbon", {
			{ -4.94, 0.11, 0.11, -0.23 },
			{ -0.8, 0.83, 0.52, -0.1 },
			{ 1.69, 0.93, 0.49, -0.1 },
			{ 3.53, 0.38, 0.23, -0.07 },
		})
		loft("porcelain", {
			{ -4.85, 0.09, 0.095, -0.11 },
			{ -2.67, 0.48, 0.29, 0.04 },
			{ -0.56, 0.8, 0.40, 0.15 },
			{ 1.5, 0.88, 0.36, 0.14 },
			{
				3.48,
				0.34,
				0.2,
				0.09,
			},
		})
		strip("enamel", { 0, 0.022, -4.81 }, { 0, 0.51, -1.71 }, 0.21, 0.053)
		numeral(3, 0, 0.450, -2.37, 0.153, 0.152, "carbon")
		canopy(-0.02, 1.57, 0.53, 0.54, 0.46)
		louvers(0.49, 1.66, 0.72, 5, -0.02)
		lightbar(0.01, 3.46, 0.36)
		for _, s in ipairs({ -1, 1 }) do
			section("Canards")
			foil(
				"enamel",
				s,
				{ { 0.18, -3.73, 0.014 }, { 1.85, -2.24, 0.09 }, { 1.53, -1.88, 0.12 }, { 0.3, -2.72, 0.066 } },
				0.102
			)
			strip("gold", { s * 0.33, 0.105, -3.66 }, { s * 1.87, 0.173, -2.24 }, 0.126, 0.062)
			foil(
				"enamel",
				s,
				{ { 0.56, -1.73, -0.07 }, { 3.69, -0.52, -0.35 }, { 3.48, 0.27, -0.32 }, { 0.71, -0.39, -0.086 } },
				0.178
			)
			foil(
				"porcelain",
				s,
				{ { 0.62, -0.32, -0.14 }, { 3.67, 2.77, 0.49 }, { 3.68, 3.65, 0.6 }, { 0.60, 1.40, 0.086 } },
				0.148
			)
			strip("enamel", { s * 0.68, 0.035, 0.23 }, { s * 3.68, 0.656, 3.24 }, 0.29, 0.094)
			strip("gold", { s * 0.82, 0.17, 1.54 }, { s * 3.66, 0.70, 3.64 }, 0.12, 0.073)
			strip("carbon", { s * 3.52, -0.30, -0.43 }, { s * 3.53, 0.62, 3.60 }, 0.158, 0.21)
			strip("lamp", { s * 3.53, 0.33, 2.02 }, { s * 3.54, 0.65, 3.49 }, 0.19, 0.058)
			intake(s * 2.57, -0.12, -0.93, 0.50, 0.359)
			loft("enamel", {
				{ -0.87, 0.5, 0.37, -0.12, 2.57 * s },
				{ 0.22, 0.62, 0.51, -0.09, s * 2.57 },
				{
					2.08,
					0.54,
					0.44,
					-0.11,
					s * 2.57,
				},
			})
			strip("gold", { s * 2.57, 0.45, 0.16 }, { s * 2.57, 0.37, 2.10 }, 0.183, 0.06)
			strip("carbon", { s * 2.435, 0.053, -1.13 }, { s * 2.43, 0.49, 0.255 }, 0.18, 0.101)
			strip("porcelain", { s * 2.111, 0.192, -0.035 }, { s * 2.171, 0.256, 1.697 }, 0.143, 0.076)
			strip("gold", { s * 3.51, -0.023, -0.51 }, { s * 3.548, 0.149, 0.344 }, 0.201, 0.104)
			sail(s, 2.68, 0.19, 0.3, 1.58, 0.91)
			turbine(s, 0.504, 0.82)
		end
	elseif id == "Manta" then
		-- Kinked, drooping leading edges and swept-up tips.
		loft("carbon", {
			{ -4.5, 0.23, 0.075, -0.23 },
			{ -1.47, 1.38, 0.32, -0.17 },
			{ 0.49, 1.44, 0.47, -0.14 },
			{
				2.43,
				0.88,
				0.3,
				-0.21,
			},
		})
		loft("enamel", {
			{ -4.43, 0.22, 0.087, -0.11 },
			{ -2.04, 1.00, 0.30, 0.024 },
			{ 0.43, 1.36, 0.45, 0.057 },
			{
				2.43,
				0.69,
				0.32,
				-0.07,
			},
		})
		canopy(-0.86, 1.69, 0.69, 0.53, 0.38)
		louvers(0.515, 1.03, 1.11, 6, -0.037)
		lightbar(-0.07, 2.397, 0.71)
		for _, s in ipairs({ -1, 1 }) do
			section("Hydrofoil")
			foil("carbon", s, {
				{ 0.28, -4.22, -0.17 },
				{ 2.46, -2.18, -0.21 },
				{ 3.67, 0.55, -0.27 },
				{ 3.12, 1.56, -0.26 },
				{
					0.8,
					2.23,
					-0.18,
				},
			}, 0.219)
			foil("enamel", s, {
				{ 0.49, -3.84, -0.056 },
				{ 2.37, -2.10, -0.11 },
				{ 3.52, 0.56, -0.13 },
				{ 2.58, 1.46, -0.112 },
				{
					0.69,
					1.92,
					-0.03,
				},
			}, 0.169)
			foil(
				"porcelain",
				s,
				{ { 0.66, -3.62, 0.052 }, { 2.39, -2.14, 0.015 }, { 3.58, 0.51, -0.02 }, { 1.46, -2.08, 0.042 } },
				0.07
			)
			foil(
				"carbon",
				s,
				{ { 2.49, -1.78, 0.046 }, { 3.69, 0.32, 0.035 }, { 3.31, 2.99, 0.93 }, { 2.75, 1.54, 0.54 } },
				0.15
			)
			foil(
				"enamel",
				s,
				{ { 2.62, -1.43, 0.16 }, { 3.6, 0.32, 0.122 }, { 3.33, 2.85, 1.02 }, { 2.87, 1.49, 0.652 } },
				0.09
			)
			strip("lamp", { s * 3.67, 0.11, 0.32 }, { s * 3.31, 1.05, 2.96 }, 0.104, 0.087)
			strip("gold", { s * 0.47, 0.075, -4.04 }, { s * 2.4, 0.122, -2.13 }, 0.11, 0.077)
			intake(s * 1.68, -0.12, -1.65, 0.62, 0.36)
			loft("carbon", {
				{ -1.60, 0.62, 0.36, -0.12, s * 1.68 },
				{ -0.21, 0.75, 0.55, -0.12, s * 1.68 },
				{
					1.97,
					0.62,
					0.381,
					-0.12,
					s * 1.68,
				},
			})
			loft("enamel", {
				{ -1.33, 0.47, 0.10, 0.23, s * 1.68 },
				{ -0.27, 0.54, 0.18, 0.342, s * 1.68 },
				{ 1.50, 0.42, 0.13, 0.28, s * 1.68 },
				{ 1.98, 0.26, 0.09, 0.248, s * 1.68 },
			})
			strip("gold", { s * 1.68, 0.546, -0.26 }, { s * 1.68, 0.42, 1.59 }, 0.094, 0.051)
			strip("hot", { s * 0.41, 0.072, -3.57 }, { s * 0.87, 0.23, -2.19 }, 0.085, 0.056)
			strip("carbon", { s * 1.333, 0.445, -0.82 }, { s * 1.388, 0.422, 1.41 }, 0.121, 0.123)
			strip("carbon", { s * 2.305, 0.002, -1.76 }, { s * 3.16, 0.114, -0.032 }, 0.23, 0.176)
			for j = 1, 4 do
				strip(
					"gold",
					{ s * (2.365 + j * 0.138), 0.154, -1.44 + j * 0.321 },
					{ s * (2.515 + j * 0.138), 0.196, -1.52 + j * 0.321 },
					0.091,
					0.051,
					true
				)
			end
			numeral(4, s * 1.68, 0.565, 0.399, 0.147, -0.061, "carbon")
			turbine(s, 0.644, 0.60, "square")
		end
	elseif id == "Vector" then
		-- Two independent long skids around a suspended short cockpit.
		loft("void", {
			{ -2.67, 0.14, 0.21, -0.15 },
			{ -0.29, 0.77, 0.52, -0.036 },
			{ 2.36, 0.86, 0.44, -0.10 },
			{
				3.18,
				0.59,
				0.18,
				-0.07,
			},
		})
		loft("enamel", {
			{ -2.73, 0.119, 0.104, 0.006 },
			{ -0.36, 0.75, 0.34, 0.185 },
			{ 1.84, 0.73, 0.37, 0.135 },
			{
				3.15,
				0.46,
				0.18,
				0.04,
			},
		})
		canopy(0.09, 1.60, 0.516, 0.47, 0.486)
		louvers(0.481, 1.84, 0.71, 5, -0.033)
		lightbar(0.02, 3.07, 0.5)
		for _, s in ipairs({ -1, 1 }) do
			section("Outriggers")
			strip("alloy", { s * 0.4, -0.17, -1.25 }, { s * 1.49, -0.09, -2.33 }, 0.32, 0.26)
			strip("gold", { s * 0.5, -0.12, -0.7 }, { s * 1.49, -0.12, 0.10 }, 0.21, 0.17)
			strip("carbon", { s * 0.52, -0.14, 1.0 }, { s * 1.55, -0.04, 2.21 }, 0.74, 0.35)
			loft("carbon", {
				{ -5.78, 0.11, 0.118, -0.21, s * 1.24 },
				{ -3.15, 0.352, 0.37, -0.18, s * 1.4 },
				{ -0.46, 0.443, 0.46, -0.09, s * 1.5 },
				{ 2.67, 0.50, 0.47, -0.12, s * 1.50 },
			}, "square")
			loft("enamel", {
				{ -5.72, 0.095, 0.064, -0.121, s * 1.24 },
				{ -3.0, 0.38, 0.22, 0.14, s * 1.39 },
				{ -1.19, 0.432, 0.25, 0.20, s * 1.49 },
				{ -0.74, 0.42, 0.11, 0.186, s * 1.5 },
			}, "square")
			strip("gold", { s * 1.22, -0.011, -5.52 }, { s * 1.39, 0.402, -2.96 }, 0.116, 0.064)
			strip("hot", { s * 1.60, -0.08, -4.10 }, { s * 1.79, -0.01, -2.83 }, 0.078, 0.104)
			intake(s * 1.5, -0.006, -0.5, 0.48, 0.55, "square")
			loft("enamel", {
				{ -0.434, 0.48, 0.55, -0.006, s * 1.5 },
				{ 0.53, 0.51, 0.55, 0.022, s * 1.5 },
				{
					2.54,
					0.473,
					0.47,
					-0.12,
					s * 1.5,
				},
			}, "square")
			numeral(5, s * 1.5, 0.572, 0.686, 0.128, -0.113, "carbon")
			strip("carbon", { s * 1.392, 0.401, -3.09 }, { s * 1.484, 0.477, -1.19 }, 0.269, 0.051)
			for j = 0, 4 do
				strip(
					"alloy",
					{ s * 1.27, 0.442 + j * 0.013, -2.72 + j * 0.263 },
					{ s * 1.578, 0.449 + j * 0.013, -2.76 + j * 0.263 },
					0.102,
					0.042,
					true
				)
			end
			strip("gold", { s * 1.825, 0.263, -2.51 }, { s * 1.889, 0.313, -1.027 }, 0.061, 0.08)
			strip("void", { s * 1.94, 0.136, 0.12 }, { s * 1.98, 0.038, 2.50 }, 0.147, 0.22)
			sail(s, 1.6, 0.68, 0.40, 1.97, 0.67)
			turbine(s, 0.475, 1.04)
		end
	else
		-- Industrial heavy chassis. Raised shoulders, layered square intakes.
		assert(id == "Anvil")
		loft("carbon", {
			{ -4.05, 0.85, 0.21, -0.35 },
			{ -2.32, 1.36, 0.44, -0.21 },
			{ 1.71, 1.48, 0.48, -0.21 },
			{
				3.23,
				0.86,
				0.30,
				-0.26,
			},
		}, "square")
		loft("enamel", {
			{ -3.99, 0.81, 0.12, -0.09 },
			{ -2.63, 1.08, 0.33, 0.144 },
			{ 0.44, 1.25, 0.49, 0.15 },
			{
				2.75,
				0.81,
				0.29,
				0.106,
			},
		}, "square")
		strip("gold", { 0, 0.063, -3.92 }, { 0, 0.56, -2.39 }, 0.57, 0.079)
		numeral(6, 0, 0.424, -2.925, 0.147, 0.329, "carbon")
		canopy(-0.68, 1.48, 0.711, 0.60, 0.58)
		louvers(0.62, 1.03, 1.17, 7, -0.026)
		lightbar(0.08, 2.84, 0.80)
		for _, s in ipairs({ -1, 1 }) do
			section("Shoulder armor")
			loft("carbon", {
				{ -2.74, 0.47, 0.27, -0.38, 1.72 * s },
				{ -1.85, 0.75, 0.61, -0.18, s * 1.8 },
				{
					2.44,
					0.77,
					0.61,
					-0.18,
					1.82 * s,
				},
			}, "square")
			intake(s * 1.82, -0.12, -2.83, 0.728, 0.621, "square")
			for i = 0, 2 do
				local z = -2.71 + i * 1.46
				loft(if i == 0 then "gold" else "enamel", {
					{ z, 0.74, 0.59, -0.06, s * 1.82 },
					{ z + 0.22, 0.79, 0.68, -0.02, 1.82 * s },
					{
						z + 1.384,
						0.73,
						0.689,
						-0.032,
						s * 1.82,
					},
				}, "square")
				strip("alloy", { s * 2.54, 0.116, z + 0.25 }, { s * 2.57, 0.116, z + 1.22 }, 0.197, 0.223)
				strip("carbon", { s * 1.63, 0.682, z + 0.33 }, { s * 1.63, 0.682, z + 1.14 }, 0.38, 0.085)
				ticks(s, 1.485, 0.748, z + 0.54, 0.176, 3)
			end
			strip("porcelain", { s * 2.13, 0.672, -1.15 }, { s * 2.13, 0.672, 1.51 }, 0.125, 0.072)
			strip("gold", { s * 2.593, -0.27, -2.1 }, { s * 2.593, -0.27, 2.17 }, 0.123, 0.19)
			loft("enamel", {
				{ 1.66, 0.73, 0.63, -0.016, 1.82 * s },
				{ 2.32, 0.72, 0.75, -0.04, s * 1.82 },
				{
					2.79,
					0.66,
					0.73,
					-0.12,
					s * 1.82,
				},
			}, "square")
			strip("gold", { s * 1.85, 0.679, 1.62 }, { s * 1.85, 0.757, 2.36 }, 0.58, 0.088)
			strip("carbon", { s * 0.75, 0.39, 1.3 }, { s * 1.15, 1.026, 2.16 }, 0.173, 0.20)
			strip("enamel", { s * 0.085, 1.06, 2.26 }, { s * 1.74, 1.09, 2.33 }, 0.477, 0.13)
			strip("gold", { s * 0.08, 1.14, 2.42 }, { s * 1.71, 1.17, 2.49 }, 0.095, 0.041)
			turbine(s, 0.692, 1, "square")
		end
	end
	section("Lift array")
	for _, s in ipairs({ -1, 1 }) do
		strip("carbon", { s * 0.25, -0.583, -2.34 }, { s * 0.41, -0.673, 1.91 }, 0.19, 0.162)
		strip("lamp", { s * 0.25, -0.679, -2.14 }, { s * 0.399, -0.77, 1.68 }, 0.078, 0.047)
		for i = 1, 6 do
			strip(
				"alloy",
				{ s * 0.117, -0.625, -1.86 + i * 0.519 },
				{ s * 0.41, -0.664, -1.65 + i * 0.519 },
				0.104,
				0.046,
				true
			)
		end
	end
	return m
end
local cache = {}
function S.ship(id)
	if not cache[id] then
		cache[id] = make(id)
	end
	return cache[id]
end
return S
