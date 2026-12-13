-- The three venues use this single planar service for steering, gates, HUD and road geometry.
local M = { extentX = 5760, extentZ = 4224 }
function M.surface(x, z)
	return 51
		+ 20 * math.sin(x / 720)
		+ 21 * math.sin(z / 640 + 0.4)
		+ 8 * math.sin((x + z) / 450)
		+ 4 * math.cos((x - 2 * z) / 625)
end
-- The fork spans an existing circular bend. Its faster inside line uses two tighter
-- arcs joined by their common tangent. Both lanes enter and leave at identical yaw.
local function curve(p, q, fork, cut, level)
	local x, z = q[1] - p[1], q[2] - p[2]
	local length = math.sqrt(x * x + z * z)
	local a, b = math.rad(p[3]), math.rad(q[3])
	if fork then
		local turn = b - a
		local half = turn / 2
		local heading = a + half
		assert(turn > 0 and turn < math.pi and math.abs(x * math.sin(heading) - z * math.cos(heading)) < 0.01)
		local r = if cut then ({ 450, 365, 285 })[level] else length / (2 * math.sin(half))
		local bend = r * half
		local straight = if cut then length - 2 * r * math.sin(half) else 0
		local span = bend * 2 + straight
		local function arc(yaw)
			return r * math.sin(yaw), -r * math.cos(yaw)
		end
		local x0, z0 = arc(a)
		local x1, z1 = arc(heading)
		return function(u)
			local s = u * span
			local lead = math.clamp(s - bend, 0, straight)
			local dx, dz
			if s < bend then
				dx, dz = arc(a + s / r)
			elseif s > bend + straight then
				dx, dz = arc(b - (span - s) / r)
			else
				dx, dz = x1, z1
			end
			return p[1] + dx - x0 + lead * x / length, p[2] + dz - z0 + lead * z / length
		end
	end
	local tension = length * (1 + 0.11 * (1 - math.cos(b - a)))
	local ax, az, bx, bz = tension * math.cos(a), tension * math.sin(a), tension * math.cos(b), tension * math.sin(b)
	return function(u)
		local f, g, h = u * u * (3 - 2 * u), u * (u - 1) ^ 2, u * u * (u - 1)
		return p[1] + x * f + ax * g + bx * h, p[2] + z * f + az * g + bz * h
	end
end
function M.build(legacy, sprint, def, geo, dives)
	local points = def.points
	local names = def.names
	local getHeight = geo.surface
	local forks = def.forks
	local t =
		{ sectors = {}, sections = {}, gates = {}, mapPaths = {}, rocks = {}, sprint = sprint, width = 113, length = 0 }
	local legacyTrack = legacy.build(20)
	table.clear(legacyTrack.rails)
	local function path(i, cut)
		local p = { rows = {}, len = 0, width = if cut then 51 else 116, cut = cut }
		local last
		local pos = curve(points[i], points[i % #points + 1], forks[i], cut, def.level)
		local dive = dives[i]
		local steps = if dive then 48 elseif cut then 44 elseif forks[i] then 36 else 28
		for k = 0, steps do
			local u = k / steps
			if dive then
				-- Reserve twenty short cells on the steepest part of the ramp.
				local start, q = points[i], points[i + 1]
				local endU = 0.31 + dive.span / math.sqrt((q[1] - start[1]) ^ 2 + (q[2] - start[2]) ^ 2)
				u = if k <= 10
					then 0.31 * k / 10
					elseif k <= 30 then 0.31 + (endU - 0.31) * (k - 10) / 20
					else endU + (1 - endU) * (k - 30) / 18
			end
			local x, z = pos(u)
			local x1, z1 = pos(u - 0.00001)
			local x2, z2 = pos(u + 0.00001)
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
	t.activeCount = #points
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
			local clear = true
			for _, lane in ipairs(t.mapPaths) do
				local _, d = t.project(lane, x, z)
				if d < r + (if lane.cut then 54 else 144) then
					clear = false
					break
				end
			end
			if clear then
				rock(x, z, r, 49 + (i * j * 19) % 135, "Mesa")
			end
		end
		if e.cut then
			-- An alternating slalom with progressively tighter margin. Polygon
			-- contact and the visible formation share this same base footprint.
			local count = def.level + 2
			for j = 1, count do
				local p = t.atLane(e.cut, e.cut.len * (0.24 + 0.52 * j / (count + 1)))
				local radius = 12 + ((j + i) % 3) * 2
				local gap = ({ 17, 12, 8 })[def.level]
				local off = (if (j + i) % 2 == 0 then 1 else -1) * (radius + gap)
				rock(p.x - p.dz * off, p.z + p.dx * off, radius, 30 + j * 4, "Needle")
			end
		end
	end
	-- Keep the robust swept solver, but only feed it the local set of octagon
	-- edges. Pad broad-phase bins for one full 60 Hz tick, including craft radius.
	-- Unusually large sweeps (editor probes) still see the whole course in order.
	local edges = legacyTrack.rails
	local all = table.clone(edges)
	local cells = {}
	local pad = 12
	for _, edge in ipairs(all) do
		local x0, x1 = math.min(edge.ax, edge.bx) - pad, math.max(edge.ax, edge.bx) + pad
		local z0, z1 = math.min(edge.az, edge.bz) - pad, math.max(edge.az, edge.bz) + pad
		for ix = math.floor(x0 / 128), math.floor(x1 / 128) do
			for iz = math.floor(z0 / 128), math.floor(z1 / 128) do
				local id = ix * 1000 + iz
				cells[id] = cells[id] or {}
				table.insert(cells[id], edge)
			end
		end
	end
	local active = all
	function t.sweep(x, z, dx, dz, r)
		local list = if math.max(math.abs(dx), math.abs(dz)) + r > pad
			then all
			else cells[math.floor(x / 128) * 1000 + math.floor(z / 128)]
		if not list then
			return x + dx, z + dz, 0, 0, false, 1
		end
		if active ~= list then
			table.clear(edges)
			table.move(list, 1, #list, 1, edges)
			active = list
		end
		return legacyTrack.sweep(x, z, dx, dz, r)
	end
	return t
end
return M
