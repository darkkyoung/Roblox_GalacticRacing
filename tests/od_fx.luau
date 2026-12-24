local Rig = require("../overdrive/client/ChaseRig")
local function close(a, b)
	assert(math.abs(a - b) < 0.000001)
end
local function barrier()
	return 1
end
local function road()
	return 20
end
for _, hz in ipairs({ 30, 60, 144 }) do
	local q = { x = 1, y = 22, z = 3, yaw = 0, pitch = 0, speed = 170, boost = 0, kind = "None" }
	for _, on in ipairs({ false, true }) do
		local r = Rig.new()
		local function frame()
			Rig.step(r, 1 / hz, q, 170, "Tern", true, 1, false, 3, 1.78, barrier, on, road)
			assert(r.x < q.x and r.arm >= 9 and r.y > 21.79)
			assert(math.abs(r.z - q.z) < 0.14)
		end
		for _ = 1, 2 * hz do
			frame()
		end
		close(r.fov, 82)
		close(r.arm, 16)
		close(r.z, q.z)
		for _, mode in ipairs({ "Launch", "Pad", "Boost" }) do
			q.kind = mode
			q.boost = 1
			frame()
			assert(r.state == mode)
			if on then
				assert(r.z ~= q.z)
			else
				close(r.z, q.z)
			end
			for _ = 2, hz do
				frame()
			end
			assert(math.abs(r.z - q.z) < 0.000008)
		end
		assert(r.fov > 99.99 and r.fov <= 100 and r.arm > 27.99 and r.arm <= 28)
		q.boost = 0
		q.air = true
		q.draft = 0.6
		frame()
		assert(r.state == "Draft")
		q.air = false
		q.draft = 0
		frame()
		assert(r.state == "Cruise")
		assert((r.landing > 0) == on)
		q.wreck = 2
		frame()
		assert(r.state == "Wreck")
		Rig.reset(r)
		q.wreck = 0
		q.pitch = 0.40
		frame()
		close(r.z, q.z)
		Rig.step(r, 1 / hz, q, 170, "Tern", false, 1, false, 3, 1.78, barrier, on, road)
		assert(r.lines == 0 and r.blur == 0)
		q.pitch = 0
	end
end
print("PASS Overdrive chase profiles at 30, 60, 144 Hz; no residual shake, shake off, landing, rebind")
