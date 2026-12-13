local C = require("../src/shared/Tune")
local old = require("../src/shared/Track")
local base = require("../src/shared/Driving")
local race = require("../src/shared/Race")
local rules = require("../expanse/shared/FlightRules")
local F = rules.fleet(require("../candidate/shared/Fleet"))
local K = rules.keys(require("../src/shared/Controls"))
local T = require("../expanse/shared/Course")
local G = require("../expanse/shared/Sectors")
local L = require("../expanse/shared/League")
local contact = require("../expanse/shared/Contact")
local A = require("../expanse/shared/Arcade")
local D = A(base, contact, T)
local S = require("../expanse/shared/Session")(G)
local t = G.prepare(T.build(old, false))
local c = F.tune(C, F.profile(), "Sable", false)
local function witness(r, p, d, reverse, span)
	local g = p.witness[d]
	local a = (if reverse then -1 else 1) * (span or 1)
	G.leg(t, r, g.x - g.dx * a, g.z - g.dz * a, g.x + g.dx * a, g.z + g.dz * a, g.y + c.hover, 1 / 60)
end
local r = G.new(t, 2)
r.phase = "Racing"
r.next = 2
local e = t.sectors[2]
witness(r, e.main, 2)
witness(r, e.main, 1, true)
witness(r, e.main, 1, false, 100)
assert(not r.edge and r.vis[1] == 0)
witness(r, e.cut, 1)
assert(r.edge == 2)
witness(r, e.main, 2)
assert(r.vis[2] == 1)
for j = 2, 4 do
	witness(r, e.cut, j)
end
assert(r.next == 3 and r.passed == 1 and not r.edge)
for _, i in ipairs({ 2, 6 }) do
	for _, lane in ipairs({ t.sectors[i].main, t.sectors[i].cut }) do
		local sim = S(D, race, K, c, t)
		local rr = sim.race
		rr.phase = "Racing"
		rr.next = i
		witness(rr, lane, 1)
		witness(rr, lane, 2)
		local g = rr.anchor
		local frac = G.locate(t, rr, g.x, g.z)
		assert(math.abs(frac - 0.5) < 0.003)
		sim.car.charge = 0.2
		sim.car.heat = 0.91
		sim.car.skillCd = 5
		sim.tick(64)
		assert(
			sim.resets == 1
				and sim.car.charge == 0.2
				and sim.car.heat == 0.91
				and sim.car.skillCd == 5
				and rr.next == i
				and math.abs(sim.car.x - g.x) < 2
		)
	end
end
local sim = S(D, race, K, c, t)
sim.race.phase = "Racing"
sim.car.x = 0
sim.car.z = 0
for _ = 1, 140 do
	sim.tick(0)
end
assert(sim.resets == 1 and sim.race.passed == 0)
sim.survey = true
sim.race.clock = 500
sim.car.x = 0
sim.car.z = 0
for _ = 1, 200 do
	sim.tick(0)
end
assert(sim.resets == 1 and sim.race.phase == "Racing" and sim.race.passed == 0)
sim.survey = false
sim.tick(0)
assert(sim.race.phase == "DNF")
print(
	"PASS branches: unordered, reverse, teleport, mixed witnesses rejected; normalized progress, recovery, survey and timeout"
)
local mismatch = 0
local tests = 0
-- Runtime triangle height versus the analytic surface, interior of both triangles of every high-detail cell.
for x = -T.extentX, T.extentX - 48, 48 do
	for z = -T.extentZ, T.extentZ - 48, 48 do
		local a, b, d, corner = T.surface(x, z), T.surface(x + 48, z), T.surface(x, z + 48), T.surface(x + 48, z + 48)
		for _, uv in ipairs({ { 0.18, 0.71 }, { 0.72, 0.26 }, { 0.5, 0.5 } }) do
			local u, v = table.unpack(uv)
			local y = if u > v then a * (1 - u) + b * (u - v) + corner * v else a * (1 - v) + d * (v - u) + corner * u
			mismatch = math.max(mismatch, math.abs(y - t.ground(x + 48 * u, z + 48 * v)))
			tests += 1
		end
	end
