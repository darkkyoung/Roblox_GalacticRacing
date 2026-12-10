-- This executable runs the same modules as the server; synthetic inputs are test data, not a game mode.
local D = require("../src/shared/Driving")
local R = require("../src/shared/Race")
local K = require("../src/shared/Controls")
local C = require("../src/shared/Tune")
local T = require("../src/shared/Track").build(C.halfWidth)
local Session = require("../src/shared/Session")
local n = 0
local function test(name, fn)
	fn()
	n += 1
	print("PASS", name)
end
local function approx(a, b, eps)
	assert(math.abs(a - b) <= eps, string.format("%.8f != %.8f (±%.6f)", a, b, eps))
end
local ground = function()
	return 0
end
local free = function(x, z, dx, dz)
	return x + dx, z + dz, 0, 0, false
end
local function sim()
	return Session(D, R, K, C, T)
end
local function fresh()
	return D.new(0, 0, C.hover, 0)
end
local function step(s, mask, count)
	for _ = 1, count do
		D.step(s, K.decode(mask), C, C.step, ground, free)
	end
end
local function speed(s)
	return math.sqrt(s.vx * s.vx + s.vz * s.vz)
end
local function rolling()
	local s = fresh()
	step(s, 1, 260)
	return s
end
local function sample(label, s, mask)
	print(
		string.format(
			"CSV,%s,%.3f,%.4f,%d,%.5f,%.5f,%.5f,%.5f,%s,%s,%s,%s",
			label,
			s.age,
			speed(s),
			K.decode(mask).steer,
			s.yaw,
			s.turn,
			s.slip,
			s.charge,
			tostring(s.drifting),
			s.kind,
			tostring(s.collision),
			tostring(not s.ground)
		)
	)
end
local function telemetry(label, session, mask)
	local v = session.snapshot(mask)
	print(
		string.format(
			"TRACE,%s,%d,%.4f,%.4f,%.4f,%.4f,%d,%.5f,%.5f,%.5f,%.5f,%s,%s,%d,%d,%s,%s,%.3f,%d,%d",
			label,
			v.tick,
			v.x,
			v.y,
			v.z,
			v.speed,
			v.steer,
			v.yaw,
			v.turn,
			v.slip,
			v.charge,
			tostring(v.drift),
			v.boost,
			v.hits,
			v.resets,
			tostring(v.air),
			v.phase,
			v.clock,
			v.lap,
			v.cp
		)
	)
