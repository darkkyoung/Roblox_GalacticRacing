-- Copper Meridian. Sectors describe legal sporting progress; the entire basin has ground.
local M = { extentX = 2880, extentZ = 2112 }
local originalPoints = {
	{ -900, -1290 },
	{ 830, -1280 },
	{ 1880, -840 },
	{ 2220, 130 },
	{ 1310, 1130 },
	{ 80, 1390 },
	{ -1280, 1170 },
	{
		-2070,
		480,
	},
	{
		-2040,
		-560,
	},
}
local originalNames = {
	"발사 평원",
	"유리바람 갈림길",
	"집광탑",
	"구름다리",
	"소금 호수",
	"침식문 갈림길",
	"거울 절벽",
	"낙조 분지",
	"귀환 직선",
}
local function height(x, z)
	return 28
		+ 15 * math.sin(x / 570)
		+ 16 * math.sin(z / 470 + 0.4)
		+ 6 * math.sin((x + z) / 280)
		+ 3 * math.cos((x - 2 * z) / 430)
end
M.surface = height
function M.grade(x, z)
	local a = 6 / 280 * math.cos((x + z) / 280)
	local b = 3 / 430 * math.sin((x - 2 * z) / 430)
	return 15 / 570 * math.cos(x / 570) + a - b, 16 / 470 * math.cos(z / 470 + 0.4) + a + 2 * b
