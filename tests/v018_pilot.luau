-- Focused tests for the shared core. Seed precise pre-impact states on the same course as players.
local C = require("../v018/shared/Circuit")
local tune = require("../src/shared/Tune")
local P: { [string]: any } = require("../v018/shared/Pilot")(tune, require("../overdrive/shared/Contact"))
local function near(x, y)
	assert(math.abs(x - y) < 1e-5, tostring(x) .. " vs " .. tostring(y))
end
local function seed(t, d: number, side: number, v: number, angle: number?): any
	local s = P.new(t, "Sable", 1)
	local p = t.sample(d)
	s.t, s.d, s.high = p.t, d, d
	s.x, s.y, s.z = p.x - p.dz * side, t.height(d, side) + tune.hover, p.z + p.dx * side
	s.yaw = math.atan2(p.dz, p.dx) + math.rad(angle or 0)
	s.vx, s.vz, s.speed = v * math.cos(s.yaw), v * math.sin(s.yaw), math.abs(v)
	s.gate = math.max(0, math.floor(d * 24 / t.length))
	return s
end

local a = C.get(1)
local s = seed(a, 0, 0, 120)
for _ = 1, 60 do
	P.step(a, s, 1)
end
near(s.charge, 0.07)
local z = P.copy(P.pack(s))
local w = P.copy(P.pack(s))
for _ = 1, 19 do
	P.step(a, s, 9)
	P.step(a, z, 25)
	P.step(a, w, 17)
end
print("steer / drift", s.yaw, z.yaw, s.z, z.z, s.charge, z.charge, s.speed, z.speed)
assert(z.yaw > s.yaw * 1.65 and z.z > s.z * 1.25 and z.charge > s.charge + 0.02 and w.skid == 0)
for _ = 1, 10 do
	P.step(a, z, 1)
end
assert(math.abs(z.slip) < 0.06)
s = seed(a, 0, 0, 170)
s.draft = 1
for _ = 1, 60 do
	P.step(a, s, 1)
end
assert(s.speed > 173 and s.speed < 179)
s = seed(a, 0, 0, 170)
s.charge = 1
P.step(a, s, 33)
near(s.boost, 2.5)
near(s.charge, 0)
assert(s.kind == "Boost")
for _ = 1, 59 do
	P.step(a, s, 33)
end
assert(s.speed > 268 and s.speed < 275)
s.charge = 1
for _ = 1, 92 do
	P.step(a, s, 33)
end
assert(s.charge == 1 and s.kind ~= "Boost")
print("PASS 7%/s, Shift steering assistance and charge, slipstream, manual 160% target, 2.5s and no held-key refire")

-- Keep residual motion for a high-speed skim and low-speed wall contact.
for k = 1, 3 do
	local t = C.get(k)
	for _, angle in ipairs({ -90, 90 }) do
		local side = (t.half(0) - 3.65) * math.sign(angle)
		local q = seed(t, 0, side, 240, angle / 9)
		P.step(t, q, 1)
		assert(q.collision and q.wreck == 0 and q.d > 3 and q.impact > 12)
		local slow = seed(t, 0, side, 75, angle)
		P.step(t, slow, 1)
		assert(slow.collision and slow.wreck == 0 and slow.impact > 65)
		local fast = seed(t, 0, side, 125, angle)
		P.step(t, fast, 1)
		assert(fast.wreck == 2 and fast.fatal and fast.collision and fast.speed == 0)
		for i = 1, 119 do
			P.step(t, fast, if i % 2 == 0 then 97 else 1)
		end
		assert(fast.wreck > 0 and fast.epoch == 0)
		P.step(t, fast, 1)
		assert(fast.wreck == 0 and fast.shield == 1.5 and fast.epoch == 1 and fast.speed == 48)
		near(fast.d, fast.safe)
		local ghost = seed(t, 0, side, 175, angle)
		ghost.shield = fast.shield
		P.step(t, ghost, 1)
		assert(ghost.collision and ghost.wreck == 0 and ghost.shield < 1.5)
		local other = P.copy(ghost)
		local vx, vz = other.vx, other.vz
		other.shield = 0
		P.bump(t, ghost, other)
		near(other.vx, vx)
		near(other.vz, vz)
	end
end
print("PASS side scrape, slow and lethal frontal contacts on 6 rails, 120-tick wreck lock, invulnerability and ghost")