end
test("acceleration, coast, brake and reverse", function()
	local s = fresh()
	for i = 1, 5 do
		step(s, 1, 60)
		sample("straight", s, 1)
	end
	assert(speed(s) > 90 and speed(s) <= C.top)
	local fast = speed(s)
	step(s, 0, 30)
	local coast = speed(s)
	assert(coast < fast)
	step(s, 2, 30)
	assert(speed(s) < coast - 20)
	step(s, 2, 200)
	approx(s.vx, -C.reverse, 0.001)
end)
test("opposite steering mirrors path; grip aligns longitudinal motion", function()
	local a, b = rolling(), rolling()
	step(a, 9, 50)
	step(b, 5, 50)
	approx(a.z, -b.z, 1e-6)
	assert(a.turn > 0 and a.z > 0 and not a.drifting)
	step(a, 1, 80)
	assert(math.abs(a.slip) < 0.015)
end)
test("stationary, airborne and reversed inputs cannot farm charge", function()
	local s = fresh()
	step(s, 24, 900)
	assert(s.charge == 0 and not s.drifting)
	s.vx = 60
	s.y = 90
	s.ground = false
	step(s, 25, 5)
	assert(not s.drifting and s.charge == 0)
	s = fresh()
	step(s, 2, 240)
	step(s, 26, 45)
	assert(s.charge == 0)
end)
test("short / optimized / cutting / consecutive / tapping traces", function()
	local function pattern(name, stages)
		local s = rolling()
		local slides = 0
		for _, p in ipairs(stages) do
			for j = 1, p[2] do
				local old = s.drifting
				step(s, p[1], 1)
				if s.drifting and not old then
					slides += 1
				end
			end
			sample(name, s, p[1])
		end
		return s, slides
	end
	local short = pattern("short", { { 25, 6 }, { 5, 3 } })
	assert(not short.drifting and short.charge > 0)
	local full = pattern("sustained", { { 25, 52 } })
	assert(full.drifting and full.charge > short.charge)
	local opt = pattern("optimized", { { 9, 6 }, { 25, 14 }, { 5, 4 } })
	assert(not opt.drifting and speed(opt) > speed(full))
	local cut = pattern("cutting", { { 25, 26 }, { 5, 6 } })
	assert(not cut.drifting and cut.window > 0)
	local twice, num = pattern("consecutive", { { 25, 24 }, { 5, 6 }, { 21, 24 }, { 9, 5 } })
	assert(num == 2 and twice.charge > 0)
	local tap, entries = pattern("tapping", { { 25, 20 }, { 9, 9 }, { 1, 4 }, { 9, 9 }, { 1, 4 }, { 9, 9 } })
	assert(tap.drifting and entries == 1 and tap.charge > 0)
end)
test("instant re-throttle, nitro saturation/expiration and no held autorepeat", function()
	local s = rolling()
	step(s, 25, 38)
	step(s, 4, 1)
	step(s, 1, 1)
	assert(s.kind == "Instant")
	step(s, 1, 30)
	assert(s.kind == "None")
	step(s, 25, 600)
	approx(s.charge, 1, 1e-9)
	step(s, 33, 1)
	assert(s.kind == "Boost" and s.charge < 0.02)
	step(s, 33, 120)
	assert(s.kind == "None")
	s.charge = 1
	step(s, 33, 1)
	assert(s.kind == "None")
end)
test("air gravity, rising grade and landing", function()
	local s = rolling()
	s.y = 18
	s.vy = 3
	s.ground = false
	step(s, 1, 1)
	assert(not s.ground)
	step(s, 1, 90)
	assert(s.ground)
	approx(s.y, C.hover, 0.001)
	local flat, up = fresh(), fresh()
	for _ = 1, 80 do
		step(flat, 1, 1)
		D.step(up, K.decode(1), C, C.step, function(x)
			return x * 0.14
		end, free)
	end
	assert(up.x < flat.x and up.y > C.hover and up.ground)
end)
test("continuous high-speed rail and endpoint collision vs endpoint-only miss", function()
	local x, z, _, nz, hit = T.sweep(15, 0, 0, 80, C.radius)
	assert(hit and nz < 0)
	approx(z, C.halfWidth - C.radius, 0.02)
	assert(math.abs(80 - C.halfWidth) > C.radius)
	local s = fresh()
	s.x = x
	s.z = z - 0.05
	s.y = 3 + C.hover
	s.vz = 72
	s.yaw = math.pi / 2
	D.step(s, K.decode(1), C, C.step, T.ground, T.sweep)
	assert(s.collision and speed(s) < 20)
	local w = T.rails[13]
	local dx, dz = w.bx - w.ax, w.bz - w.az
	local len = math.sqrt(dx * dx + dz * dz)
	local _, _, _, _, corner =
		T.sweep(w.ax - dz / len * 9, w.az + dx / len * 9, dz / len * 20, -dx / len * 20, C.radius)
	assert(corner)
end)
test("special acceleration policy isolated and bounded", function()
	local s = fresh()
	D.step(s, K.decode(1), C, C.step, ground, free, function()
		return 999
	end)
	local b = fresh()
	step(b, 1, 1)
	approx(s.vx - b.vx, 30 * C.step, 1e-6)
end)
test("countdown gate, early hold vs timed launch", function()
	local early, late = sim(), sim()
	for _ = 1, 180 do
		early.tick(1)
		late.tick(0)
	end
	assert(early.race.phase == "Racing" and early.car.vx == 0)
	early.tick(1)
	late.tick(1)
	assert(early.car.kind == "None" and late.car.kind == "Launch")
end)
local function gate(x)
	return { x = x, z = 0, y = 0, dx = 1, dz = 0, w = 5, s = x }
end
local function cross(r, x)
	R.advance(r, 0.05, x - 1, 0, x + 1, 0, 2)
