-- Each sector is a directed diamond. An edge has three internal witness planes.
-- All alternatives have equal sporting weight, whatever their physical length.
local G = {}
function G.new(t, laps)
	return {
		next = 1,
		lap = 1,
		laps = laps,
		passed = 0,
		phase = "Countdown",
		clock = 0,
		wait = 3,
		finish = -1,
		anchor = t.sample(0),
		edge = nil,
		vis = { 0, 0 },
		fraction = 0,
		away = 0,
	}
end
local function cross(a, b, g, y, airborne)
	local p = (a.x - g.x) * g.dx + (a.z - g.z) * g.dz
	local q = (b.x - g.x) * g.dx + (b.z - g.z) * g.dz
	if p >= 0 or q < 0 or q <= p then
		return false
	end
	local u = -p / (q - p)
	local w = -(a.x + (b.x - a.x) * u - g.x) * g.dz + (a.z + (b.z - a.z) * u - g.z) * g.dx
	-- Only a simulated airborne body may clear the landing gate high.
	local ceiling = if airborne and g.maxAir then g.maxAir else 19
	if math.abs(w) <= g.w and y >= g.y - 19 and y <= g.y + ceiling then
		return true, u
	end
	return false
end
function G.leg(t, r, ax, az, bx, bz, y, dt, airborne)
	if r.phase ~= "Racing" or dt <= 0 or (bx - ax) ^ 2 + (bz - az) ^ 2 > (392 * dt + 0.015) ^ 2 then
		return
	end
	local e = t.sectors[r.next]
	for index = 1, 2 do
		local p = if index == 1 then e.main else e.cut
		if p and (r.edge == nil or r.edge == index) then
			local j = r.vis[index] + 1
			local g = p.witness[j]
			local yes, u = cross({ x = ax, z = az }, { x = bx, z = bz }, g, y, airborne)
			if yes then
				r.vis[index] = j
				r.anchor = g
				if j < 4 then
					r.edge = index
					return
				end
				r.passed += 1
				r.next += 1
				r.edge = nil
				r.vis = { 0, 0 }
				r.fraction = 0
				if r.next > t.activeCount then
					if r.lap == r.laps then
						r.phase = "Finished"
						r.finish = r.clock + u * dt
						r.clock = r.finish
						r.next = t.activeCount
					else
						r.next = 1
						r.lap += 1
					end
				end
				return
			end
		end
	end
end
function G.locate(t, r, x, z)
	local e = t.sectors[r.next]
	local best, choice, arc = math.huge, 1, 0
	for n = 1, 2 do
		local lane = if n == 1 then e.main else e.cut
		if lane and (not r.edge or r.edge == n) then
			local a, d = t.project(lane, x, z)
			if d < best then
				best, choice, arc = d, n, a
			end
		end
	end
	local path = if choice == 1 then e.main else e.cut
	local j = r.vis[choice]
	return math.clamp(arc / path.len, math.max(0, j / 4 - 0.24), math.min(0.999, j / 4 + 0.249)), best, path, arc
end
function G.prepare(t)
	for _, s in ipairs(t.sectors) do
		for _, p in ipairs({ s.main, s.cut }) do
			p.witness = {}
			for k = 1, 4 do
				p.witness[k] = t.atLane(p, p.len * k / 4)
			end
		end
	end
	return t
end
return G
