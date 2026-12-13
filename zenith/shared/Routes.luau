-- A single ribbon feeds the visual meshes, the driving surface, rails and race guidance.
local R = { revision = "zenith-1" }
local rhythm = {
	Copper = { "Open", "Road", "Road", "Canyon", "Bridge", "Dive", "Open", "Road", "Road", "Tunnel", "Canyon", "Open" },
	Metro = {
		"Open",
		"Bridge",
		"Road",
		"Tunnel",
		"Canyon",
		"Road",
		"Bridge",
		"Dive",
		"Open",
		"Road",
		"Tunnel",
		"Road",
		"Canyon",
		"Open",
	},
	Fjord = {
		"Open",
		"Canyon",
		"Dive",
		"Bridge",
		"Road",
		"Tunnel",
		"Canyon",
		"Road",
		"Open",
		"Dive",
		"Bridge",
		"Road",
		"Canyon",
		"Tunnel",
		"Road",
		"Open",
	},
}
local widths = {
	{ Open = 123, Road = 74, Canyon = 49, Tunnel = 44, Bridge = 52, Dive = 95, Cut = 30 },
	{ Open = 113, Road = 59, Canyon = 37, Tunnel = 35, Bridge = 41, Dive = 80, Cut = 24 },
	{ Open = 99, Road = 47, Canyon = 28, Tunnel = 27, Bridge = 31, Dive = 69, Cut = 19 },
}
local labels = {
	Open = "추월 구간",
	Road = "본선",
	Canyon = "협곡",
	Tunnel = "터널",
	Bridge = "교량",
	Cut = "위험 지름길",
	Dive = "낙하 구간",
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
	local half = widths[t.venue.level]
	assert(#defs == #t.sectors, "Missing sector profile")
	local function width(kind, u)
		return 63 + (half[kind] - 63) * smooth(math.min(u, 1 - u) / 0.19)
	end
	t.ribbon = {}
	t.signs = {}
	for i, e in ipairs(t.sectors) do
		for n, path in ipairs({ e.main, e.cut }) do
			local kind = if n == 2 then "Cut" else defs[i]
			local rows = path.rows
			for j, p in ipairs(rows) do
				local u = p.u
				local w = width(kind, u)
				p.edge = w
				p.roadKind = kind
				p.w = w
				p.lift = if kind == "Bridge" then 19 * math.sin(math.pi * u) ^ 2 else 0
			end
			for j = 1, #rows - 1 do
				local a, b = rows[j], rows[j + 1]
				local walled = (kind == "Tunnel" or kind == "Bridge" or kind == "Canyon")
					and a.u >= 0.12
					and b.u <= 0.88
				if kind == "Cut" and a.u >= 0.22 and b.u <= 0.78 then
					-- Begin guard beams only when the two road envelopes have parted.
					local _, da = t.project(e.main, a.x, a.z)
					local _, db = t.project(e.main, b.x, b.z)
					walled = math.min(da, db) > math.max(63, half.Road) + math.max(a.edge, b.edge) + 4
				end
				local s = {
					a = a,
					b = b,
					kind = kind,
					i = i,
					j = j,
					wall = walled,
					roof = walled and kind == "Tunnel",
					cut = n == 2,
					dive = kind == "Dive",
				}
				s.h = if kind == "Canyon"
					then 34 + 11 * math.sin(j * 0.47)
					elseif kind == "Tunnel" then 25
					elseif s.cut then 4.5
					else 3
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
				local sign
				if n == 2 and j == 8 then
					sign = "!   좁은 길"
				elseif n == 2 and j == #rows - 5 then
					sign = "↖   합류"
				elseif n == 1 and j == 3 and not e.cut then
					sign = string.format("%02d  /  %s", i, labels[kind])
				elseif s.dive and a.u < 0.26 and b.u >= 0.26 then
					sign = "▼  다이빙"
				elseif n == 1 and j == #rows - 4 then
					local nextE = t.sectors[i % #t.sectors + 1]
					if nextE.cut then
						sign = "본선  /  지름길 ↗"
					elseif i == #t.sectors then
						sign = "FINISH"
					end
				end
				if sign then
					table.insert(t.signs, { p = a, text = sign, cut = n == 2 or (j == #rows - 4 and i ~= #t.sectors) })
				end
			end
			for k, g in ipairs(path.witness) do
				g.w = width(kind, k / 4)
				g.maxAir = if kind == "Dive" and k == 2 then t.dives[i].drop + 22 else nil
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
				if seg.kind == "Bridge" then 19 * math.sin(math.pi * (seg.a.u + (seg.b.u - seg.a.u) * u)) ^ 2 else 0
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
			elseif s.dive and s.a.u < 0.40 then "다이빙  ·  착지선 정렬"
			elseif s.dive and s.a.u < 0.65 then "착지 구간"
			elseif s.cut and s.a.u > 0.76 then "본선 합류"
			elseif s.a.u > 0.82 and t.sectors[s.i % #t.sectors + 1].cut then "우측 지름길  ↗"
			else labels[s.kind],
			s.roof and d < w
	end
	t.native = native
	t.revision = R.revision
	return t
end
-- In free fall follow the velocity, not the floor far below the hull.
function R.pitch(t, body)
	if body.ground == false then
		local theta = math.atan2(body.vy, math.max(20, math.sqrt(body.vx ^ 2 + body.vz ^ 2)))
		-- Begin leveling out above the landing so the nose clears the deck.
		local height = body.y - t.geo.surface(body.x, body.z)
		return math.clamp(theta, -0.58, 0.42) * (if body.vy < -20 then 0.14 + 0.86 * smooth((height - 2.4) / 24) else 1)
	end
	local gx, gz = t.geo.grade(body.x, body.z)
	return math.atan(gx * math.cos(body.yaw) + gz * math.sin(body.yaw))
end
function R.drive(d, t)
	local engine = table.clone(d)
	function engine.step(s, ...)
		local x, z, grounded, vy = s.x, s.z, s.ground, s.vy
		d.step(s, ...)
		if grounded and not s.collision then
			-- Local one-way takeoff strip, no rail or horizontal acceleration.
			-- A slow craft can instead follow the continuous road underneath.
			for _, drop in pairs(t.dives) do
				local along = (x - drop.x) * drop.dx + (z - drop.z) * drop.dz
				local travel = (s.x - x) * drop.dx + (s.z - z) * drop.dz
				if along < 0 and along + travel >= 0 and s.vx * drop.dx + s.vz * drop.dz >= 110 then
					local seg, dist, half = t.roadAt(s.x, s.z)
					if seg and seg.dive and dist <= half then
						s.vy = vy + 10
						s.ground = false
					end
				end
			end
		end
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