local count = 0
for k = 1, 3 do
	local t = C.get(k)
	for _, post in ipairs(t.posts) do
		local behind = post.d - post.radius - 4.5
		local q = seed(t, behind, post.side, 245)
		P.step(t, q, 1)
		assert(q.fatal and q.wreck == 2, "missed post " .. k .. " " .. post.d)
		count += 1
	end
end
print("PASS swept high-speed frontal collisions against authored pylons", count)

for k = 1, 3 do
	local t = C.get(k)
	local speed, energy, exit = 0, 0, 0
	for _, pad in ipairs(t.pads) do
		local q = seed(t, pad.d, pad.side, 105)
		P.step(t, q, 1)
		if pad.kind == "Energy" then
			assert(q.flash > 0 and q.charge >= 0.4 and q.boost == 0)
			local charged = q.charge
			P.step(t, q, 1)
			assert(q.charge - charged < 0.002)
			energy += 1
		elseif pad.exit then
			assert(q.boost == 0 and not q.padMark)
			exit += 1
		else
			assert(q.kind == "Pad" and q.speed > 185 and q.boost == 1)
			speed += 1
		end
		local used = seed(t, pad.d, pad.side, 105)
		used.high = pad.d + 80
		P.step(t, used, 1)
		assert(not used.padMark and used.charge == 0 and used.boost == 0)
		local reverse = seed(t, pad.d, pad.side, -27)
		P.step(t, reverse, 0)
		assert(not reverse.padMark and reverse.charge == 0 and reverse.boost == 0)
	end
	assert(speed >= 8 and energy > 0 and exit == 1)
	print("PASS boost, energy, exit-pad bypass and reverse protection", t.spec.theme, speed, energy, exit)
end

local function jump(t, j, v, boost)
	local r = seed(t, j.d - 90, j.side, v)
	r.charge = if boost then 1 else 0
	local took = false
	local height = 0
	for i = 1, 540 do
		local a = t.sample(r.d + math.max(25, r.speed * 0.34))
		local err = math.atan2(a.z + j.side * a.dx - r.z, a.x - j.side * a.dz - r.x) - r.yaw
		local steer = math.atan2(math.sin(err), math.cos(err)) - r.turn * 0.075 - r.slip * 0.42
		local mask = if steer > 0.02 then 8 elseif steer < -0.02 then 4 else 0
		if i == 1 and boost then
			mask += 32
		end
		if r.bridge then
			mask = 0
		end
		if r.air and i % 2 == 1 then
			mask += 64
		end
		P.step(t, r, mask + 1)
		assert(r.epoch == 0)
		if r.air then
			took = true
			height = math.max(height, r.y - t.base(r.d, j.side) - tune.hover)
			local copy = P.copy(P.pack(r))
			P.step(t, copy, 1)
			assert(copy.age > r.age)
		end
		if r.wreck > 0 or r.land > 0 then
			break
		end
	end
	assert(took and height > 7)
	return r
end
for k = 1, 3 do
	local t = C.get(k)
	for _, j in ipairs(t.jumps) do
		if j.shortcut then
			local failed = jump(t, j, 170, false)
			assert(failed.wreck > 0 and not failed.rewardMark)
			local ok = jump(t, j, 170, true)
			assert(ok.wreck == 0 and ok.land > 0 and ok.d > j.d + j.length and ok.rewardMark and ok.padTail > 0.6)
			local side = seed(t, j.d + 40, j.side, 145)
			P.step(t, side, 1)
			assert(side.wreck == 2)
		else
			local ok = jump(t, j, 60, false)
			assert(ok.wreck == 0 and ok.land > 0 and ok.d > j.d + j.length)
		end
	end
end
print("PASS normal jumps, powered shortcuts, failed underspeed and lateral entries on all courses")

for k = 1, 3 do
	local t = C.get(k)
	local passed = 0
	for gate = 1, 24 do
		local d = t.length * gate / 24
		local q = seed(t, d - 0.7, 0, 110)
		P.step(t, q, 1)
		assert(q.gate == gate)
		if math.abs(q.safe - d) < 1e-5 then
			P.step(t, q, 64)
			assert(q.epoch == 1)
			near(q.d, d)
			P.step(t, q, 1)
			assert(not q.air and q.wreck == 0 and q.gate == gate)
			passed += 1
		end
	end
	assert(passed > 16)
	local q = seed(t, t.length * 3 - 0.7, 0, 110)
	q.age, q.lapStart, q.best = 164, 108, 57
	P.step(t, q, 1)
	assert(q.finish > 164 and q.finish < 165 and q.best == q.finish - 108)
	local value = q.finish
	for _ = 1, 40 do
		P.step(t, q, 65)
	end
	assert(q.finish == value)
	print("PASS safe route anchors, last split and one finish", t.spec.theme, passed)
