-- Periodic cubic B-splines. All coordinates in the design table are hectostuds.
-- The previous parameter selects a continuous road sheet at a grade crossing.
local C = {}
C.routes = {
	{
		name = "적동 자오선",
		theme = "Copper",
		level = "쉬움",
		note = "붉은 절벽  /  능선 도약과 급강하",
		width = 19,
		scale = 1.12,
		nodes = {
			{ 0, 0, 0 },
			{ 7, 0, 0 },
			{ 10, 0, 0.15 },
			{ 11.6, -2, 0.9 },
			{ 12.2, -9, 1.24 },
			{ 12.6, -15, 2.8 },
			{ 11, -17, 3.65 },
			{ 6, -15, 3.3 },
			{ -1, -12, 0.45 },
			{ -6, -12, -0.4 },
			{ -9, -14, 0.5 },
			{ -12, -12, 0.82 },
			{ -11, -8, 1.0 },
			{ -7, -7, 0.6 },
			{ -6, -5, -0.2 },
			{ -10, -3, 0 },
			{ -10, 0, 0 },
			{ -6, 0, 0 },
		},
	},
	{
		name = "청람 환승구",
		theme = "Metro",
		level = "보통",
		note = "상층 선로  /  터널과 고속 복합 코너",
		width = 18,
		scale = 1,
		nodes = {
			{ 0, 0, 1.8 },
			{ 6, 0, 1.8 },
			{ 9, 0, 1.6 },
			{ 11.5, 2.5, 0.84 },
			{ 6, 4, 0.22 },
			{ 4, 7, -0.4 },
			{ 5, 9, -0.36 },
			{ 8, 10, 0.8 },
			{ 8, 13, 1.7 },
			{ 8, 21, 3.45 },
			{ 6, 23, 3.15 },
			{ 4, 21, 2.5 },
			{ 1, 22, 2.3 },
			{ -3, 19, 1.7 },
			{ -3, 16, 0.65 },
			{ 1, 15, 0.36 },
			{ 1, 12, 0.05 },
			{ -4, 12, -0.55 },
			{ -8, 16, -0.52 },
			{ -13, 15, 0.1 },
			{ -16, 10, 0.34 },
			{ -15, 5, 1.2 },
			{ -11, 3, 2 },
			{ -8, 4, 2.6 },
			{ -5, 3, 2.2 },
			{ -5, 0, 1.8 },
			{ -2, 0, 1.8 },
		},
	},
	{
		name = "유리빙하 협만",
		theme = "Fjord",
		level = "어려움",
		note = "빙하 관문  /  상하 교차와 연속 뱅킹",
		width = 17,
		scale = 1,
		nodes = {
			{ 2, 0, 0 },
			{ 7, 0, 0 },
			{ 12, 0, 0.15 },
			{ 15, 2, 0.84 },
			{ 14, 6, 0.54 },
			{ 10, 6, -0.46 },
			{ 8, 3, -0.32 },
			{ 5, 4, 0.24 },
			{ 4, 8, 0.8 },
			{ 1, 9, 0.98 },
			{ -1, 6, 0.2 },
			{ -4, 6, 0.5 },
			{ -6, 9, 1.6 },
			{ -11, 9, 2.4 },
			{ -12, 6, 3.65 },
			{ -6, 4, 3.44 },
			{ -4, 2, 3.3 },
			{ -4, -6, 1.38 },
			{ -6, -11, 1.05 },
			{ -14, -14, 0.36 },
			{ -18, -11, -0.62 },
			{ -17, -6, -0.1 },
			{ -13, -6, 0.3 },
			{ -11, -9, 0.45 },
			{ -8, -8, 1.35 },
			{ -8, -5, 1.52 },
			{ -13, -4, 1.19 },
			{ -14, 0, 0.22 },
			{ -9, 0, 0 },
			{ -3, 0, 0 },
		},
	},
}
local built = {}
local function cubic(a, b, c, d)
	return { (a + 4 * b + c) / 6, (c - a) * 0.5, (a - 2 * b + c) * 0.5, (-a + 3 * b - 3 * c + d) / 6 }
