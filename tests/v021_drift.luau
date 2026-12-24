-- Controlled large-lane fixture keeps the same hover sheet, physics and inputs,
-- but removes obstacles so sustained drift and recovery can be compared.
local C = require("../v021/shared/Circuit")
local tune = require("../src/shared/Tune")
local Contact = require("../overdrive/shared/Contact")
local before = require("../v019/shared/Pilot")(tune, Contact)
local after = require("../v021/shared/Pilot")(tune, Contact)
local t: any = table.clone(C.get(4))
t.half = function()
	return 500, 0
end
t.posts, t.movers, t.pads, t.jumps, t.lanes = {}, {}, {}, {}, {}
local function seed(pilot, id, speed)
	local s = pilot.new(t, id, 1)
	local q = t.sample(40)
	s.t, s.d, s.high = q.t, 40, 40
	s.x, s.y, s.z = q.x, t.height(40, 0) + tune.hover, q.z
	s.yaw = math.atan2(q.dz, q.dx)
	s.vx, s.vz, s.speed = speed * math.cos(s.yaw), speed * math.sin(s.yaw), speed
	return s
end
local function trial(pilot, id, steer, shift)
	local s = seed(pilot, id, 150)
	local yaw = s.yaw
	local startX, startZ = s.x, s.z
	local peak, earned = 0, 0
	for _ = 1, 30 do
		pilot.step(t, s, 1 + steer + (if shift then 16 else 0))
		peak = math.max(peak, math.abs(s.slip))
		earned += s.earned
		assert(s.wreck == 0 and not s.collision and not s.air)
	end
	local turn, speed = math.abs(s.yaw - yaw), s.speed
	local lateral = math.abs((s.z - startZ) * math.cos(yaw) - (s.x - startX) * math.sin(yaw))
	local trackTurn = math.abs(math.atan2(s.vz, s.vx) - yaw)
	local recovery = -1
	for i = 1, 60 do
		pilot.step(t, s, 1)
		if math.abs(s.slip) <= math.rad(5) and recovery < 0 then
			recovery = i * pilot.dt
		end
		assert(not s.collision and s.wreck == 0)
	end
	return {
		peak = math.deg(peak),
		earned = earned,
		yaw = turn,
		speed = speed,
		recovery = recovery,
		lateral = lateral,
		trackTurn = trackTurn,
	}
end
for _, id in ipairs({ "Sable", "Iris", "Tern", "Manta", "Vector", "Anvil" }) do
	for _, steer in ipairs({ 4, 8 }) do
		local old, new, plain =
			trial(before, id, steer, true), trial(after, id, steer, true), trial(after, id, steer, false)
		local normal = trial(before, id, steer, false)
		assert(plain.yaw == normal.yaw and plain.speed == normal.speed and plain.peak == normal.peak)
		assert(new.peak > 12 and new.peak <= 24.7 and new.earned > 0.01)
		assert(
			new.trackTurn > plain.trackTurn
				and new.yaw > plain.yaw * 1.2
				and new.speed > 130
				and new.recovery > 0
				and new.recovery < 0.36
		)
		print(
			string.format(
				"%s %d yaw %.2f / %.2f rad, slip %.1f -> %.1f deg, speed %.1f -> %.1f, recover %.3fs, extra %.3f, lateral %.1f/%.1f, velocity turn %.2f/%.2f",
				id,
				steer,
				plain.yaw,
				new.yaw,
				old.peak,
				new.peak,
				old.speed,
				new.speed,
				new.recovery,
				new.earned,
				plain.lateral,
				new.lateral,
				plain.trackTurn,
				new.trackTurn
			)
		)
	end
end
for _, mask in ipairs({ 1 + 8 + 16, 2 + 8 + 16 }) do
	local s = seed(after, "Sable", 18)
	after.step(t, s, mask)
	assert(s.drift == 0 and s.earned == 0)
end
local s = seed(after, "Sable", 150)
for _ = 1, 15 do
	after.step(t, s, 1 + 8 + 16)
end
for _ = 1, 15 do
	after.step(t, s, 1 + 4 + 16)
end
assert(s.turn < 0 and s.slip > 0 and math.abs(s.slip) < 0.53)
print("PASS 12 symmetric drift probes, zero-drift identity, bounded slip, release, countersteer, low-speed/brake gate")
for _, id in ipairs({ "Sable", "Iris", "Manta", "Tern", "Anvil", "Vector" }) do
	local a, b = seed(after, id, 150), seed(after, id, 150)
	a.charge, b.charge = 0, 0
	b.level = 3
	local low, high = 0, 0
	for _ = 1, 30 do
		after.step(t, a, 21)
		after.step(t, b, 21)
		assert(a.speed == b.speed and a.yaw == b.yaw and a.z == b.z and a.x == b.x)
		low += a.earned
		high += b.earned
	end
	assert(low > 0 and math.abs(high / low - 1.3) < 1e-6)
end
print("PASS level 3 drift charge bonus on six hulls with unchanged movement")
