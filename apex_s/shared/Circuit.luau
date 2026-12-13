-- Periodic cubic B-splines. All coordinates in the design table are hectostuds.
-- The previous parameter selects a continuous road sheet at a grade crossing.
local C = {}
C.routes = {
	{
		name = "적동 자오선",
		theme = "Copper",
		level = "쉬움",
		note = "오르막 직선  /  넓은 헤어핀",
		width = 19,
		scale = 1.12,
		nodes = {
			{ 0, 0, 0 },
			{ 7, 0, 0 },
			{ 10, 0, 0.1 },
			{ 11.6, -2, 0.25 },
			{ 12.2, -9, 0.65 },
			{ 12.6, -15, 1.1 },
			{ 11, -17, 1.25 },
			{ 6, -15, 1.22 },
			{ -1, -12, 0.73 },
			{ -6, -12, 0.35 },
			{ -9, -14, 0.32 },
			{ -12, -12, 0.5 },
			{ -11, -8, 0.46 },
			{ -7, -7, 0.22 },
			{ -6, -5, 0.12 },
			{ -10, -3, 0 },
			{ -10, 0, 0 },
			{ -6, 0, 0 },
		},
	},
	{
		name = "청람 환승구",
		theme = "Metro",
		level = "보통",
		note = "급강하  /  도심 터널  /  고속 복합 코너",
		width = 18,
		scale = 1,
		nodes = {
			{ 0, 0, 1 },
			{ 6, 0, 1 },
			{ 9, 0, 0.96 },
			{ 11.5, 2.5, 0.72 },
			{ 6, 4, 0.25 },
			{ 4, 7, -0.32 },
			{ 5, 9, -0.12 },
			{ 8, 10, 0.54 },
			{ 8, 13, 1.14 },
			{ 8, 21, 1.86 },
			{ 6, 23, 1.7 },
			{ 4, 21, 1.6 },
			{ 1, 22, 1.32 },
			{ -3, 19, 0.83 },
			{ -3, 16, 0.28 },
			{ 1, 15, 0.18 },
			{ 1, 12, 0.06 },
			{ -4, 12, -0.14 },
			{ -8, 16, -0.26 },
			{ -13, 15, -0.15 },
			{ -16, 10, 0.26 },
			{ -15, 5, 0.58 },
			{ -11, 3, 0.75 },
			{ -8, 4, 0.81 },
			{ -5, 3, 0.94 },
			{ -5, 0, 1 },
			{ -2, 0, 1 },
		},
	},
	{
		name = "유리빙하 협만",
		theme = "Fjord",
		level = "어려움",
		note = "연속 S자  /  상하 교차  /  감속 시케인",
		width = 17,
		scale = 1,
		nodes = {
			{ 2, 0, 0 },
			{ 7, 0, 0 },
			{ 12, 0, 0 },
			{ 15, 2, 0.12 },
			{ 14, 6, 0.22 },
			{ 10, 6, 0.27 },
			{ 8, 3, 0.31 },
			{ 5, 4, 0.48 },
			{ 4, 8, 0.6 },
			{ 1, 9, 0.72 },
			{ -1, 6, 0.83 },
			{ -4, 6, 0.93 },
			{ -6, 9, 1.1 },
			{ -11, 9, 1.45 },
			{ -12, 6, 1.6 },
			{ -6, 4, 1.6 },
			{ -4, 2, 1.58 },
			{ -4, -6, 1.32 },
			{ -6, -11, 0.94 },
			{ -14, -14, 0.51 },
			{ -18, -11, 0.34 },
			{ -17, -6, 0.21 },
			{ -13, -6, 0.23 },
			{ -11, -9, 0.45 },
			{ -8, -8, 0.56 },
			{ -8, -5, 0.46 },
			{ -13, -4, 0.33 },
			{ -14, 0, 0.1 },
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
	-- Full width of 46 on the grid. The main straight blends back to racing width.
	local function half(d)
		local x = d % length
		if x > length * 0.5 then
			x -= length
		end
		local k = math.clamp(math.max(-100 - x, x - 220) / 260, 0, 1)
		local mix = k * k * (3 - 2 * k)
		local rate = (spec.width - 23) * 6 * k * (1 - k) / 260
		return 23 + (spec.width - 23) * mix, if x < 0 then -rate else rate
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
	}
	built[id] = r
	return r
end
return C