end
test("ordered directional segment; skip, reverse, height, width and duplicate", function()
	local r = R.new({ gate(10), gate(20) }, gate(0), 9, "Segment", 0, 30)
	R.begin(r)
	R.count(r, 1)
	cross(r, 20)
	R.advance(r, 0.05, 11, 0, 9, 0, 2)
	R.advance(r, 0.05, 9, 9, 11, 9, 2)
	R.advance(r, 0.05, 9, 0, 11, 0, 20)
	assert(r.passed == 0)
	cross(r, 10)
	cross(r, 10)
	assert(r.next == 2)
	cross(r, 20)
	local f = r.finish
	cross(r, 20)
	assert(r.passed == 2 and r.phase == "Finished" and r.finish == f and r.laps == 1)
end)
test("lap, valid anchor, reset integrity, start/finish and restart", function()
	local s = sim()
	for _ = 1, 181 do
		s.tick(0)
	end
	local r = s.race
	local g = r.gates[1]
	R.advance(r, 0.1, g.x - g.dx, g.z - g.dz, g.x + g.dx, g.z + g.dz, g.y + C.hover)
	assert(r.passed == 1)
	s.car.charge = 1
	s.tick(64)
	assert(r.passed == 1 and r.next == 2 and s.car.charge == 0 and s.resets == 1)
	approx(s.car.x, g.x + g.dx, 0.001)
	s.tick(64)
	assert(s.resets == 1)
	for _ = 1, #r.gates * r.laps - 1 do
		local p = r.gates[r.next]
		R.advance(r, 0.03, p.x - p.dx, p.z - p.dz, p.x + p.dx, p.z + p.dz, p.y)
	end
	assert(r.phase == "Finished" and r.lap == C.laps)
	s.tick(128)
	assert(r.phase == "Countdown" and r.next == 1 and r.clock == 0 and s.resets == 0)
end)
test("timeout/DNF beats late crossing, finish before deadline allowed", function()
	for _, v in ipairs({ 0.97, 0.92 }) do
		local r = R.new({ gate(1) }, gate(0), 1, "Segment", 0, 1)
		R.begin(r)
		R.count(r, 1)
		r.clock = v
		R.advance(r, 0.10, 0, 0, 2, 0, 0)
		assert(r.phase == (if v > 0.95 then "DNF" else "Finished"))
	end
end)
test("progress, deterministic ranking/ties and synthetic roster boundaries", function()
	local r = R.new({ gate(10), gate(20) }, gate(0), 1, "Segment", 0, 30)
	approx(R.progress(r, 5, 20), 0.5, 1e-7)
	local a = R.ranking({
		{ id = "z", status = "DNF", progress = 3, time = -1 },
		{ id = "c", status = "Finished", progress = 4, time = 12 },
		{ id = "a", status = "Racing", progress = 2, time = -1 },
		{ id = "b", status = "Finished", progress = 4, time = 12 },
		{ id = "d", status = "Finished", progress = 4, time = 10 },
	})
	assert(a[1].id == "d" and a[2].id == "b" and a[3].id == "c" and a[5].status == "DNF")
	for n = 1, 9 do
		local ids, team = {}, {}
		for i = 1, n do
			ids[i] = tostring(i)
			team[tostring(i)] = if i % 2 == 0 then "R" else "B"
		end
		assert(R.roster(ids) == (n >= 2 and n <= 8))
		assert(R.roster(ids, team) == (n == 4 or n == 6 or n == 8))
	end
	assert(not R.roster({ "a", "a" }))
end)
test("validated input and editable conflict-free bindings", function()
	assert(K.valid(1, 255, 0))
	for _, p in ipairs({
		{ 1, 0, 1 },
		{ 0 / 0, 0, -1 },
		{ 2, -1, 0 },
		{ 2, 256, 0 },
		{ 2, 0.5, 0 },
		{ "move", 1, 0 },
		{
			1,
			{},
			0,
		},
	}) do
		assert(not K.valid(table.unpack(p)))
	end
	local m = table.clone(K.defaults)
	assert(not K.bind(m, "Gas", "Left") and K.bind(m, "Gas", "W") and K.defaults.Gas == "Up")
end)
test("30/60/144 FPS identical fixed ticks and stall accounting", function()
	local baseline
	for _, hz in ipairs({ 30, 60, 144 }) do
		local s = sim()
		for _ = 1, hz * 8 do
			s.frame(1 / hz, function()
				return if s.ticks < 300 then 1 else 25
			end)
		end
		assert(s.ticks == 480)
		if baseline then
			approx(s.car.x, baseline.x, 0.00001)
			approx(s.car.z, baseline.z, 0.00001)
		else
			baseline = table.clone(s.car)
		end
		s.frame(1, function()
			return 0
		end)
		approx(s.dropped, 0.75, 0.00001)
	end
end)
-- Offline trajectory fixture: only lives here, never mapped into either Place.
test("full test circuit: drive from countdown to every gate and finish; no teleport or reset", function()
	local s = sim()
	local high, air, low = 0, 0, math.huge
	for _ = 1, 60 * (C.timeout + C.countdown + 1) do
		local car = s.car
		local arc = T.arcAt(car.x, car.z)
		local target = T.sample(arc + 19)
		local delta = math.atan2(target.z - car.z, target.x - car.x) - car.yaw
		delta = math.atan2(math.sin(delta), math.cos(delta))
		local v = speed(car)
		local mask = if v < 58 then 1 elseif v > 64 then 2 else 0
		if delta > 0.025 then
			mask += 8
		elseif delta < -0.025 then
			mask += 4
		end
		s.tick(mask)
		if s.ticks % 60 == 0 or s.race.phase == "Finished" then
			telemetry("loop", s, mask)
		end
		high = math.max(high, car.y)
		low = math.min(low, car.y)
		if not car.ground then
			air += 1
		end
		if s.race.phase == "Finished" or s.race.phase == "DNF" then
			break
		end
	end
	local r = s.race
	print(
		string.format(
			"REPLAY phase=%s seconds=%.3f passed=%d hits=%d resets=%d yRange=%.2f airTicks=%d length=%.2f",
			r.phase,
			r.clock,
			r.passed,
			s.hits,
			s.resets,
			high - low,
			air,
			T.length
		)
	)
	assert(r.phase == "Finished" and r.passed == #T.gates * C.laps and s.resets == 0 and high - low > 16)
end)
test("integrated physical wall and reset events reach HUD snapshot", function()
	local s = sim()
	while s.race.phase == "Countdown" do
		s.tick(0)
	end
	for _ = 1, 64 do
		s.tick(1)
	end
	for _ = 1, 200 do
		s.tick(25)
		if s.hits > 0 then
			break
		end
	end
	assert(s.hits > 0)
	telemetry("wall", s, 25)
	local old = s.race.passed
	s.tick(64)
	local snap = s.snapshot(64)
	assert(snap.hits > 0 and snap.resets == 1 and snap.speed == 0 and s.race.passed == old)
	telemetry("reset", s, 64)
end)
print(string.format("%d pure test groups passed; NOT Roblox Studio", n))
