-- Focused tests for the shared core. Seed precise pre-impact states on the same course as players.
local C = require("../v019/shared/Circuit")
local tune = require("../src/shared/Tune")
local P: { [string]: any } = require("../v020/shared/Pilot")(tune, require("../overdrive/shared/Contact"))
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
for id = 4, 4 do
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
			for _ = 1, 300 do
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
end