end
local function term(q, u)
	return q[1] + u * (q[2] + u * (q[3] + u * q[4])), q[2] + u * (2 * q[3] + u * 3 * q[4]), 2 * q[3] + 6 * u * q[4]
end
function C.get(id)
	if built[id] then
		return built[id]
	end
	local spec = C.routes[id]
	local nodes = spec.nodes
	local n = #nodes
	local pieces = {}
	for k = 0, n - 1 do
		local piece = {}
		for axis = 1, 3 do
			local function coord(j)
				return nodes[(k + j) % n + 1][axis] * 100 * spec.scale
			end
			piece[axis] = cubic(coord(-1), coord(0), coord(1), coord(2))
		end
		pieces[k] = piece
	end
	local function at(t)
		local k = math.floor(t)
		local u = t - k
		local p = pieces[k % n]
		local x, a, ax = term(p[1], u)
		local z, b, bz = term(p[2], u)
		local y, h = term(p[3], u)
		local v = math.sqrt(a * a + b * b)
		return {
			x = x,
			z = z,
			y = y + 120,
			dx = a / v,
			dz = b / v,
			tx = a,
			tz = b,
			ax = ax,
			bz = bz,
			v = v,
			slope = h / v,
			t = t,
			curve = (a * bz - b * ax) / v ^ 3,
		}
	end
	local arc = { [0] = 0 }
	local step = 40
	local length = 0
	for j = 1, n * step do
		length += at((j - 0.5) / step).v / step
		arc[j] = length
	end
	local function dist(t)
		local f = (t % n) * step
		local k = math.min(#arc - 1, math.floor(f))
		return math.floor(t / n) * length + arc[k] + (arc[k + 1] - arc[k]) * (f - k)
	end
	local function sample(s)
		local x = s % length
		local a, b = 0, #arc
		while b - a > 1 do
			local m = math.floor((a + b) / 2)
			if arc[m] < x then
				a = m
			else
				b = m
			end
		end
		return at(math.floor(s / length) * n + (a + (x - arc[a]) / (arc[b] - arc[a])) / step)
	end
	local function project(t, x, z)
		local q = at(t)
		for _ = 1, 5 do
			local a, b = x - q.x, z - q.z
			local dt = math.clamp((a * q.tx + b * q.tz) / math.max(1, q.v * q.v - a * q.ax - b * q.bz), -0.075, 0.075)
			if math.abs(dt) < 1e-10 then
				break
			end
			q = at(q.t + dt)
		end
		q.side = (z - q.z) * q.dx - (x - q.x) * q.dz
		return q
	end
	-- Full widths. Smooth shoulders ease players into a narrower section and
	-- share the same tangents as the wall sweep in Pilot.
	local widths = ({
		{
			{ 0, 58 },
			{ 230, 58 },
			{ 520, 46 },
			{ 810, 35 },
			{ 1170, 50 },
			{ 1440, 42 },
			{ 1730, 48 },
			{ 2140, 48 },
			{ 2430, 34 },
			{ 2580, 34 },
			{ 2940, 56 },
			{ 3160, 45 },
			{ 3400, 64 },
			{ 4020, 64 },
			{ 4320, 40 },
			{ 4540, 30 },
			{ 4780, 38 },
			{ 5030, 47 },
			{ 5400, 42 },
			{ 5800, 50 },
			{ 6150, 38 },
			{ 6400, 41 },
			{ 6630, 54 },
			{ 7040, 39 },
			{ 7340, 48 },
			{ 7640, 38 },
			{ 7790, 50 },
			{ 8170, 50 },
			{ length - 85, 58 },
		},
		{
			{ 0, 56 },
			{ 230, 56 },
			{ 520, 36 },
			{ 780, 40 },
			{ 1060, 50 },
			{ 1190, 44 },
			{ 1530, 44 },
			{ 1710, 32 },
			{ 1940, 48 },
			{ 2200, 30 },
			{ 2390, 42 },
			{ 2680, 64 },
			{ 3250, 64 },
			{ 3550, 52 },
			{ 3820, 34 },
			{ 4020, 46 },
			{ 4200, 42 },
			{ 4570, 42 },
			{ 4780, 48 },
			{ 5030, 32 },
			{ 5270, 45 },
			{ 5550, 30 },
			{ 5950, 30 },
			{ 6190, 48 },
			{ 6550, 42 },
			{ 6920, 29 },
			{ 7220, 42 },
			{ 7570, 52 },
			{ 7900, 30 },
			{ 8190, 37 },
			{ 8430, 26 },
			{ 8700, 42 },
			{ 9010, 48 },
			{ 9260, 38 },
			{ length - 90, 56 },
		},
		{
			{ 0, 54 },
			{ 130, 46 },
			{ 510, 46 },
			{ 803, 33 },
			{ 1170, 50 },
			{ 1500, 31 },
			{ 1710, 36 },
			{ 2020, 27 },
			{ 2310, 47 },
			{ 2570, 30 },
			{ 2840, 36 },
			{ 3140, 43 },
			{ 3380, 27 },
			{ 3640, 44 },
			{ 3900, 30 },
			{ 4180, 44 },
			{ 4440, 36 },
			{ 4680, 50 },
			{ 4960, 41 },
			{ 5180, 28 },
			{ 5490, 44 },
			{ 5760, 30 },
			{ 5920, 42 },
			{ 6360, 42 },
			{ 6610, 30 },
			{ 6890, 48 },
			{ 7140, 41 },
			{ 7410, 28 },
			{ 7820, 44 },
			{ 8060, 36 },
			{ 8410, 26 },
			{ 8600, 40 },
			{ 8910, 33 },
			{ 9240, 44 },
			{ 9590, 48 },
			{ 9840, 27 },
			{ 10090, 36 },
			{ 10350, 46 },
			{ 10600, 30 },
			{ 10800, 64 },
			{ 11440, 64 },
			{ 11630, 40 },
			{ length - 90, 54 },
		},
	})[id]
	local function half(d)
		local x = d % length
		local a, b = 1, #widths
		if x >= widths[b][1] then
			return widths[b][2] / 2, 0
		end
		while b - a > 1 do
			local m = math.floor((a + b) / 2)
			if widths[m][1] <= x then
				a = m
			else
				b = m
			end
		end
		local u, v = widths[a], widths[b]
		local span, delta = v[1] - u[1], (v[2] - u[2]) / 2
		local f = (x - u[1]) / span
		return u[2] / 2 + delta * f * f * (3 - 2 * f), delta * 6 * f * (1 - f) / span
	end
	-- Bank smoothly into turns, even across the spline's piece boundaries.
	local count = math.ceil(length / 20)
	local grades = {}
	for i = 0, count - 1 do
		local d = i * length / count
		local g = 0
		for j = -3, 3 do
			g += math.clamp(-sample(d + j * 32).curve * 68, -0.46, 0.46) * (4 - math.abs(j)) / 16
		end
		grades[i] = g
	end
	local function bank(d)
		local x = (d % length) * count / length
		local a = math.floor(x)
		local f = x - a
		local m, b, c, n = grades[(a - 1) % count], grades[a % count], grades[(a + 1) % count], grades[(a + 2) % count]
		return b + f * 0.5 * (c - m + f * (2 * m - 5 * b + 4 * c - n + f * (3 * (b - c) + n - m)))
	end
	local jumps, pads, posts = {}, {}, {}
	local function addPad(d, side, width, energy, span)
		table.insert(
			pads,
			{ d = d, side = side, width = width, length = span or 28, kind = if energy then "Energy" else "Speed" }
		)
	end
	local function addPost(d, side, radius, h)
		table.insert(posts, { d = d, side = side, radius = radius, height = h })
	end
	local lips = ({ { 1870, 7900, 3600 }, { 1270, 4300, 2880 }, { 250, 6050, 11020 } })[id]
	for i, d in ipairs(lips) do
		local cut = i == 3
		local side = if cut then (if id == 2 then -21 else 21) else 0
		local width = if cut then 18 else half(d) * 2
		local gap = if cut then 168 else 68
		table.insert(jumps, { d = d, side = side, width = width, length = gap, shortcut = cut, ramp = 48, rise = 5 })
		if cut then
			-- Amber lane over the void bypasses paired pylons on the main road.
			local sign = math.sign(side)
			if id == 1 then
				addPost(d + 40, -sign * 10.8, 3.6, 22)
				addPost(d + 126, sign * 9, 2.8, 15)
			else
				-- Align to a clear 11 stud channel, then move back over the centreline.
				for k = 0, 3 do
					addPost(d + 22, -sign * (6.2 + 7.2 * k), 3.8, 13 + k * 2)
				end
				addPost(d + 148, sign * 6.2, 3.8, 20)
			end
			addPad(d - 275, sign * 10, 12, true)
			addPad(d + gap + 44, side, width - 2, false, 88)
			pads[#pads].exit = d
		else
			addPad(d - 106, 0, 15, false)
		end
	end
	-- Each line follows the road's right vector in studs. Some ribbons are in
	-- pairs, others sit close to a warning post to reward a precise approach.
	local ribbons = ({
		{
			{ 292, -8 },
			{ 292, 9 },
			{ 495, -8 },
			{ 692, 0, 14 },
			{ 1450, 0 },
			{ 1580, 0 },
			{ 2220, 10 },
			{ 2370, 6 },
			{ 2720, -10, 11, true },
			{ 3170, 0 },
			{ 4050, 0 },
			{ 4220, 0 },
			{ 4500, 0 },
			{ 4740, 6 },
			{ 5000, -10, 11, true },
			{ 5650, -10 },
			{ 6030, 0 },
			{ 6320, 9, 11, true },
			{ 6850, 0 },
			{ 7570, 0 },
			{ 8190, 0 },
		},
		{
			{ 235, -9 },
			{ 235, 9 },
			{ 430, 0 },
			{ 677, 10, 9, true },
			{ 1490, 0 },
			{ 1710, -7 },
			{ 2130, 0 },
			{ 2510, -10 },
			{ 3290, 0 },
			{ 3850, -7, 10, true },
			{ 4070, 0 },
			{ 4490, 8 },
			{ 4910, 0 },
			{ 5450, 7, 10, true },
			{ 5650, 0 },
			{ 5860, 0 },
			{ 6140, -9 },
			{ 6480, 10 },
			{ 6890, 0 },
			{ 7110, -10, 10, true },
			{ 7410, -6 },
			{ 7580, -6 },
			{ 7850, 4 },
			{ 8250, -6 },
			{ 8620, 0, 12, true },
			{ 9240, 0 },
		},
		{
			{ 505, 0 },
			{ 715, 0 },
			{ 996, 8 },
			{ 1370, 0, 10, true },
			{ 1640, -6 },
			{ 1980, 0 },
			{ 2220, -6 },
			{ 2560, 0 },
			{ 2840, 8 },
			{ 3210, -7, 9, true },
			{ 3500, 0 },
			{ 3840, 6 },
			{ 4140, -9 },
			{ 4330, -9 },
			{ 4970, 0 },
			{ 5250, -6, 10, true },
			{ 5610, 0 },
			{ 5780, -7 },
			{ 6280, 0 },
			{ 6530, 0 },
			{ 6840, -9 },
			{ 7110, -9, 10, true },
			{ 7380, 0 },
			{ 7630, -7 },
			{ 7930, 8 },
			{ 8390, 4, 9, true },
			{ 9080, 0 },
			{ 9720, 0 },
			{ 9970, -7 },
			{ 10590, 0 },
			{ 11540, -6 },
			{ 11740, 0 },
		},
	})[id]
	for _, r in ipairs(ribbons) do
		addPad(r[1], r[2], r[3] or 12, r[4])
	end
	local slalom = ({
		{
			{ 600, 1 },
			{ 935, -1 },
			{ 1340, 1 },
			{ 1665, 1 },
			{ 2130, -1 },
			{ 2360, -1 },
			{ 2600, 1 },
			{ 3140, -1 },
			{ 4170, -1 },
			{ 4690, -1 },
			{ 5120, 1 },
			{ 5490, 1 },
			{ 5920, -1 },
			{ 6240, -1 },
			{ 6770, -1 },
			{ 7050, 1 },
			{ 7495, -1 },
			{ 7700, 1 },
		},
		{
			{ 342, 1 },
			{ 588, -1 },
			{ 720, -1 },
			{ 912, 1 },
			{ 1520, -1 },
			{ 1720, 1 },
			{ 2030, -1 },
			{ 2250, 1 },
			{ 2440, 1 },
			{ 2660, 1 },
			{ 3230, -1 },
			{ 3450, 1 },
			{ 3750, -1 },
			{ 3970, 1 },
			{ 4150, 1 },
			{ 4590, -1 },
			{ 4830, 1 },
			{ 5060, -1 },
			{ 5350, -1 },
			{ 5540, 1 },
			{ 5780, -1 },
			{ 6040, 1 },
			{ 6280, -1 },
			{ 6570, -1 },
			{ 6970, 1 },
			{ 7230, 1 },
			{ 7440, 1 },
			{ 7680, 1 },
			{ 8070, -1 },
			{ 8480, 1 },
			{ 8760, -1 },
			{ 9150, 1 },
		},
		{
			{ 558, 1 },
			{ 784, -1 },
			{ 998, -1 },
			{ 1210, 1 },
			{ 1460, -1 },
			{ 1670, 1 },
			{ 1840, -1 },
			{ 2120, 1 },
			{ 2300, 1 },
			{ 2520, -1 },
			{ 2740, 1 },
			{ 2930, -1 },
			{ 3180, 1 },
			{ 3360, -1 },
			{ 3600, 1 },
			{ 3800, -1 },
			{ 4050, 1 },
			{ 4180, 1 },
			{ 4410, 1 },
			{ 4560, -1 },
			{ 4820, 1 },
			{ 5040, 1 },
			{ 5210, 1 },
			{ 5460, -1 },
			{ 5720, 1 },
			{ 5860, 1 },
			{ 6310, -1 },
			{ 6500, 1 },
			{ 6690, -1 },
			{ 6850, 1 },
			{ 7000, 1 },
			{ 7200, 1 },
			{ 7400, -1 },
			{ 7590, 1 },
			{ 7860, -1 },
			{ 8100, 1 },
			{ 8310, -1 },
			{ 8520, -1 },
			{ 8770, 1 },
			{ 8970, -1 },
			{ 9170, 1 },
			{ 9410, -1 },
			{ 9710, 1 },
			{ 10050, 1 },
			{ 10320, -1 },
			{ 10580, 1 },
			{ 10840, -1 },
			{ 11420, -1 },
			{ 11670, 1 },
		},
	})[id]
	for i, r in ipairs(slalom) do
		local w = half(r[1])
		local radius = if i % 4 == 0 then 4.2 else 3.1
		local side = math.max(radius + 9.8 - id, math.min(w - radius - 1, w * 0.60))
		addPost(r[1], math.min(w - radius - 0.18, side) * r[2], radius, if i % 4 == 0 then 11 else 23 + 3 * (i % 3))
	end
	table.sort(pads, function(a, b)
		return a.d < b.d
	end)
	table.sort(posts, function(a, b)
		return a.d < b.d
	end)
	table.sort(jumps, function(a, b)
		return a.d < b.d
	end)
	local function base(d, side)
		return sample(d).y + bank(d) * side
	end
	local function height(d, side)
		local y = base(d, side)
		local x = d % length
		for _, j in ipairs(jumps) do
			if x >= j.d - j.ramp and x <= j.d then
				local blend = if j.shortcut then math.clamp((j.width / 2 - math.abs(side - j.side)) / 1.5, 0, 1) else 1
				local f = (x - j.d + j.ramp) / j.ramp
				return y + j.rise * f * f * blend
			end
		end
		return y
	end
	local r = {
		half = half,
		id = id,
		spec = spec,
		at = at,
		n = n,
		length = length,
		dist = dist,
		sample = sample,
		project = project,
		w = spec.width,
		laps = 3,
		height = height,
		bank = bank,
		base = base,
		pads = pads,
		posts = posts,
		jumps = jumps,
	}
	built[id] = r
	return r
end
return C
