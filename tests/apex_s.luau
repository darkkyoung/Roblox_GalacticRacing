local C = require("../apex_s/shared/Circuit")
local P = require("../apex_s/shared/Pilot")(require("../src/shared/Tune"), require("../expanse/shared/Contact"))
local Heat = require("../apex/server/Heat")
local function approx(x, y, eps)
	assert(math.abs(x - y) < eps, tostring(x) .. " vs " .. y)
end
for i = 1, 3 do
	local t = C.get(i)
	for j = -40, 1000 do
		local d = t.length * j / 1000
		local p = t.sample(d)
		assert(t.w * math.abs(p.curve) < 0.9)
		approx(t.dist(p.t), d, 0.0001)
		for _, lateral in ipairs({ -t.w + 3.5, 0, t.w - 3.5 }) do
			local q = t.project(p.t - 0.001, p.x - p.dz * lateral, p.z + p.dx * lateral)
			approx(q.t, p.t, 1e-6)
			approx(q.side, lateral, 0.001)
		end
	end
end
local t = C.get(3)
local a, b = t.project(15.5, -420, 0), t.project(28.8, -420, 0)
assert(math.abs(a.y - b.y) > 130 and math.abs(a.t - b.t) > 8)
print(
	"PASS periodic distance, continuous offset projection and stacked crossing",
	math.floor(math.abs(a.y - b.y) * 100) / 100
)
local r = C.get(1)
local function make(d, v)
	local s = P.new(r, "Sable", 1)
	local p = r.sample(d)
	s.d, s.t, s.x, s.z, s.vx, s.vz, s.speed, s.yaw = d, p.t, p.x, p.z, p.dx * v, p.dz * v, v, math.atan2(p.dz, p.dx)
	return s
end
local s = make(0, 130)
for _ = 1, 60 do
	P.step(r, s, 1)
end
approx(s.charge, 0.04, 1e-6)
for _ = 1, 60 do
	P.step(r, s, 0)
end
approx(s.charge, 0.04, 1e-6)
s = make(0, 142)
for i = 1, 180 do
	P.step(r, s, if i % 24 < 12 then 21 else 25)
	assert(not s.bonus)
end
assert(s.charge <= 0.120001)
s = make(0, 130)
s.charge = 1
P.step(r, s, 33)
assert(s.boost > 1.8 and s.charge == 0)
for _ = 1, 140 do
	P.step(r, s, 33)
end
assert(s.boost == 0 and s.charge < 0.03)
s = make(0, 0)
for _ = 1, 60 do
	P.step(r, s, 2)
end
assert(s.d < 0 and s.gate == 0 and s.charge == 0)
s = make(0, 120)
for _ = 1, 180 do
	P.step(r, s, 1)
end
assert(s.gate == 1)
P.step(r, s, 64)
approx(s.d, r.length / 24, 0.001)
assert(s.epoch == 1 and s.gate == 1)
s = make(0, 130)
s.z = r.half(0) - 3.55
s.yaw = math.rad(10)
s.vx, s.vz = 130 * math.cos(s.yaw), 130 * math.sin(s.yaw)
for _ = 1, 60 do
	P.step(r, s, 1)
end
assert(s.d > 105 and s.wallPeak > 0)
print("PASS active throttle 4%, no straight bonus, coast, single boost edge, reverse, reset and wall skim", s.d)
local function tick(heat, n)
	for _ = 1, n do
		heat.step()
	end
