-- All rules below operate on server-created entries. A client selects a mode or presses an input.
local L = {}
-- Used only by practice opponents and test replays. Human physics never receives a target.
function L.pilot(sim, t, short, boost, drift)
	local r = sim.race
	local c = sim.car
	local sector = t.sectors[r and r.next or 1]
	local lane = if short and sector.cut then sector.cut else sector.main
	local d = t.project(lane, c.x, c.z)
	local look = 48 + math.sqrt(c.vx ^ 2 + c.vz ^ 2) * 0.27
	local nextSector = t.sectors[((r and r.next or 1) % #t.sectors) + 1]
	local q = if d + look <= lane.len
		then t.atLane(lane, d + look)
		else t.atLane(if short and nextSector.cut then nextSector.cut else nextSector.main, d + look - lane.len)
	local err = math.atan2(q.z - c.z, q.x - c.x) - c.yaw
	err = math.atan2(math.sin(err), math.cos(err))
	local m = 1 + (if err > 0.022 then 8 elseif err < -0.022 then 4 else 0)
	if drift and math.abs(err) > 0.08 then
		m += 16
	end
	if boost and c.charge >= 0.999 and math.sqrt(c.vx ^ 2 + c.vz ^ 2) > 50 and math.abs(err) < 0.09 then
		m += 32
	end
	return m
end
function L.order(entries, t, R)
	local rows = {}
	for id, e in pairs(entries) do
		local r = e.sim.race
		table.insert(rows, {
			id = id,
			status = if e.left then "DNF" elseif r.phase == "Countdown" then "Racing" else r.phase,
			time = r.finish,
			progress = e.sim.progress(),
		})
	end
	return R.ranking(rows)
end
function L.item(e, all, now)
	if e.left or e.sim.race.phase ~= "Racing" or not e.item or now < (e.cool or 0) then
		return false
	end
	if e.item == "Shield" then
		e.shield = now + 4
	else
		local c = e.sim.car
		local near, dist = nil, 65 ^ 2
		for _, p in pairs(all) do
			if p ~= e and not p.left and (not e.team or e.team ~= p.team) and p.sim.race.phase == "Racing" then
				local k = p.sim.car
				local x, z = k.x - c.x, k.z - c.z
				local d = x * x + z * z
				if d < dist and x * math.cos(c.yaw) + z * math.sin(c.yaw) > 0 then
					near, dist = p, d
				end
			end
		end
		if not near then
			return false
		end
		if (near.shield or 0) > now then
			near.shield = 0
		else
			near.slow = now + 1.15
		end
	end
	e.cool = now + 0.6
	e.item = nil
	return true
end
function L.bump(a, b)
	local x, z = b.x - a.x, b.z - a.z
	local len = math.sqrt(x * x + z * z)
	if len >= 4 or math.abs(a.y - b.y) > 2.6 then
		return
	end
	if len < 0.001 then
		x, z = 1, 0
	else
		x /= len
		z /= len
	end
	local closing = (a.vx - b.vx) * x + (a.vz - b.vz) * z
	if closing <= 0 then
		return
	end
	local impulse = math.min(12, closing * 0.42)
	a.vx -= impulse * x
	a.vz -= impulse * z
	b.vx += impulse * x
	b.vz += impulse * z
end
function L.teamPoints(rows, entries)
	local scores = { 0, 0 }
	for i, r in ipairs(rows) do
		local team = entries[r.id].team
		if team and r.status == "Finished" then
			scores[team] += 9 - i
		end
	end
	return scores
end
return L
