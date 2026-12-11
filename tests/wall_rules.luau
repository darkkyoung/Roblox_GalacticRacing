-- Pure checks against the shipping solver, including cases the collision-free lap cannot exercise.
local D = require("../src/shared/Driving")
local T = require("../src/shared/Track")
local C = require("../src/shared/Tune")
local K = require("../src/shared/Controls")
local R = require("../src/shared/Race")
local S = require("../src/shared/Session")
local function test(n, f)
	f()
	print("PASS CONTACT", n)
end
local function close(a, b, e)
	assert(math.abs(a - b) <= e, string.format("%f != %f", a, b))
end
local function tick(t, s, mask)
	D.step(s, K.decode(mask), C, C.step, t.ground, t.sweep)
end
local function box()
	local t = T.build(20)
	table.clear(t.rails)
	t.ground = function()
		return 3
	end
	for _, z in ipairs({ -20, 20 }) do
		table.insert(t.rails, { ax = -200, az = z, bx = 200, bz = z, inside = -math.sign(z) })
	end
	table.insert(t.rails, { ax = 35, az = -50, bx = 35, bz = 50, inside = 1 })
	return t
end
test("bounded residual sweep: two walls in one tick; no hidden chord or extra time", function()
	local t = box()
	local s = D.new(32.0, 17.4, 5.4, 0.70)
	s.vx = 90
	s.vz = 66
	tick(t, s, 1)
	assert(s.collision and #s.path >= 3)
	local elapsed = 0
	for _, p in ipairs(s.path) do
		elapsed += p.dt
	end
	close(elapsed, C.step, 1e-10)
	assert(s.x <= 35 - C.radius + 0.001 and s.z <= 20 - C.radius + 0.001)
	assert(s.vx * s.vx + s.vz * s.vz < 90 ^ 2 + 66 ^ 2)
	-- Driver changes direction without R; reclaim open space from inside the corner.
	local escaped = false
	for i = 1, 150 do
		tick(t, s, if i < 65 then 2 else 6)
		escaped = escaped or (s.x < 27 and math.abs(s.z) < 16)
		assert(s.x <= 32.751 and math.abs(s.z) < 17.751)
	end
	assert(escaped)
end)
test("initial near/overlap: stationary correction is not scoreable; tangent survives a seam", function()
	for _, z in ipairs({ 17.749, 17.751, 19.999, 20, 20.001, -17.751, -20.001 }) do
		local t = box()
		local s = D.new(-40, z, 5.4, 0)
		tick(t, s, 0)
		assert(math.abs(s.z) <= 17.75001 and s.vx == 0 and s.vz == 0)
		for _, p in ipairs(s.path) do
			close(p.bz, p.az, 1e-7)
		end
	end
	local t = box()
	table.clear(t.rails)
	for i = -5, 5 do
		table.insert(t.rails, { ax = i * 8, az = 20, bx = (i + 1) * 8, bz = 20, inside = -1 })
	end
	local s = D.new(-38, 17.751, 5.4, 0.10)
	s.vx = 58
	s.vz = 5
	for _ = 1, 55 do
		tick(t, s, 1)
		assert(s.z <= 17.75001)
	end
	assert(s.x > 5 and s.vx > 50)
end)
test("swept path gates: skip false diagonal, accept real leg, ignore correction and double gate", function()
	local function gate(x)
		return { x = x, z = 0, y = 0, dx = 1, dz = 0, w = 0.2, s = x }
	end
	local function race()
		local r = R.new({ gate(0), gate(0.2) }, gate(-1), 1, "Segment", 0, 9)
		R.begin(r)
		R.count(r, 1)
		return r
	end
	local function leg(ax, az, bx, bz)
		return { ax = ax, az = az, bx = bx, bz = bz, dt = 0.005 }
	end
	local r = race()
	R.advancePath(r, { leg(-1, 3, -1, -3), leg(-1, -3, 1, -3) }, 2)
	assert(r.passed == 0)
	close(r.clock, 0.01, 1e-8)
	r = race()
	R.advancePath(r, { leg(-1, 0, 0, 0), leg(0.002, 0, 1, 0) }, 2)
	assert(r.passed == 1 and r.phase == "Racing")
	r = race()
	R.advancePath(r, { leg(-0.02, 0, -0.001, 0), leg(0.002, 0, 1, 0) }, 2)
	assert(r.passed == 0)
end)
test("real track: drift entry, carry through initial scrape, manual counter and re-throttle", function()
	local t = T.build(20)
	local s = D.new(-65, 11.8, 5.4, 0)
	s.vx = 84
	for _ = 1, 80 do
		tick(t, s, 25)
		if s.collision then
			break
		end
	end
	assert(s.collision and s.drifting and s.slideTime >= 0.17 and s.charge > 0)
	local charge = s.charge
	tick(t, s, 4)
	assert(not s.drifting and s.window > 0)
	tick(t, s, 5)
	assert(s.kind == "Instant" and s.charge == charge)
end)
test("scrapes preserve an earned window; hard impacts clear it; contact alone grants none", function()
	local t = T.build(20)
	for _, angle in ipairs({ 10, 90 }) do
		local a = math.rad(angle)
		local s = D.new(-60, 17.74, 5.4, a)
		s.vx = 80 * math.cos(a)
		s.vz = 80 * math.sin(a)
		s.window = 0.2
		s.charge = 0.4
		tick(t, s, 0)
		assert(s.collision and s.charge == 0.4 and s.kind == "None" and (s.window > 0) == (angle == 10))
	end
	local s = D.new(-60, 17.75, 5.4, math.pi / 2)
	for _ = 1, 150 do
		tick(t, s, 17)
	end
	assert(s.charge == 0 and s.boost == 0 and s.window == 0)
end)
test("identical contact sequence at 30/60/144Hz; pinned nose escapes by steering or reversing", function()
	local state
	for _, hz in ipairs({ 30, 60, 144 }) do
		local t = T.build(20)
		local sim = S(D, R, K, C, t)
		sim.race.phase = "Racing"
		sim.launchOpen = false
		sim.car = D.new(-60, 17.72, 5.4, math.pi / 2)
		sim.car.vz = 86
		for _ = 1, hz * 2 do
			sim.frame(1 / hz, function()
				return if sim.ticks <= 60 then 1 else 5
			end)
		end
		assert(sim.hits > 0 and sim.resets == 0 and sim.car.x > -55)
		if state then
			close(sim.car.x, state.x, 1e-7)
			close(sim.car.z, state.z, 1e-7)
			close(sim.car.yaw, state.yaw, 1e-7)
		else
			state = sim.car
		end
	end
	local t = T.build(20)
	local s = D.new(-60, 17.72, 5.4, math.pi / 2)
	s.vz = 86
	for _ = 1, 60 do
		tick(t, s, 1)
	end
	for _ = 1, 75 do
		tick(t, s, 2)
	end
	assert(s.z < 5 and s.vz < 0)
end)
