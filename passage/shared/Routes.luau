-- Course revision A: the same ribbon samples describe rendering, distance, rails and camera clearance.
local R = { revision = "passage-1" }
local rhythm = {
	Copper = { "Open", "Road", "Canyon", "Tunnel", "Open", "Road", "Bridge", "Open", "Road" },
	Metro = { "Open", "Road", "Open", "Tunnel", "Bridge", "Open", "Road", "Canyon", "Open", "Road" },
	Fjord = { "Open", "Road", "Canyon", "Bridge", "Open", "Tunnel", "Road", "Open", "Canyon", "Road" },
}
local half = { Open = 111, Road = 52, Canyon = 34, Tunnel = 32, Bridge = 38, Cut = 28 }
local labels = {
	Open = "추월 평원",
	Road = "유도 도로",
	Canyon = "협곡",
	Tunnel = "터널",
	Bridge = "교량",
	Cut = "지름길",
}
local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
function R.build(t, legacy)
	local native = t.geo.surface
	local oldGround = t.ground
	local grid = {}
	local rails = legacy.build(20)
	table.clear(rails.rails)
	local railGrid = {}
	local cells = 128
	local function id(x, z)
		return math.floor(x / cells) * 8192 + math.floor(z / cells)
	end
	local function index(g, s, x, z, xx, zz, pad)
		for i = math.floor((math.min(x, xx) - pad) / cells), math.floor((math.max(x, xx) + pad) / cells) do
			for j = math.floor((math.min(z, zz) - pad) / cells), math.floor((math.max(z, zz) + pad) / cells) do
				local k = i * 8192 + j
				g[k] = g[k] or {}
				table.insert(g[k], s)
			end
		end
	end
	local defs = rhythm[t.venue.theme]
	t.ribbon = {}
	t.signs = {}
	for i, e in ipairs(t.sectors) do
		for n, path in ipairs({ e.main, e.cut }) do
			local kind = if n == 2 then "Cut" else defs[i]
			local rows = path.rows
			for j, p in ipairs(rows) do
				local u = (j - 1) / (#rows - 1)
				local blend = smooth(math.min(u, 1 - u) / 0.19)
				local w = 57 + (half[kind] - 57) * blend
				p.edge = w
				p.roadKind = kind
				p.w = w
				p.lift = if kind == "Bridge" then 19 * math.sin(math.pi * u) ^ 2 else 0
			end
			for j = 1, #rows - 1 do
				local a, b = rows[j], rows[j + 1]
				local walled = (kind == "Tunnel" or kind == "Bridge" or kind == "Canyon") and j >= 5 and j <= #rows - 5
				local s = {
					a = a,
					b = b,
					kind = kind,
					i = i,
					j = j,
					wall = walled,
					roof = walled and kind == "Tunnel",
					cut = n == 2,
				}
				s.h = if kind == "Canyon" then 19 + 6 * math.sin(j * 0.47) elseif kind == "Tunnel" then 22 else 3
				table.insert(t.ribbon, s)
				index(grid, s, a.x, a.z, b.x, b.z, 150)
				if walled then
					for _, side in ipairs({ -1, 1 }) do
						local w = {
							ax = a.x - a.dz * a.edge * side,
							az = a.z + a.dx * a.edge * side,
							bx = b.x - b.dz * b.edge * side,
							bz = b.z + b.dx * b.edge * side,
						}
						index(railGrid, w, w.ax, w.az, w.bx, w.bz, 6)
					end
				end
				if j == 3 or ((j == 17 or j == #rows - 4) and n == 2) then
					table.insert(t.signs, {
						p = a,
						text = if n == 2 and j == #rows - 4
							then "↗  REJOIN"
							elseif n == 2 then "◇ SHORTCUT"
							elseif e.cut then "Y   SPLIT"
							else string.upper(kind),
						cut = n == 2,
					})
				end
			end
			for k, g in ipairs(path.witness) do
				local q = t.atLane(path, path.len * k / 4)
				local u = q.u or k / 4
				g.w = 57 + (half[kind] - 57) * smooth(math.min(u, 1 - u) / 0.19)
			end
		end
	end
	function t.roadAt(x, z)
		local seg, u, dist = nil, 0, math.huge
		for _, s in ipairs(grid[id(x, z)] or {}) do
			local ax, az = s.b.x - s.a.x, s.b.z - s.a.z
			local dx, dz = x - s.a.x, z - s.a.z
			local k = math.clamp((dx * ax + dz * az) / (ax * ax + az * az), 0, 1)
			local d = (dx - k * ax) ^ 2 + (dz - k * az) ^ 2
			if d < dist then
				seg, u, dist = s, k, d
			end
		end
		if seg then
			return seg,
				math.sqrt(dist),
				seg.a.edge + (seg.b.edge - seg.a.edge) * u,
				seg.a.lift + (seg.b.lift - seg.a.lift) * u
		end
		return nil, math.huge, 0, 0
	end
	function t.geo.bed(x, z)
		local s, d, w, l = t.roadAt(x, z)
		return native(x, z) - (if s and s.kind == "Bridge" then l * 0.75 * smooth((w + 63 - d) / 55) else 0)
	end
	function t.geo.surface(x, z)
		local s, d, w, l = t.roadAt(x, z)
		if not s then
			return native(x, z)
		end
		-- No second drivable layer below a deck. Rail blocks the edge; outer banks slope down into the ravine.
		local bed = native(x, z) - (if s.kind == "Bridge" then l * 0.75 * smooth((w + 63 - d) / 55) else 0)
		return bed + (1.6 + l + (if s.kind == "Bridge" then l * 0.75 else 0)) * smooth((w + 10 - d) / 10)
	end
	function t.geo.grade(x, z)
		return (t.geo.surface(x + 0.25, z) - t.geo.surface(x - 0.25, z)) * 2,
			(t.geo.surface(x, z + 0.25) - t.geo.surface(x, z - 0.25)) * 2
	end
	function t.ground(x, z)
		return if oldGround(x, z) then t.geo.surface(x, z) else nil
	end
	for _, e in ipairs(t.sectors) do
		for _, p in ipairs({ e.main, e.cut }) do
			for _, g in ipairs(p.witness) do
				g.y = t.geo.surface(g.x, g.z)
			end
		end
	end
	local prev = t.sweep
	function t.sweep(x, z, dx, dz, r)
		local ax, az, nx, nz, hit, u = prev(x, z, dx, dz, r)
		local nearby = railGrid[id(x, z)]
		local dest = railGrid[id(x + dx, z + dz)]
		if nearby or dest then
			table.clear(rails.rails)
			for _, a in ipairs(nearby or {}) do
				table.insert(rails.rails, a)
			end
			if dest ~= nearby then
				for _, a in ipairs(dest or {}) do
					table.insert(rails.rails, a)
				end
			end
			local xx, zz, rx, rz, h, v = rails.sweep(x, z, dx, dz, r)
			if h and (not hit or v < u) then
				return xx, zz, rx, rz, h, v
			end
		end
		return ax, az, nx, nz, hit, u
	end
	function t.roof(x, z)
		local s, d, w = t.roadAt(x, z)
		return if s and s.roof and d <= w + 2 then native(x, z) + 1.6 + s.h else nil
	end
	function t.nav(x, z, yaw)
		local s, d, w = t.roadAt(x, z)
		if not s then
			return "경로 복귀  ·  R", false
		end
		return if d > w + 12
			then "노면 이탈  ·  R"
			elseif math.cos(yaw) * s.a.dx + math.sin(yaw) * s.a.dz < -0.35 then "역주행  ↶"
			else labels[s.kind],
			s.roof and d < w
	end
	t.native = native
	t.revision = R.revision
	return t
end
function R.drive(d, t)
	local engine = table.clone(d)
	function engine.step(s, ...)
		d.step(s, ...)
		local cap = t.roof(s.x, s.z)
		if cap and s.y > cap - 1.6 then
			s.y = cap - 1.6
			s.vy = math.min(0, s.vy)
		end
	end
	return engine
end
function R.clearance(t, other)
	return function(x, y, z, dx, dy, dz)
		local v = other(x, y, z, dx, dy, dz)
		for i = 1, 16 do
			local u = v * i / 16
			local xx, zz = x + dx * u, z + dz * u
			local s, d, w = t.roadAt(xx, zz)
			if s and s.wall then
				local floor = t.native(xx, zz) + 1.6
				local yy = y + dy * u
				if
					(math.abs(d - w) < 3.2 and yy < floor + s.a.lift + s.h + 1)
					or (s.roof and d < w + 2 and yy >= floor + s.h - 1 and yy <= floor + s.h + 4)
				then
					return math.max(0, u - v / 16)
				end
			end
		end
		return v
	end
end
return R
