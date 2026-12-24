local rig = require("../plaza/client/ChaseRig")
local oldRig = require("../expanse/client/ChaseRig")
local course = require("../zenith/shared/Course")
local series = require("../zenith/shared/Series")
local gates = require("../zenith/shared/Sectors")
local track = require("../src/shared/Track")
local routes = require("../plaza/shared/Routes")
local rules = require("../expanse/shared/FlightRules")
local fleet = series.fleet(rules.fleet(require("../candidate/shared/Fleet")))
local base = require("../src/shared/Tune")
local t = routes.build(series.track(course, track, gates, "Fjord"), track)
local art = require("../zenith/shared/Art")
local limit = routes.clearance(
	t,
	require("../expanse/client/CameraClearance").new(
		t.geo.surface,
		t.rocks,
		{ art.forVenue(t.venue.theme).landmarks(t, t.geo.surface) }
	)
)
local rows = t.sectors[7].main.rows
local pt = rows[math.floor(#rows / 2)]
local cfg = fleet.tune(base, fleet.profile(), "Iris", false)
local count = 0
local oldMin, newMin = math.huge, math.huge
for _, hz in ipairs({ 30, 60, 144 }) do
	for _, side in ipairs({ -1, 1 }) do
		for _, angle in ipairs({ 0, 10, 45, 90, -45 }) do
			local x = pt.x - pt.dz * side * (pt.edge - cfg.radius)
			local z = pt.z + pt.dx * side * (pt.edge - cfg.radius)
			local q = {
				x = x,
				z = z,
				y = t.ground(x, z) + cfg.hover,
				yaw = math.atan2(pt.dz, pt.dx) + math.rad(angle * side),
				speed = 167,
				cool = 0,
				skill = 0,
				boost = 0,
			}
			for _, module in ipairs({ oldRig, rig }) do
				local r = module.new()
				for _ = 1, hz do
					module.step(r, 1 / hz, q, cfg.top, cfg.class, true, 1, false, 3, 1430 / 698, limit)
					if module == rig then
						assert((q.x - r.x) * math.cos(q.yaw) + (q.z - r.z) * math.sin(q.yaw) >= 8.99)
						assert(r.arm == r.distance)
					end
				end
				if module == rig then
					assert(r.arm > 15.9)
					if angle == 0 then
						assert(r.blocked)
					end
					newMin = math.min(newMin, r.arm)
				else
					oldMin = math.min(oldMin, r.arm)
				end
			end
			count += 1
		end
	end
end
assert(oldMin == 0)
print(("Fjord 07, Iris at 167, %d cases after 1s, min boom %.2f -> %.2f"):format(count, oldMin, newMin))
local function trial(controller, c)
	local engine = controller(require("../src/shared/Driving"), require("../expanse/shared/Contact"), {
		grade = function()
			return 0, 0
		end,
	})
	local function spawn()
		local state = engine.new(0, 0, c.hover, 0)
		state.vx = c.top
		return state
	end
	local function tick(state, mask)
		engine.step(state, rules.keys(require("../src/shared/Controls")).decode(mask), c, c.step, function()
			return 0
		end, function(x, z, dx, dz)
			return x + dx, z + dz, 0, 0, false
		end)
	end
	local q = spawn()
	for _ = 1, 6 do
		tick(q, 9)
	end
	local first = math.deg(q.yaw)
	for _ = 7, 30 do
		tick(q, 9)
	end
	local released = q.yaw
	for _ = 1, 60 do
		tick(q, 1)
	end
	local extra = math.deg(q.yaw - released)
	local pulse, burn = spawn(), spawn()
	for _ = 1, 48 do
		tick(pulse, 33)
		tick(burn, 257)
	end
	local slide = spawn()
	for _ = 1, 46 do
		tick(slide, 25)
	end
	tick(slide, 1)
	assert(slide.kind == "Exit")
	return first, extra, pulse.vx / c.top, burn.vx / c.top
end
for _, id in ipairs(fleet.ids) do
	local c = fleet.tune(base, fleet.profile(), id, false)
	local a, b = trial(require("../expanse/shared/Arcade"), c)
	local x, y, v1, v2 = trial(require("../plaza/shared/Arcade"), c)
	assert(x > a and y < b * 0.5 and v1 > 1.19 and v2 > v1 and v2 < 1.39)
	print(("CONTROL,%s,%.2f,%.2f,%.2f,%.2f,%.3f,%.3f"):format(id, a, x, b, y, v1, v2))
end
local broadcast = require("../plaza/client/Broadcast")
for i = 0, 5 do
	local prev = {}
	for j = 0, 1439 do
		local k, _, positions = broadcast.frame(i * 144 + j / 10)
		assert(k == i % 3 + 1 and #positions == 8)
		for _, v in ipairs(positions) do
			assert(v.progress >= (prev[v.id] or 0) and v.progress <= 10)
			prev[v.id] = v.progress
		end
	end
	for _, p in pairs(prev) do
		assert(p == 10)
	end
end
print("PASS exhibition sequence, 6 heats with 8 finishes")
