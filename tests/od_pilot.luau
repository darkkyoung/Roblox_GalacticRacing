-- Focused tests for the shared core. Seed precise pre-impact states on the same course as players.
local C = require("../overdrive/shared/Circuit")
local tune = require("../src/shared/Tune")
local P = require("../overdrive/shared/Pilot")(tune, require("../overdrive/shared/Contact"))
local function near(x, y)
	assert(math.abs(x - y) < 1e-5, tostring(x) .. " vs " .. tostring(y))
end
local function seed(t, d, side, v, angle)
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
for _ = 1, 12 do
	P.step(a, s, 9)
	P.step(a, z, 25)
	near(s.x, z.x)
	near(s.z, z.z)
	near(s.yaw, z.yaw)
	near(s.charge, z.charge)
end
s = seed(a, 0, 0, 170)
s.draft = 1
for _ = 1, 60 do
	P.step(a, s, 1)
end
assert(s.speed > 178 and s.speed < 182)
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
print("PASS 7%/s, reserved bit inert, slipstream, manual 160% target, 2.5s and no held-key refire")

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
	for i = 1, 180 do
		local a = t.sample(r.d + math.max(25, r.speed * 0.34))
		local err = math.atan2(a.z + j.side * a.dx - r.z, a.x - j.side * a.dz - r.x) - r.yaw
		local steer = math.atan2(math.sin(err), math.cos(err)) - r.turn * 0.075 - r.slip * 0.42
		local mask = if steer > 0.02 then 8 elseif steer < -0.02 then 4 else 0
		if i == 1 and boost then
			mask += 32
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
			assert(ok.wreck == 0 and ok.land > 0 and ok.d > j.d + j.length and ok.rewardMark and ok.padTail > 1.6)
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