end
assert(mismatch < 0.36 and t.ground(T.extentX + 1, 0) == nil)
print("FIELD", tests, mismatch)
local keep = {}
for _, ang in ipairs({ 10, 45, 90 }) do
	local rock = t.rocks[1]
	local a, b = rock.ring[1], rock.ring[2]
	local theta = math.atan2(b.z - a.z, b.x - a.x)
	local h = theta + math.rad(ang)
	local s = D.new(
		(a.x + b.x) / 2 + math.sin(theta) * (c.radius + 0.04),
		(a.z + b.z) / 2 - math.cos(theta) * (c.radius + 0.04),
		60,
		h
	)
	s.vx, s.vz = 110 * math.cos(h), 110 * math.sin(h)
	assert(contact(s, c, 1 / 60, t.sweep, 110))
	table.insert(keep, s.wallKeep)
end
assert(keep[1] > 95 and keep[2] < keep[1] and keep[2] > keep[3] and keep[3] < 16)
print("ROCK_KEEP_PCT", table.unpack(keep))
local flat = {
	grade = function()
		return 0, 0
	end,
}
local floor = function()
	return 0
end
local sweep = function(x, z, dx, dz)
	return x + dx, z + dz, 0, 0, false, 1
end
local arcade = A(base, contact, flat)
local foundry = require("../candidate/shared/SurfaceDrive")(base, flat)
local radii = {}
for _, v in ipairs({ { "Foundry", foundry, C }, { "Meridian", arcade, c } }) do
	for _, slide in ipairs({ false, true }) do
		local s = v[2].new(0, 0, C.hover, 0)
		s.vx = 95
		local half, peak = 0, 0
		for k = 1, 120 do
			v[2].step(s, K.decode(if slide then 25 else 9), v[3], 1 / 60, floor, sweep)
			if k == 30 then
				half = math.deg(s.yaw)
			end
			peak = math.max(peak, math.abs(s.slip))
		end
		local speed = math.sqrt(s.vx ^ 2 + s.vz ^ 2)
		local rad = speed / math.max(0.01, math.abs(s.turn))
		print("STEER", v[1], slide, half, rad, speed, math.deg(peak))
		if v[1] == "Meridian" then
			table.insert(radii, rad)
		end
	end
end
assert(radii[2] < 0.85 * radii[1])
for _, id in ipairs(F.ids) do
	local cfg = F.tune(C, F.profile(), id, false)
	local s = arcade.new(0, 0, C.hover, 0)
	s.vx = 115
	local function step(m, n)
		for _ = 1, n do
			arcade.step(s, K.decode(m), cfg, 1 / 60, floor, sweep)
		end
	end
	step(33, 1)
	assert(s.kind == "Boost" and s.charge == 0)
	step(33, 59)
	assert(s.boost == 0 and s.charge < 0.1)
	step(1, 280)
	assert(s.charge >= 0.999)
	step(513, 1)
	assert(s.skillCd > 6 and s.skill > 0)
	step(513, 110)
	assert(s.skill == 0)
	step(257, 185)
	assert(s.cool > 2 and s.heat > 0.96)
	step(1, 182)
	assert(s.cool == 0 and s.heat < 0.4)
end
assert(K.valid(1, 801, -1) and not K.valid(1, 128, -1) and not K.valid(1, 1024, -1) and not K.valid(4, 256, 4))
local ids = {}
for n = 1, 8 do
	table.insert(ids, n)
	assert(F.roster("Speed", ids, {}) == (n >= 2) and F.roster("Team", ids, {}) == (n >= 4 and n % 2 == 0))
end
local cars = {}
for i = 1, 8 do
	cars[i] = { x = i * 3, z = 0, y = 3, vx = 180 - 10 * i, vz = 0 }
end
local function momentum()
	local x = 0
	for _, v in ipairs(cars) do
		x += v.vx
	end
	return x
end
local m = momentum()
for i = 1, 8 do
	for j = i + 1, 8 do
		L.bump(cars[i], cars[j])
	end
end
assert(math.abs(m - momentum()) < 0.00001 and cars[1].vx < 170)
print("PASS fleet resources, no held-key pulse farming, cooldown, burn, 2–8 roster and bounded 8-pilot contacts")