end

local m = a.movers[1]
for _, mode in ipairs({ 0, 16 }) do
	local car = seed(a, m.d - 61, 0, 170)
	car.age = (1.5 * math.pi - m.phase) / m.omega - 61 / 170
	for i = 1, 58 do
		P.step(a, car, 1 + (if i <= 12 then 4 + mode elseif i <= 24 then 8 + mode else 0))
		if car.collision or car.wreck > 0 then
			break
		end
	end
	if mode == 0 then
		assert(car.wreck == 2)
	else
		assert(car.d > m.d + 60 and not car.collision and car.wreck == 0)
	end
end
print("PASS Copper moving hazard at 61 stud, same 12 left / 12 right ticks, normal wreck vs. clean Shift dodge")
local machines = 0
for k = 1, 3 do
	local t = C.get(k)
	for _, ob in ipairs(t.movers) do
		local now = 0
		while t.lift(ob, now + 0.06) > 0 do
			now += 0.05
			assert(now < 9)
		end
		local q = seed(t, ob.d - 14, t.slide(ob, now + 0.06), 180)
		q.age = now
		for _ = 1, 9 do
			P.step(t, q, 1)
			if q.wreck > 0 then
				break
			end
		end
		assert(q.wreck > 0, "machine " .. ob.d)
		machines += 1
	end
	local b = t.branch
	local q = seed(t, b.from - 1, b.side, 235)
	q.charge = 1
	P.step(t, q, 33)
	assert(q.bridge)
	local saved = q.gate
	for i = 1, 190 do
		P.step(t, q, if i < 100 then 17 else 25)
		assert(q.earned == 0 and q.skid == 0)
		if q.wreck > 0 then
			break
		end
	end
	assert(q.wreck > 0 and q.gate == saved and not q.rewardMark)
	for i = 1, 120 do
		P.step(t, q, 1)
	end
	assert(q.shield > 0 and not q.rewardMark and not q.bridge and q.d < b.from)
	local coast = seed(t, b.from - 1, b.side, 245)
	P.step(t, coast, 1)
	assert(not coast.bridge and coast.air)
end
assert(machines == 18)
print(
	"PASS 18 moving collisions, shortcut requires manual ignition, mid-flight drift disabled, failed gates and rewards rolled back"
)

-- Sample the live material table on all courses. Check the dynamics under a
-- controlled surface swap on the same straight, with identical initial motion.
local surfaces = {}
local distinct = 0
for id = 1, 3 do
	local track = C.get(id)
	for d = 0, track.length, 10 do
		local values = track.surface(d)
		if not surfaces[values[1]] then
			surfaces[values[1]] = values
			distinct += 1
		end
	end
	print("branch lengths", track.spec.theme, track.branch.from, track.branch.to, track.branch.span)
end
assert(distinct == 7)
local function response(name)
	local track = table.clone(a)
	track.surface = function()
		return surfaces[name]
	end
	local r = seed(track, 0, 0, 116)
	for _ = 1, 14 do
		P.step(track, r, 25)
	end
	assert(r.earned > 0 and r.skid > 0)
	for _ = 1, 5 do
		P.step(track, r, 1)
	end
	return math.abs(r.slip), r.speed
end
local ice, iv = response("빙판")
local road, rv = response("고속로")
assert(ice > road and iv < rv)
print("PASS seven surface types, residual slip and exit speed on ice vs highway", ice, road, iv, rv)
for _, case in ipairs({ "used", "brake", "slow", "boost", "reverse" }) do
	local r = seed(a, 0, 0, if case == "slow" then 12 elseif case == "reverse" then -32 else 114)
	if case == "used" then
		r.high = 110
	end
	if case == "boost" then
		r.charge = 1
	end
	for _ = 1, 15 do
		P.step(a, r, if case == "brake" then 26 elseif case == "boost" then 57 else 25)
		assert(r.earned == 0)
	end
end
print("PASS no extra drift charge on repeated ground, braking, low speed, active boost or reverse")
