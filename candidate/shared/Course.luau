-- Orbital Foundry. Periodic cubic uniform B-spline; Y is an independent smooth
-- function of XZ shared by the mesh and solver (no nearest-segment height jumps).
local M = {}
local controls = {
	{ -300, -200 },
	{ -70, -208 },
	{ 230, -210 },
	{ 360, -150 },
	{ 390, -10 },
	{ 290, 85 },
	{ 155, 50 },
	{ 95, 107 },
	{ 170, 210 },
	{ 62, 300 },
	{ -130, 282 },
	{ -173, 178 },
	{ -270, 108 },
	{ -365, 165 },
	{ -445, 62 },
	{ -380, -100 },
}
local function curve(u)
	local n = #controls
	local i = math.floor(u)
	local f = u - i
	local a, b, c, d =
		controls[(i - 1) % n + 1], controls[i % n + 1], controls[(i + 1) % n + 1], controls[(i + 2) % n + 1]
	local w = { (1 - f) ^ 3 / 6, (3 * f ^ 3 - 6 * f * f + 4) / 6, (-3 * f ^ 3 + 3 * f * f + 3 * f + 1) / 6, f ^ 3 / 6 }
	local h = { -(1 - f) ^ 2 / 2, (9 * f * f - 12 * f) / 6, (-9 * f * f + 6 * f + 3) / 6, f * f / 2 }
	local x, z, dx, dz = 0, 0, 0, 0
	for j, p in ipairs({ a, b, c, d }) do
		x += w[j] * p[1]
		z += w[j] * p[2]
		dx += h[j] * p[1]
		dz += h[j] * p[2]
	end
	local len = math.sqrt(dx * dx + dz * dz)
	return x, z, dx / len, dz / len
end
function M.surface(x, z)
	return 14 + 8 * math.sin(x / 141) + 5 * math.cos(z / 122) + 2 * math.sin((x - z) / 92)
end
function M.grade(x, z)
	return 8 / 141 * math.cos(x / 141) + 2 / 92 * math.cos((x - z) / 92),
		-5 / 122 * math.sin(z / 122) - 2 / 92 * math.cos((x - z) / 92)
end
function M.build(legacy, sprint)
	local width = 21
	local t = legacy.build(width)
	table.clear(t.rails)
	local seg, rows, cells = {}, {}, {}
	local total = 0
	local N = #controls * 8
	for i = 0, N do
		local x, z, dx, dz = curve(i / 8)
		local p = { x = x, z = z, dx = dx, dz = dz, s = total, w = width, y = M.surface(x, z) }
		if i > 0 then
			local a = rows[i]
			local ex, ez = x - a.x, z - a.z
			local l = math.sqrt(ex * ex + ez * ez)
			seg[i] = { a = a, b = p, s = total, len = l, dx = ex / l, dz = ez / l }
			total += l
			p.s = total
			for _, k in ipairs({ -1, 1 }) do
				local ax, az = a.x - a.dz * width * k, a.z + a.dx * width * k
				local bx, bz = x - dz * width * k, z + dx * width * k
				table.insert(
					t.rails,
					{ ax = ax, az = az, bx = bx, bz = bz, ay = M.surface(ax, az), by = M.surface(bx, bz), inside = -k }
				)
			end
			for gx = math.floor((math.min(a.x, x) - width - 4) / 64), math.floor((math.max(a.x, x) + width + 4) / 64) do
				for gz = math.floor((math.min(a.z, z) - width - 4) / 64), math.floor((math.max(a.z, z) + width + 4) / 64) do
					local key = gx * 10000 + gz
					cells[key] = cells[key] or {}
					table.insert(cells[key], seg[i])
				end
			end
		end
		rows[i + 1] = p
	end
	local function nearest(x, z)
		local dist, best = math.huge, 0
		for _, s in ipairs(cells[math.floor(x / 64) * 10000 + math.floor(z / 64)] or seg) do
			local k = math.clamp((x - s.a.x) * s.dx + (z - s.a.z) * s.dz, 0, s.len)
			local d = (x - s.a.x - k * s.dx) ^ 2 + (z - s.a.z - k * s.dz) ^ 2
			if d < dist then
				dist, best = d, s.s + k
			end
		end
		return best, dist
	end
	function t.sample(s)
		s = s % total
		local lo, hi = 1, N
		while lo < hi do
			local mid = math.floor((lo + hi) / 2)
			if seg[mid].s + seg[mid].len < s then
				lo = mid + 1
			else
				hi = mid
			end
		end
		local b = seg[lo]
		local u = (s - b.s) / b.len
		local x, z, dx, dz = curve((lo - 1 + u) / 8)
		return { x = x, z = z, y = M.surface(x, z), dx = dx, dz = dz, s = s, w = width }
	end
	function t.arcAt(x, z)
		local a = nearest(x, z)
		return a
	end
	function t.ground(x, z)
		local _, q = nearest(x, z)
		if q <= (width + 2) ^ 2 then
			return M.surface(x, z)
		end
		return nil
	end
	t.segments = seg
	t.sections = rows
	t.width = width
	t.length = total
	t.gates = {}
	for i = 1, 8 do
		t.gates[i] = t.sample(total * i / 8 * (if sprint then 0.82 else 1))
	end
	t.sprint = sprint
	return t
end
return M
