-- Physical branch clearance and course geometry measured from the same data used by both peers.
local series = require("../zenith/shared/Series")
local core = require("../zenith/shared/Course")
local gates = require("../zenith/shared/Sectors")
local routes = require("../zenith/shared/Routes")
local legacy = require("../src/shared/Track")
local rules = require("../expanse/shared/FlightRules")
local fleet = series.fleet(rules.fleet(require("../candidate/shared/Fleet")))
local c = fleet.tune(require("../src/shared/Tune"), fleet.profile(), "Sable", false)
local keys = rules.keys(require("../src/shared/Controls"))
local control = require("../expanse/shared/Arcade")
local drive = require("../src/shared/Driving")
local contact = require("../expanse/shared/Contact")
assert(#series.keys == 3 and not series.venues.Run and c.laps == 1)
local function continuous(a, b)
	assert((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 < 0.001 ^ 2, "disconnected edge")
	assert(a.dx * b.dx + a.dz * b.dz > 0.999999, "yaw discontinuity")
end
local function nearRadius(lane)
	local radius = math.huge
	for j = 1, #lane.rows - 1 do
		local p, q = lane.rows[j], lane.rows[j + 1]
		local yaw = math.atan2(p.dx * q.dz - p.dz * q.dx, p.dx * q.dx + p.dz * q.dz)
		assert(q.s > p.s)
		if math.abs(yaw) > 1e-8 then
			radius = math.min(radius, (q.s - p.s) / math.abs(yaw))
		end
	end
	return radius
end
-- Start before each exposed edge, holding gas at the same speed and heading.
-- Offset is inside the guard rail. The first contact must therefore be a visible needle.
local function impact(engine, t, p, offset)
	local x = p.x - p.dx * 58 - p.dz * offset
	local z = p.z - p.dz * 58 + p.dx * offset
	local car = engine.new(x, z, t.ground(x, z) + c.hover, math.atan2(p.dz, p.dx))
	car.vx, car.vz = p.dx * c.top, p.dz * c.top
	for _ = 1, 40 do
		engine.step(car, keys.decode(1), c, c.step, t.ground, t.sweep)
		if car.collision then
			return car.impact
		end
	end
	return 0
end
local function hazards(t, engine, cut): (number, number, number)
	local count = 0
	local weak = math.huge
	local previousSign = 0
	local gap = math.huge
	for _, r in ipairs(t.rocks) do
		if r.id ~= "Needle" then
			continue
		end
		local s, d = t.project(cut, r.x, r.z)
		if d > 64 then
			continue
		end
		local p = t.atLane(cut, s)
		local seg, _, w = t.roadAt(p.x, p.z)
		assert(seg.cut and seg.wall)
		local sign = math.sign((r.z - p.z) * p.dx - (r.x - p.x) * p.dz)
		assert(sign ~= previousSign and d > r.r + c.radius + 4)
		previousSign = sign
		gap = math.min(gap, d - r.r)
		local aligned = impact(engine, t, p, 0)
		local misaligned = impact(engine, t, p, sign * (w - c.radius - 1))
		assert(aligned == 0 and misaligned > c.wallBreakSpeed)
		weak = math.min(weak, misaligned)
		count += 1
	end
	assert(count - 2 == t.venue.level)
	return count, gap, weak
end
-- Recreate the unculled collision set in authoring order and compare every hit/normal.
local function compareBroadphase(course)
	local ref = legacy.build(20)
	table.clear(ref.rails)
	for _, r in ipairs(course.rocks) do
		for i, a in ipairs(r.ring) do
			local b = r.ring[i % #r.ring + 1]
			table.insert(ref.rails, { ax = a.x, az = a.z, bx = b.x, bz = b.z, inside = -1 })
		end
	end
	for _, r in ipairs(course.rocks) do
		for i = 1, 12 do
			local dx, dz = math.cos(i), math.sin(i)
			local x, z = r.x + dx * (r.r + 4), r.z + dz * (r.r + 4)
			local step = if i == 12 then 23 else 4
			local a = { ref.sweep(x, z, -dx * step, -dz * step, c.radius) }
			local b = { course.sweep(x, z, -dx * step, -dz * step, c.radius) }
			for k = 1, 6 do
				assert(a[k] == b[k], "spatial index changed collision")
			end
		end
	end
end
local previousRadius, previousMargin = math.huge, math.huge
for level, key in ipairs(series.keys) do
	local t = series.track(core, legacy, gates, key)
	compareBroadphase(t)
	routes.build(t, legacy)
	local engine = routes.drive(control(drive, contact, t.geo), t)
	local old = require("../expanse/shared/Series").track(require("../expanse/shared/Course"), legacy, gates, key)
	local ratio = t.length / old.length
	assert(ratio > 1.8 and ratio < 2.25)
	assert(t.venue.level == level and #t.ribbon <= 600 and #t.sectors == t.activeCount)
	local radius, margin = math.huge, math.huge
	local dives, branches = 0, 0
	local gain = 0
	for i, e in ipairs(t.sectors) do
		local m, q = e.main, e.cut
		continuous(m.rows[#m.rows], t.sectors[i % #t.sectors + 1].main.rows[1])
		radius = math.min(radius, nearRadius(m))
		for _, p in ipairs(m.rows) do
			assert(math.abs(p.x) + p.w < core.extentX and math.abs(p.z) + p.w < core.extentZ)
			local _, _, _, _, hit = t.sweep(p.x, p.z, p.dx, p.dz, c.radius)
			assert(not hit)
		end
		if t.dives[i] then
			dives += 1
			local d = t.dives[i]
			local endX, endZ = d.x + d.dx * d.span, d.z + d.dz * d.span
			local height = t.ground(d.x, d.z) - t.ground(endX, endZ)
			assert(math.abs(height - d.drop) < 18)
			local errorPeak = 0
			for j = 1, #m.rows - 1 do
				local p, b = m.rows[j], m.rows[j + 1]
				local y = t.native((p.x + b.x) / 2, (p.z + b.z) / 2)
				errorPeak = math.max(errorPeak, math.abs(y - (p.y + b.y) / 2))
			end
			assert(errorPeak < 1)
			print(string.format("%s #%02d ramp %.1f studs, peak midpoint error %.3f", key, i, height, errorPeak))
		end
		if q then
			continuous(m.rows[1], q.rows[1])
			continuous(m.rows[#m.rows], q.rows[#q.rows])
			assert(nearRadius(q) > 240 and m.len - q.len > 210)
			for k = 1, 3 do
				local g = q.witness[k]
				local _, d = t.project(m, g.x, g.z)
				assert(d > g.w + m.witness[k].w + 50)
			end
			gain += m.len - q.len
			local count, gap, weak = hazards(t, engine, q)
			margin = math.min(margin, gap)
			branches += 1
			print(
				string.format(
					"%s #%02d advantage %.1f studs, %d hazards, minimum failed-line impact %.1f stud/s",
					key,
					i,
					m.len - q.len,
					count,
					weak
				)
			)
		end
	end
	assert(dives == (if level == 3 then 2 else 1) and branches == 2)
	assert(radius > 230 and radius < previousRadius and margin < previousMargin)
	previousRadius, previousMargin = radius, margin
	print(
		string.format(
			"PASS %s %.2f→%.2f (%.3fx), both shortcuts %.2f, tightest main radius %.1f, center-to-needle gap %.1f",
			key,
			old.length,
			t.length,
			ratio,
			t.length - gain,
			radius,
			margin
		)
	)
end