end
function M.build(legacy, sprint, def, geo)
	local points = if def and def.points then def.points else originalPoints
	local names = if def and def.names then def.names else originalNames
	local getHeight = (geo or M).surface
	local forks = if def and def.forks then def.forks else { [2] = true, [6] = true }
	local function point(i)
		return points[(i - 1) % #points + 1]
	end
	local function pos(i, u, cut)
		local a, b, c, d = point(i - 1), point(i), point(i + 1), point(i + 2)
		local function h(j)
			return 0.5
				* (
					(2 * b[j])
					+ (-a[j] + c[j]) * u
					+ (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * u ^ 2
					+ (-a[j] + 3 * b[j] - 3 * c[j] + d[j]) * u ^ 3
				)
		end
		local x, z = h(1), h(2)
		if forks[i] then
			local dx, dz = c[1] - b[1], c[2] - b[2]
			local len = math.sqrt(dx * dx + dz * dz)
			local bulge = if cut then 64 else -340
			local k = bulge * math.sin(math.pi * u) ^ 2
			x -= dz / len * k
			z += dx / len * k
		end
		return x, z
	end
	local t =
		{ sectors = {}, sections = {}, gates = {}, mapPaths = {}, rocks = {}, sprint = sprint, width = 113, length = 0 }
	local legacyTrack = legacy.build(20)
	table.clear(legacyTrack.rails)
	local function path(i, cut)
		local p = { rows = {}, len = 0, width = if cut then 51 else 116, cut = cut }
		local last
		for k = 0, 32 do
			local u = k / 32
			local x, z = pos(i, u, cut)
			local x1, z1 = pos(i, u - 0.00001, cut)
			local x2, z2 = pos(i, u + 0.00001, cut)
			local l = math.sqrt((x2 - x1) ^ 2 + (z2 - z1) ^ 2)
			if last then
				p.len += math.sqrt((x - last.x) ^ 2 + (z - last.z) ^ 2)
			end
			local v = {
				x = x,
				z = z,
				y = getHeight(x, z),
				dx = (x2 - x1) / l,
				dz = (z2 - z1) / l,
				s = p.len,
				w = p.width,
				u = u,
			}
			table.insert(p.rows, v)
			last = v
		end
		table.insert(t.mapPaths, p)
		return p
	end
	for i = 1, #points do
		local p = path(i, false)
		local q = if forks[i] then path(i, true) else nil
		local e = { main = p, cut = q, name = names[i], start = t.length }
		t.sectors[i] = e
		for j = 1, #p.rows - 1 do
			table.insert(t.sections, p.rows[j])
		end
		t.length += p.len
		t.gates[i] = table.clone(p.rows[#p.rows])
		t.gates[i].s = t.length
	end
	t.activeCount = if sprint then 7 else #points
	function t.atLane(p, d)
		d = math.clamp(d, 0, p.len)
		local lo, hi = 1, #p.rows - 1
		while lo < hi do
			local m = (lo + hi) // 2
			if p.rows[m + 1].s < d then
				lo = m + 1
			else
				hi = m
			end
		end
		local a, b = p.rows[lo], p.rows[lo + 1]
		local u = (d - a.s) / (b.s - a.s)
		local x, z = a.x + (b.x - a.x) * u, a.z + (b.z - a.z) * u
		return {
			x = x,
			z = z,
			y = getHeight(x, z),
			dx = a.dx + (b.dx - a.dx) * u,
			dz = a.dz + (b.dz - a.dz) * u,
			w = p.width,
			s = d,
		}
	end
	function t.project(p, x, z)
		local best, arc = math.huge, 0
		for i = 1, #p.rows - 1 do
			local a, b = p.rows[i], p.rows[i + 1]
			local dx, dz = b.x - a.x, b.z - a.z
			local u = math.clamp(((x - a.x) * dx + (z - a.z) * dz) / (dx ^ 2 + dz ^ 2), 0, 1)
			local d = (x - a.x - u * dx) ^ 2 + (z - a.z - u * dz) ^ 2
			if d < best then
				best = d
				arc = a.s + u * (b.s - a.s)
			end
		end
		return arc, math.sqrt(best)
	end
	function t.sample(d)
		d = d % t.length
		for _, e in ipairs(t.sectors) do
			if d <= e.start + e.main.len then
				return t.atLane(e.main, d - e.start)
			end
		end
		return t.sections[1]
	end
	function t.arcAt(x, z)
		local best, arc = math.huge, 0
		for _, e in ipairs(t.sectors) do
			local a, d = t.project(e.main, x, z)
			if d < best then
				arc = e.start + a
				best = d
			end
		end
		return arc
	end
	function t.ground(x, z)
		if math.abs(x) > M.extentX or math.abs(z) > M.extentZ then
			return nil
		end
		return getHeight(x, z)
	end
	-- Convex polygon perimeter, with its own visual vertices; no blanket roadside rails.
	local function rock(x, z, r, h, id)
		local ring = {}
		for j = 0, 7 do
			local a = j * math.pi / 4 + 0.17
			ring[j + 1] = { x = x + r * math.cos(a), z = z + r * math.sin(a) }
		end
		table.insert(t.rocks, { x = x, z = z, r = r, h = h, id = id, ring = ring })
		for j, a in ipairs(ring) do
			local b = ring[j % #ring + 1]
			table.insert(legacyTrack.rails, { ax = a.x, az = a.z, bx = b.x, bz = b.z, inside = -1 })
		end
	end
	for i, e in ipairs(t.sectors) do
		for j = 1, 5 do
			local p = t.atLane(e.main, e.main.len * (j - 0.35) / 5)
			local k = if j % 2 == 0 then 1 else -1
			local off = k * (186 + (j * i * 11) % 155)
			local x, z = p.x - p.dz * off, p.z + p.dx * off
			local r = 35 + (i * j * 7) % 52
			local d = nil
			if e.cut then
				local _, dist = t.project(e.cut, x, z)
				d = dist
			end
			if not d or d > r + 71 then
				rock(x, z, r, 49 + (i * j * 19) % 135, "Mesa")
			end
		end
		if e.cut then
			for j = 1, 3 do
				local p = t.atLane(e.cut, e.cut.len * (0.24 + j * 0.13))
				local off = (if j % 2 == 0 then 1 else -1) * (24 + j * 3)
				rock(p.x - p.dz * off, p.z + p.dx * off, 15 + j * 2, 24 + j * 5, "Needle")
			end
		end
	end
	local occupied = {}
	for _, r in ipairs(t.rocks) do
		for ix = math.floor((r.x - r.r) / 160), math.floor((r.x + r.r) / 160) do
			for iz = math.floor((r.z - r.r) / 160), math.floor((r.z + r.r) / 160) do
				occupied[ix * 1000 + iz] = true
			end
		end
	end
	function t.sweep(x, z, dx, dz, r)
		for ix = math.floor((math.min(x, x + dx) - r) / 160), math.floor((math.max(x, x + dx) + r) / 160) do
			for iz = math.floor((math.min(z, z + dz) - r) / 160), math.floor((math.max(z, z + dz) + r) / 160) do
				if occupied[ix * 1000 + iz] then
					return legacyTrack.sweep(x, z, dx, dz, r)
				end
			end
		end
		return x + dx, z + dz, 0, 0, false, 1
	end
	return t
end
return M
