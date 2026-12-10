local R = require("../expanse/client/ChaseRig")
local Geom = require("../expanse/client/CameraClearance")
local Art = require("../expanse/shared/Art")
local T = require("../expanse/shared/Course")
local course = T.build(require("../src/shared/Track"), false)
local Rules = require("../expanse/shared/FlightRules")
local Fleet = Rules.fleet(require("../candidate/shared/Fleet"))
local C = Fleet.tune(require("../src/shared/Tune"), Fleet.profile(), "Sable", false)
local K = Rules.keys(require("../src/shared/Controls"))
local D = require("../expanse/shared/Arcade")(require("../src/shared/Driving"), require("../expanse/shared/Contact"), {
	grade = function()
		return 0, 0
	end,
})
local function floor()
	return 0
end
local free = function()
	return 1
end
local function eq(a, b, tol)
	assert(math.abs(a - b) < (tol or 1e-5), string.format("%.8f differs from %.8f", a, b))
end
local function run(name, fn)
	fn()
	print("PASS", name)
end
local function pose()
	return { x = 0, y = 2, z = 0, speed = 0, yaw = 0, pitch = 0, boost = 0, kind = "None", cool = 0, skill = 0 }
end
run("fleet-relative profile: monotone, bounded, boost precedence in all modes", function()
	for _, id in ipairs(Fleet.ids) do
		local top = Fleet.tune(C, Fleet.profile(), id, false).top
		for mode = 1, 3 do
			for _, comfort in ipairs({ true, false }) do
				local prev, pf = 0, 0
				for i = 0, 120 do
					local d, f = R.targets(top * i / 100, top, "Cruise", mode, comfort, 3)
					assert(d >= prev and f >= pf)
					prev, pf = d, f
				end
				local a, af = R.targets(22, top, "Pulse", mode, comfort, 3)
				local b, bf = R.targets(46, top, "Burn", mode, comfort, 3)
				assert(prev < a and a < b and pf < af and af < bf and b < 35)
			end
		end
	end
	eq(R.targets(0, 170, "Cruise", 1, false, 3), 9)
	eq(R.targets(85, 170, "Cruise", 1, false, 3), 12.5)
	eq(R.targets(170, 170, "Cruise", 1, false, 3), 16)
end)
run("actual authoritative drive body: rejected input, overlap, release, expiry, overheat and class", function()
	local b = D.new(0, 0, C.hover, 0)
	local function tick(mask, n)
		for _ = 1, n or 1 do
			D.step(b, K.decode(mask), C, 1 / 60, floor, function(x, z, dx, dz)
				return x + dx, z + dz, 0, 0, false, 1
			end)
		end
	end
	tick(289)
	assert(R.state(b, "Sable", true) == "Cruise")
	tick(1, 100)
	b.charge = 0
	tick(33)
	assert(R.state(b, "Sable", true) == "Cruise")
	tick(1)
	b.charge = 1
	tick(33)
	assert(R.state(b, "Sable", true) == "Pulse")
	tick(257)
	assert(R.state(b, "Sable", true) == "Burn" and b.kind == "Boost")
	tick(1)
	assert(R.state(b, "Sable", true) == "Pulse")
	tick(1, 60)
	assert(R.state(b, "Sable", true) == "Cruise")
	tick(257, 190)
	assert(b.cool > 0 and R.state(b, "Sable", true) == "Cruise")
	tick(1, 170)
	tick(513)
	assert(
		R.state(b, "Iris", true) == "Burst"
			and R.state(b, "Tern", true) == "Cruise"
			and R.state(b, "Iris", false) == "Cruise"
	)
end)
run("30/60/144 Hz pullback and return: identical at common time, no overshoot", function()
	local vals = {}
	for _, hz in ipairs({ 30, 60, 144 }) do
		local r, q = R.new(), pose()
		q.speed = 170
		local function step()
			q.x += q.speed / hz
			R.step(r, 1 / hz, q, 170, "Sable", true, 1, false, 3, 16 / 9, free)
			eq(q.x - r.x, r.arm)
		end
		for _ = 1, 3 * hz do
			step()
		end
		q.boost = 1
		q.kind = "Boost"
		local prev = r.distance
		for _ = 1, hz / 2 do
			step()
			assert(r.distance >= prev and r.distance < 23)
			prev = r.distance
		end
		local peak = r.distance
		q.boost = 0
		q.kind = "None"
		for _ = 1, hz / 2 do
			step()
			assert(r.distance <= prev and r.distance > 16)
			prev = r.distance
		end
		assert(peak > 22.8 and r.distance < 17)
		table.insert(vals, { peak, r.distance, r.fov })
		print(string.format("TRANSITION,%d,%.5f,%.5f,%.5f", hz, peak, r.distance, r.fov))
	end
	for _, v in ipairs(vals) do
		for k, n in ipairs(v) do
			eq(n, vals[1][k])
		end
	end
end)
run("actual hull mesh projection for every chassis/Lens/C mode and portrait/landscape", function()
	for _, id in ipairs(Fleet.ids) do
		local points = Art.ship(id).v
		for _, aspect in ipairs({ 16 / 9, 4 / 3, 9 / 16 }) do
			for mode = 1, 3 do
				for _, state in ipairs({ "Cruise", "Pulse", "Burn" }) do
					local r, q = R.new(), pose()
					q.boost = if state == "Pulse" then 0.8 else 0
					q.kind = "Boost"
					q.thrustActive = state == "Burn"
					for _ = 1, 300 do
						R.step(r, 1 / 60, q, 170, id, true, mode, false, 3, aspect, free)
					end
					local a = math.atan2(r.ty - r.y, r.tx - r.x)
					local ca, sa = math.cos(a), math.sin(a)
					local tan = math.tan(math.rad(r.fov / 2))
					for _, v in ipairs(points) do
						local x, y, z = -v[3] - r.x, q.y + v[2] - r.y, v[1]
						local depth = x * ca + y * sa
						assert(
							depth > 0.5
								and math.abs(z / (depth * tan * aspect)) < 1
								and math.abs((-x * sa + y * ca) / (depth * tan)) < 1,
							id .. "/" .. aspect .. "/" .. mode .. "/" .. state
						)
					end
				end
			end
		end
	end
end)
run("course rocks and CanQuery=false structures constrain boom; terrain, bounded release, epoch cleanup", function()
	local clip, add =
		Geom.new(T.surface, course.rocks, { Art.landmarks(course, T.surface), Art.beacons(course, T.surface) })
	local r = course.rocks[1]
	local a, b = r.ring[1], r.ring[2]
	local x, z = (a.x + b.x) / 2, (a.z + b.z) / 2
	local ux, uz = x - r.x, z - r.z
	local len = math.sqrt(ux ^ 2 + uz ^ 2)
	ux /= len
	uz /= len
	local h = T.surface(x, z)
	local f = clip(x + 8 * ux, h + 7, z + 8 * uz, -ux * 22, 0, -uz * 22)
	assert(f > 0.20 and f < 0.40)
	eq(clip(x + 8 * ux, h + r.h + 25, z + 8 * uz, -ux * 22, 0, -uz * 22), 1)
	local solarY = T.surface(500, -350)
	assert(clip(525, solarY + 48, -350, -32, 0, 0) < 0.8)
	add({ -7, 9, -1, -6, 14, 1 })
	assert(clip(0, 11, 0, -12, 0, 0) < 0.5)
	local bank = Geom.new(function(x1)
		return math.max(0, -x1 - 2) * 1.4
	end, {}, {})
	assert(bank(0, 5, 0, -9, 0, 0) < 0.8)
	local s, q = R.new(), pose()
	q.thrustActive = true
	for _ = 1, 120 do
		R.step(s, 1 / 60, q, 170, "Iris", true, 1, false, 3, 16 / 9, free)
	end
	R.step(s, 1 / 60, q, 170, "Iris", true, 1, false, 3, 16 / 9, function()
		return 0.08
	end)
	assert(s.arm < 2.3 and s.y > q.y + 3)
	local blocked = s.arm
	R.step(s, 1 / 60, q, 170, "Iris", true, 1, false, 3, 16 / 9, free)
	assert(s.arm > blocked and s.arm < 10)
	R.reset(s)
	q.x = 2500
	q.yaw = math.pi
	R.step(s, 1 / 60, q, 170, "Iris", false, 1, false, 3, 16 / 9, free)
	eq(s.arm, 9)
	eq(s.blur, 0)
	eq(s.lines, 0)
	eq(s.x, 2509)
end)
run("visual levels and independent comfort; no effects at rest or Off", function()
	for level = 1, 3 do
		local d, f, _, _, blur, lines = R.targets(0, 170, "Cruise", 1, false, level)
		eq(blur, 0)
		eq(lines, 0)
		eq(d, 9)
		eq(f, 68)
		local dist, fov, _, _, b, l = R.targets(170, 170, "Burn", 1, true, level)
		assert(dist < 28 and fov < 96)
		eq(b, ({ 0, 1.8, 4.5 })[level])
		eq(l, ({ 0, 0.4, 1 })[level])
	end
end)
run("bank/crest and wrapped yaw: stable horizon and tracking on a moving render pose", function()
	local ends = {}
	for _, hz in ipairs({ 30, 60, 144 }) do
		local r, q = R.new(), pose()
		q.speed = 163
		for i = 0, hz * 3 do
			local now = i / hz
			local yaw = 3.0 + 0.7 * now
			q.x = 100 * math.sin(yaw)
			q.z = -100 * math.cos(yaw)
			q.y = 4 + 2 * math.sin(now)
			q.pitch = 0.075 * math.cos(now)
			q.roll = 0.45 * math.sin(now * 6)
			q.yaw = math.atan2(math.sin(yaw), math.cos(yaw))
			R.step(r, 1 / hz, q, 170, "Tern", true, 1, false, 3, 16 / 9, free)
			local dx, dz = q.x - r.x, q.z - r.z
			eq(math.sqrt(dx * dx + dz * dz), r.arm)
			assert(r.y > q.y + 2.4 and r.yaw > 2.95 and r.yaw < 5.2 and math.abs(r.yaw - yaw) < 0.045)
		end
		table.insert(ends, r)
		print(string.format("CURVE,%d,%.5f,%.5f,%.5f", hz, r.arm, r.yaw, r.pitch))
	end
	assert(math.abs(ends[1].yaw - ends[3].yaw) < 0.01)
end)
