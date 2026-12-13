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

local function when(t, open)
	for i = 0, 780 do
		local ok, time = t.shutter(i / 60)
		if ok == open and time > 2 then
			return i / 60
		end
	end
	error("missing phase")
end
local function run(t, l, take)
	local r = seed(t, l.from - 132, 8 * l.sign, 152)
	local start = when(t, true)
	r.age = start
	local seen = false
	for _ = 1, 560 do
		local aim = r.d + math.clamp(r.speed * 0.35, 26, 74)
		local p = t.sample(aim)
		local f = math.clamp((aim - l.from + 132) / 127, 0, 1)
		local side = if take and aim < l.to and not seen then l.sign * (8 + 16 * f * f * (3 - 2 * f)) else 0
		local angle = math.atan2(p.z + p.dx * side - r.z, p.x - p.dz * side - r.x) - r.yaw
		local err = math.atan2(math.sin(angle), math.cos(angle)) - r.turn * 0.072 - r.slip * 0.45
		local mask = if err > 0.019 then 8 elseif err < -0.019 then 4 else 0
		if
			mask ~= 0
			and (math.abs(err) > 0.065 or (take and l.kind == "Drift" and r.d > l.from - 65 and r.d < l.from - 5))
		then
			mask += 16
		end
		local prev = r.d
		P.step(t, r, if r.rail > 0 then 1 else 1 + mask)
		if r.rail > 0 then
			assert(r.rail == l.id and r.fastLane and take)
			seen = true
		end
		local goal = l.to + 40
		assert(not r.collision and r.wreck == 0, "contact " .. t.id .. " " .. l.kind .. " " .. r.d)
		if r.d >= goal then
			assert(take == seen and r.gate == math.floor(24 * r.d / t.length))
			return r.age - start - P.dt * (r.d - goal) / (r.d - prev)
		end
	end
	error("did not exit")
end
local K = require("../v018/shared/Kit")
local designs = {}
for id = 1, 3 do
	local t = C.get(id)
	local green = 0
	for n = 0, 779 do
		local open, sec, height = t.shutter(n / 60)
		assert(sec > 0 and height >= 0 and height <= 1)
		if open then
			green += 1
			assert(height >= 0.5)
		else
			assert(height <= 0.5)
		end
	end
	assert(green == 480)
	for _, l in ipairs(t.lanes) do
		local normal = run(t, l, false)
		local bypass = run(t, l, true)
		print(string.format("%s %s  %.3f -> %.3f  saved %.3f", t.spec.theme, l.kind, normal, bypass, normal - bypass))
		assert(normal > bypass + 0.22)
		if l.kind == "Drift" then
			local r = seed(t, l.from - 1, l.side, 160)
			P.step(t, r, 1)
			assert(r.rail > 0 and not r.fastLane)
			for _ = 1, 240 do
				if r.rail == 0 then
					break
				end
				P.step(t, r, 1)
			end
			assert(r.rail == 0 and r.charge < 0.01)
		elseif l.kind == "Gate" then
			for pass = 0, 2 do
				local r = seed(t, l.from - 26, l.side, 175)
				r.age = when(t, false)
				if pass > 0 then
					r.loadQ = if pass == 1 then 1 else 2
					assert(P.use(t, r, "Q") and not P.use(t, r, "Q"))
				end
				for _ = 1, 10 do
					P.step(t, r, 1)
				end
				if pass == 0 then
					assert(r.wreck > 0)
				elseif pass == 1 then
					assert(r.wreck == 0 and r.guard == 0 and r.d < l.from and r.blocked > 0)
				else
					assert(r.rail == l.id and r.wreck == 0 and r.d > l.from)
				end
			end
		end
	end
	for _, m in ipairs(t.movers) do
		local now = 0
		while t.lift(m, now + 0.06) > 0 do
			now += 0.05
		end
		designs[m.style] = true
		local kit = K.rig(m.style)
		assert(#kit >= 4)
		for _, v in ipairs(kit) do
			local color, x, y, z, _, _, alpha = K.pose(t, m, v, now)
			assert(x == x and y == y and z == z and K.palette(t.id)[color] and alpha >= 0 and alpha <= 1)
		end
		for _, item in ipairs({ 1, 5 }) do
			local r = seed(t, m.d - 14, t.slide(m, now + 0.06), 180)
			r.age = now
			r.loadQ = item
			assert(P.use(t, r, "Q"))
			for _ = 1, 10 do
				P.step(t, r, 1)
			end
			assert(r.wreck == 0 and r.usedQ)
			if item == 1 then
				assert(r.blocked > 0 and r.guard == 0)
			else
				assert(not r.collision and r.phase > 0 and r.d > m.d)
			end
		end
	end
	local b = t.branch
	local r = seed(t, b.from - 103, b.side, 167)
	r.charge = 0.45
	assert(P.use(t, r, "E") and r.pulse == 1.5 and r.charge == 0.45)
	for _ = 1, 110 do
		local p = t.sample(r.d + 60)
		local e = math.atan2(p.z + b.side * p.dx - r.z, p.x - b.side * p.dz - r.x) - r.yaw
		local turn = math.atan2(math.sin(e), math.cos(e)) - r.turn * 0.075 - r.slip * 0.4
		P.step(t, r, if turn > 0.02 then 9 elseif turn < -0.02 then 5 else 1)
		if r.bridge then
			break
		end
	end
	assert(r.bridge and r.usedE and not P.use(t, r, "Q") and not r.usedQ)
	for _, d in ipairs({ b.from - 65, t.length - 50 }) do
		local a = seed(t, d, 0, 170)
		a.loadQ = 2
		assert(not P.use(t, a, "Q") and not a.usedQ)
		near(a.d, d)
	end
end
assert(#designs == 9)
print(
	"PASS gate schedule, shield and phase vs 18 machines, unassisted drift denial, safe blink and powered jump on 3 circuits"
)
local t = C.get(1)
local r = seed(t, 100, 0, 100)
r.loadQ = 2
local front = seed(t, 160, 0, 110)
assert(not P.use(t, r, "Q", { { s = r }, { s = front } }) and not r.usedQ)
assert(P.use(t, r, "Q") and r.usedQ)
near(r.d, 160)
local one = seed(t, 110, 0, 160)
local two = seed(t, 115, 0, 120)
one.loadQ = 5
assert(P.use(t, one, "Q"))
one.age, two.age = 5, 5
P.bump(t, one, two)
near(two.vx, 120)
local base = seed(t, 100, 0, 112)
local anchor = P.copy(base)
anchor.loadQ = 4
assert(P.use(t, anchor, "Q"))
for _ = 1, 15 do
	P.step(t, base, 25)
	P.step(t, anchor, 25)
end
assert(math.abs(anchor.slip) < math.abs(base.slip) and anchor.yaw > base.yaw)
local phase = seed(t, 0, t.half(0) - 3.61, 134, 90)
phase.loadQ = 5
assert(P.use(t, phase, "Q"))
P.step(t, phase, 1)
assert(phase.wreck == 2)
print("PASS occupied blink rejection and retry, phase hull separation, solid exterior wall, anchor grip and steering")