end
for _, size in ipairs({ 1, 2, 3, 4, 5, 6, 7, 8 }) do
	local receipts = 0
	local heat = Heat(C, P, function(_, event)
		if event == "Result" then
			receipts += 1
		end
	end)
	heat.join(0, "bad", 4, "Iris", false)
	heat.join(0, "bad", 2, "Invalid", false)
	assert(not heat.byId[0])
	for k = 1, size do
		heat.join(k, "Pilot", 2, "Vector", size == 1)
	end
	local h = heat.byId[1]
	tick(heat, 310)
	assert(h.phase == "Load" and #h.list == size)
	for k = 2, size do
		heat.cmd(k, "Ready", h.serial)
	end
	tick(heat, 20)
	assert(h.phase == "Load")
	heat.cmd(1, "Ready", h.serial)
	tick(heat, 183)
	assert(h.phase == "Race")
	heat.cmd(1, "Keys", h.serial + 1, 1)
	heat.cmd(1, "Keys", h.serial, 128)
	heat.cmd(1, "Keys", h.serial, 0 / 0)
	assert(h.list[1].keys == 0)
	for k = 1, size do
		heat.cmd(k, "Keys", h.serial, 1)
	end
	tick(heat, 20)
	assert(h.list[1].s.speed > 12)
	for k, v in ipairs(h.list) do
		local q = h.track.sample(h.track.length * 3 - k)
		local z = v.s
		z.x, z.z, z.vx, z.vz, z.t, z.d, z.yaw, z.gate =
			q.x, q.z, q.dx * 110, q.dz * 110, q.t, h.track.length * 3 - k, math.atan2(q.dz, q.dx), 71
	end
	tick(heat, 60)
	assert(h.phase == "Result" and receipts == size)
	tick(heat, 1100)
	assert(receipts == size and not next(heat.rooms) and not next(heat.byId))
end
local h = Heat(C, P, function() end)
h.join(1, "a", 1, "Iris", false)
tick(h, 600)
assert(h.byId[1].phase == "Queue")
for k = 2, 10 do
	h.join(k, "p", 1, "Tern", false)
end
h.join(11, "b", 3, "Anvil", false)
assert(h.byId[9] ~= h.byId[1] and h.byId[9] ~= h.byId[11])
tick(h, 302)
h.remove(9, "")
assert(not h.byId[10] and h.byId[1].phase == "Load")
tick(h, 3602)
assert(not h.byId[1] and h.byId[11].phase == "Queue")
print("PASS Studio one, 2–8 actual player slots, timeout, disconnection, readiness, result once, concurrent heats")

local test = make(0, 140)
local values = 0
for d = 0, r.length - 200, 10 do
	local q = r.sample(d)
	if math.abs(q.curve) > 0.005 then
		test = make(d, 140)
		for _ = 1, 28 do
			local start = test.charge
			P.step(r, test, if q.curve > 0 then 25 else 21)
			if test.bonus then
				approx(test.charge - start, 0.12 / 60, 1e-7)
				values += 1
			end
		end
		if values >= 10 then
			break
		end
	end
end
assert(values >= 10)
local x = Heat(C, P, function() end)
x.join(1, "A", 1, "Sable", true)
tick(x, 61)
local q = x.byId[1]
x.cmd(1, "Ready", q.serial)
tick(x, 185)
q.timer = P.dt * 0.5
x.step()
assert(q.phase == "Result" and not q.list[1].s.finish)
print("PASS valid drift 12%, DNF, reset gate bounds")
-- Real grids, two abreast into the taper. No art objects determine wall position.
local S = require("../airframes/shared/Shipyard")
local Kit = require("../apex_s/shared/Kit")
for i = 1, 3 do
	local track = C.get(i)
	local widest = 0
	for _, name in ipairs(S.ids) do
		for _, point in ipairs(S.ship(name).v) do
			widest = math.max(widest, math.abs(point[1]))
		end
	end
	assert(track.w == 20 - i and track.half(0) == 23 and track.half(-80) == 23)
	local prior = {}
	for slot = 1, 8 do
		local car = P.new(track, "Tern", slot)
		local gridPoint = track.project(car.t, car.x, car.z)
		assert(math.abs(gridPoint.side) + widest < track.half(car.d))
		for _, other in ipairs(prior) do
			assert((car.x - other.x) ^ 2 + (car.z - other.z) ^ 2 > 4 * widest ^ 2)
		end
		table.insert(prior, car)
	end
	for _ = 1, 180 do
		for j, car in ipairs(prior) do
			P.step(track, car, 1)
			for k = 1, j - 1 do
				P.bump(track, car, prior[k])
			end
			assert(not car.collision)
		end
	end
	-- Seam samples verify that each floor edge matches the drivable physics profile.
	local first, last, panels = nil, nil, 0
	local function join(p, q)
		for k = 1, 3 do
			approx(p[k], q[k], 0.0001)
		end
	end
	Kit.build(track, function(_, u, v, w, x, tag)
		if tag ~= "floor" then
			return
		end
		if not first then
			first = u
		end
		if last then
			join(u, last)
		end
		last = v
		panels += 1
		local p = track.sample(0)
		local centerX, centerZ = (u[1] + x[1]) / 2, (u[3] + x[3]) / 2
		if panels == 1 then
			approx(centerX, p.x, 0.001)
		end
		if centerX > p.x - 370 and centerX < p.x + 490 and math.abs(centerZ - p.z) < 70 then
			local section = track.project(0, centerX, centerZ)
			if math.abs(section.x - centerX) < 0.01 and math.abs(section.z - centerZ) < 0.01 then
				approx(math.sqrt((u[1] - x[1]) ^ 2 + (u[3] - x[3]) ^ 2), track.half(track.dist(section.t)) * 2, 0.001)
			end
		end
	end, function() end)
	join(first, last)
	print("PASS", track.spec.theme, "start grid, taper and closed deck", panels)
end
