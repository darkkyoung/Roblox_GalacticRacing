-- Periodic cubic B-splines. All coordinates in the design table are hectostuds.
-- The previous parameter selects a continuous road sheet at a grade crossing.
local C = {}
C.routes = {
	{
		name = "적동 자오선",
		theme = "Copper",
		level = "쉬움",
		note = "사막 · 채굴기   /   오른쪽 금빛 도약로로 갱도 우회",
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
		note = "해저 터널 · 화물선   /   왼쪽 도약로로 급커브 우회",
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
		note = "빙굴 · 쇄빙선   /   오른쪽 도약로로 빙하 호수 횡단",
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
				return nodes[(k + j) % n + 1][axis]
					* 100
					* spec.scale
					/ (if axis == 3 then (if id == 3 then 4.25 else 5.4) else 1)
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
	-- Each district starts at an exact arc distance. Flight decks are intentionally
	-- bounded. Outside them the track sits on an unbroken surface of the planet.
	local sectors = ({
		{
			{ 0, "Plain" },
			{ 660, "Rift" },
			{ 1230, "Tunnel" },
			{ 1670, "Plain" },
			{ 2210, "Rift" },
			{ 2700, "Plain" },
			{ 3140, "Carrier" },
			{ 3530, "Bridge" },
			{ 4190, "Plain" },
			{ 4500, "Rift" },
			{ 4910, "Plain" },
			{ 5510, "Tunnel" },
			{ 6050, "Highway" },
			{ 6680, "Plain" },
			{ 7090, "Rift" },
			{ 7590, "Plain" },
		},
		{
			{ 0, "Plain" },
			{ 490, "Tunnel" },
			{ 930, "Rift" },
			{ 1510, "Plain" },
			{ 2120, "Highway" },
			{ 2380, "Carrier" },
			{ 2820, "Bridge" },
			{ 3590, "Plain" },
			{ 3860, "Rift" },
			{ 4560, "Highway" },
			{ 5010, "Plain" },
			{ 5410, "Tunnel" },
			{ 6070, "Plain" },
			{ 6680, "Rift" },
			{ 7220, "Highway" },
			{ 7880, "Plain" },
			{ 8240, "Tunnel" },
			{ 8780, "Rift" },
			{ 9240, "Plain" },
		},
		{
			{ 0, "Plain" },
			{ 610, "Rift" },
			{ 1210, "Plain" },
			{ 1650, "Tunnel" },
			{ 2180, "Plain" },
			{ 2650, "Rift" },
			{ 3160, "Highway" },
			{ 3600, "Plain" },
			{ 4140, "Tunnel" },
			{ 4620, "Rift" },
			{ 4870, "Carrier" },
			{ 5370, "Bridge" },
			{ 6430, "Plain" },
			{ 6970, "Rift" },
			{ 7310, "Tunnel" },
			{ 7800, "Plain" },
			{ 8400, "Rift" },
			{ 8900, "Highway" },
			{ 9410, "Plain" },
			{ 9780, "Tunnel" },
			{ 10320, "Rift" },
			{ 10740, "Plain" },
		},
	})[id]
	local function zone(d)
		local x = d % length
		for i = #sectors, 1, -1 do
			if x >= sectors[i][1] then
				return sectors[i][2], x - sectors[i][1], (if sectors[i + 1] then sectors[i + 1][1] else length) - x
			end
		end
		return "Plain", 0, 0
	end
	local widths = ({
		{
			{ 0, 78 },
			{ 338, 94 },
			{ 590, 68 },
			{ 810, 32 },
			{ 1000, 44 },
			{ 1290, 31 },
			{ 1530, 31 },
			{ 1770, 66 },
			{ 2080, 66 },
			{ 2380, 32 },
			{ 2530, 32 },
			{ 2830, 88 },
			{ 3000, 83 },
			{ 3170, 48 },
			{ 3300, 48 },
			{ 3480, 64 },
			{ 3980, 64 },
			{ 4210, 82 },
			{ 4360, 67 },
			{ 4570, 30 },
			{ 4790, 36 },
			{ 5040, 90 },
			{ 5280, 73 },
			{ 5330, 69 },
			{ 5560, 32 },
			{ 5900, 32 },
			{ 6250, 62 },
			{ 6460, 40 },
			{ 6760, 90 },
			{ 6980, 66 },
			{ 7190, 30 },
			{ 7370, 39 },
			{ 7800, 66 },
			{ 8070, 66 },
			{ length - 90, 78 },
		},
		{
			{ 0, 74 },
			{ 230, 77 },
			{ 520, 32 },
			{ 810, 38 },
			{ 991, 44 },
			{ 1180, 54 },
			{ 1450, 54 },
			{ 1600, 64 },
			{ 1880, 86 },
			{ 2170, 37 },
			{ 2260, 43 },
			{ 2450, 46 },
			{ 2670, 64 },
			{ 3180, 64 },
			{ 3420, 42 },
			{ 3650, 74 },
			{ 3890, 33 },
			{ 4060, 47 },
			{ 4490, 47 },
			{ 4690, 52 },
			{ 4860, 38 },
			{ 5120, 72 },
			{ 5250, 65 },
			{ 5480, 30 },
			{ 5750, 30 },
			{ 5970, 36 },
			{ 6350, 90 },
			{ 6570, 65 },
			{ 6890, 29 },
			{ 7080, 41 },
			{ 7330, 56 },
			{ 7580, 47 },
			{ 7780, 48 },
			{ 7970, 72 },
			{ 8140, 54 },
			{ 8390, 26 },
			{ 8620, 32 },
			{ 8940, 47 },
			{ 9130, 32 },
			{ length - 100, 74 },
		},
		{
			{ 0, 70 },
			{ 160, 55 },
			{ 470, 55 },
			{ 680, 33 },
			{ 880, 40 },
			{ 1160, 39 },
			{ 1360, 81 },
			{ 1520, 56 },
			{ 1720, 32 },
			{ 2010, 27 },
			{ 2330, 74 },
			{ 2470, 60 },
			{ 2680, 32 },
			{ 2880, 36 },
			{ 3110, 37 },
			{ 3400, 50 },
			{ 3790, 80 },
			{ 3960, 52 },
			{ 4190, 31 },
			{ 4480, 33 },
			{ 4670, 42 },
			{ 4860, 49 },
			{ 5100, 39 },
			{ 5260, 36 },
			{ 5470, 48 },
			{ 5800, 33 },
			{ 5980, 46 },
			{ 6370, 46 },
			{ 6650, 86 },
			{ 6860, 59 },
			{ 7070, 34 },
			{ 7270, 38 },
			{ 7510, 27 },
			{ 7730, 40 },
			{ 8010, 72 },
			{ 8220, 48 },
			{ 8410, 26 },
			{ 8610, 42 },
			{ 8960, 32 },
			{ 9230, 48 },
			{ 9440, 71 },
			{ 9660, 44 },
			{ 9840, 27 },
			{ 10120, 34 },
			{ 10340, 45 },
			{ 10550, 32 },
			{ 10800, 64 },
			{ 11430, 64 },
			{ 11640, 83 },
			{ length - 90, 70 },
		},
	})[id]
	-- Each racing line has three inset bypasses in addition to the long aerial branch.
	-- The acceleration lane follows the shorter inner arc of the real banked road.
	local lanes = {}
	for k, u in
		ipairs(({
			{ { 810, 1280, -1, "Gate" }, { 2990, 3430, -1, "Hidden" }, { 7040, 7480, -1, "Drift" } },
			{ { 2070, 2530, 1, "Drift" }, { 6560, 7040, 1, "Gate" }, { 8460, 8880, -1, "Hidden" } },
			{ { 1520, 2020, 1, "Gate" }, { 2830, 3320, 1, "Hidden" }, { 9920, 10460, -1, "Drift" } },
		})[id])
	do
		local number = if u[4] == "Gate" then 1 elseif u[4] == "Drift" then 2 else 3
		lanes[k] = {
			id = k,
			from = u[1],
			to = u[2],
			sign = u[3],
			side = 24 * u[3],
			kind = u[4],
			name = ({ "개폐 격벽", "드리프트", "비밀 통로" })[number],
			color = ({ "energy", "boost", "lamp" })[number],
		}
	end
	local function shutter(age: number)
		local phase = (age + ({ 12, 12, 3 })[id]) % 13
		local open = phase < 8
		local left = if open then 8 - phase else 13 - phase
		-- At the switching instant the lower edge is at 6 studs. Never signal green below that.
		local height = if open
			then math.min(1, 0.5 + math.min(phase, left) / 0.44)
			else math.max(0, 0.5 - math.min(phase - 8, left) / 0.44)
		return open, left, height
	end
	local function originalHalf(d)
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
	local function half(d)
		local w, dw = originalHalf(d)
		local x = d % length
		for _, lane in ipairs(lanes) do
			local distance = math.max(lane.from - x, x - lane.to, 0)
			if distance < 190 then
				local u = 1 - distance / 190
				local f = u * u * (3 - 2 * u)
				local rate = 6 * u * (1 - u) * (if x < lane.from then 1 else -1) / 190
				return w + (36 - w) * f, dw * (1 - f) + (36 - w) * rate
			end
		end
		return w, dw
	end
	-- Bank smoothly into turns, even across the spline's piece boundaries.
	local count = math.ceil(length / 20)
	local grades = {}
	for i = 0, count - 1 do
		local d = i * length / count
		local g = 0
		for j = -3, 3 do
			g += math.clamp(-sample(d + j * 32).curve * 32, -0.18, 0.18) * (4 - math.abs(j)) / 16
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
		local room = math.min(half(d - 14), (half(d + 14))) - width / 2 - 2
		if not span then
			side = math.clamp(side, -room, room)
		end
		table.insert(
			pads,
			{ d = d, side = side, width = width, length = span or 28, kind = if energy then "Energy" else "Speed" }
		)
	end
	local function addPost(d, side, radius, h)
		for _, lane in ipairs(lanes) do
			if d > lane.from - 202 and d < lane.to + 195 and lane.sign * side > 0 then
				return
			end
		end
		table.insert(posts, { d = d, side = side, radius = radius, height = h })
	end
	local lips = ({ { 1870, 7900, 5040 }, { 1270, 4300, 2880 }, { 250, 6050, 6560 } })[id]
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
			addPad(d - 275, sign * 8, 14, true)
			addPad(({ 6370, 4980, 8940 })[id] + 30, 0, 14, false, 60)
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
			{ 6350, 0 },
			{ 6410, -9, 11, true },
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
			{ 5365, 1 },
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
			{ 6460, -1 },
			{ 6805, -1 },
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
			{ 8860, -1 },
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
	-- A second physical path. Arc-length parameterisation keeps speed continuous
	-- even though race ranking uses equivalent progress along the bypassed bend.
	local depart, merge = lips[3], ({ 6370, 4980, 8940 })[id]
	local a, b = sample(depart), sample(merge)
	local lane = if id == 2 then -21 else 21
	local x0, z0, y0 = a.x - lane * a.dz, a.z + lane * a.dx, height(depart, lane)
	local reach = ({ 440, 340, 465 })[id]
	local top = ({ 159, 152, 203 })[id]
	local function point(f)
		local h = 1 - f
		local u, v = h * h * (1 + 2 * f), f * f * (3 - 2 * f)
		local m, n = 3 * h * h * f * reach, 3 * h * f * f * reach
		return x0 * u + b.x * v + a.dx * m - b.dx * n,
			y0 * u + b.y * v + 4 * top * h * f,
			z0 * u + b.z * v + a.dz * m - b.dz * n
	end
	local knots, total = {}, 0
	local px, py, pz = point(0)
	for i = 0, 160 do
		local x, y, z = point(i / 160)
		total += math.sqrt((x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2)
		knots[i] = { x = x, y = y, z = z, m = total }
		px, py, pz = x, y, z
	end
	local function sky(m)
		local low, high = 0, #knots
		while high - low > 1 do
			local mid = math.floor((low + high) / 2)
			if knots[mid].m < m then
				low = mid
			else
				high = mid
			end
		end
		local c, e = knots[low], knots[high]
		local f = (low + math.clamp((m - c.m) / (e.m - c.m), 0, 1)) / 160
		local x, y, z = point(f)
		local bx, by, bz = point(f + 0.0001)
		local ax, ay, az = point(f - 0.0001)
		local size = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
		return { x = x, y = y, z = z, dx = (bx - ax) / size, dz = (bz - az) / size, slope = (by - ay) / size }
	end
	local branch = { from = depart, to = merge, span = total, side = lane, limit = ({ 16, 14, 12 })[id], point = sky }
	-- Laterally travelling machines occupy a marked strip, never the full width.
	local movers = {}
	local machinery = ({
		{ { 402, 1 }, { 2825, -1 }, { 4295, 1 }, { 6810, -1 } },
		{ { 190, -1 }, { 1835, 1 }, { 3670, -1 }, { 5110, 1 }, { 6330, -1 }, { 7950, 1 } },
		{ { 1320, 1 }, { 2310, -1 }, { 3790, 1 }, { 4655, -1 }, { 5685, 1 }, { 8030, -1 }, { 9450, 1 }, { 10960, -1 } },
	})[id]
	for k, u in ipairs(machinery) do
		local d, sign = u[1], u[2]
		local family = ({ { 1, 2, 3, 1 }, { 1, 2, 3, 2, 1, 3 }, { 1, 2, 3, 2, 1, 3, 2, 1 } })[id][k]
		local style = 3 * (id - 1) + family
		local title = ({
			"굴착 버킷",
			"채굴 차량",
			"낙석",
			"화물선",
			"운송 격벽",
			"터빈",
			"빙주 낙하",
			"빙벽",
			"냉각 증기",
		})[style]
		local pt = sample(d)
		local outer = half(d) - 5.6
		local inner = math.min(0, outer - 13)
		local amp = (outer - inner) * 0.5
		table.insert(movers, {
			d = d,
			p = pt,
			sign = sign,
			mid = (outer + inner) * 0.5,
			amp = amp,
			omega = 1.13 + id * 0.24 + (k % 3) * 0.17,
			phase = k * 2.4,
			style = style,
			name = title,
			radius = ({ 3.6, 4, 4.1, 4.2, 4.6, 4.7, 3.85, 4.4, 4 })[style],
			height = 10.8,
			grade = bank(d),
		})
	end
	local function slide(o, seconds)
		local r = o.phase + seconds * o.omega
		if o.style == 1 then
			return o.sign * (o.mid + o.amp * math.sin(r))
		end
		if o.style == 2 or o.style == 4 then
			return o.sign * (o.mid + o.amp * math.sin(r * 0.81 + 0.14 * math.sin(2 * r)))
		end
		if o.style == 6 then
			return o.sign * (o.mid + o.amp * 0.85 * math.cos(r * 0.8))
		end
		if o.style == 8 then
			return o.sign * (o.mid + o.amp * math.clamp(1.38 * math.sin(r * 0.65), -1, 1))
		end
		return o.sign * math.min(5, o.mid)
	end
	-- A positive lift clears the deck. Falling hazards have a tell, a strike and a recovery.
	local function lift(o, seconds)
		local k = o.style
		if k == 3 or k == 7 or k == 5 or k == 9 then
			local f = (seconds * o.omega * 0.134 + o.phase * 0.51) % 1
			if k == 5 then
				return 12 * math.clamp(math.max((0.37 - f) * 7, (f - 0.78) * 7), 0, 1)
			end
			if k == 9 then
				return 13 * math.clamp(math.max((0.4 - f) * 12, (f - 0.85) * 12), 0, 1)
			end
			return 14 * math.clamp(math.max(1 - (f / 0.51) ^ 4, (f - 0.77) * 5.5), 0, 1)
		end
		return 0
	end
	-- name, steering grip, motor response, rolling speed. Blend at transitions.
	local terrain = {
		Sand = { "모래", 0.86, 0.94, 0.98 },
		Salt = { "염전", 1.04, 1.04, 1.015 },
		Snow = { "설원", 0.81, 0.95, 0.985 },
		Ice = { "빙판", 0.60, 0.91, 1.018 },
		Road = { "고속로", 1.10, 1.08, 1.045 },
		Steel = { "합금", 1.14, 1.04, 1 },
		Rock = { "암반", 1, 1, 1 },
	}
	local function surface(d)
		local name = zone(d)
		if name == "Highway" or name == "Bridge" then
			return terrain.Road
		end
		if name == "Carrier" then
			return terrain.Steel
		end
		if id == 3 and (name == "Tunnel" or name == "Rift") then
			return terrain.Ice
		end
		if name == "Plain" then
			return if id == 1 then terrain.Sand elseif id == 2 then terrain.Salt else terrain.Snow
		end
		return terrain.Rock
	end
	local r = {
		lanes = lanes,
		shutter = shutter,
		lift = lift,
		movers = movers,
		slide = slide,
		branch = branch,
		surface = surface,
		half = half,
		sectors = sectors,
		zone = zone,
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
