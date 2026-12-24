local version = ...
local D = require("../src/shared/Driving")
local T = require("../src/shared/Track")
local C = require("../src/shared/Tune")
local K = require("../src/shared/Controls")
local function speed(s)
	return math.sqrt(s.vx * s.vx + s.vz * s.vz)
end
local function walls(fixture)
	local t = T.build(C.halfWidth)
	if fixture == "strip" then
		table.clear(t.rails)
		for _, z in ipairs({ -20, 20 }) do
			table.insert(t.rails, { ax = -1000, az = z, bx = 1000, bz = z, inside = -math.sign(z) })
		end
		t.ground = function()
			return 3
		end
	end
	return t
end
local function trial(fixture, side, mode, deg)
	local t = walls(fixture)
	local a = math.rad(deg) * side
	local s = D.new(-60, side * (20 - C.radius - 0.03), 3 + C.hover, a)
	s.vx = 86 * math.cos(a)
	s.vz = 86 * math.sin(a)
	if mode == "drift" then
		s.drifting = true
		s.yaw += 0.18 * side
		s.slip = -0.18 * side
		s.dir = side
		s.slideTime = 0.3
	elseif mode == "boost" then
		s.boost = 0.8
		s.kind = "Boost"
	end
	s.charge = 0.32
	local input = if mode == "drift" then 17 + (if side > 0 then 8 else 4) else 1
	local first, hits, startX, nx, nz = nil, 0, s.x, 0, 0
	local lastSpeed, along, recover, clearTime
	-- The solver's actual first incident velocity (after throttle/grip, before impact).
	local ivx, ivz
	local function sweep(x, z, dx, dz, r)
		local ex, ez, wx, wz, hit, toi = t.sweep(x, z, dx, dz, r)
		if hit and not first and ivx == nil then
			nx = wx
			nz = wz
			ivx = dx / C.step
			ivz = dz / C.step
		end
		return ex, ez, wx, wz, hit, toi
	end
	for k = 1, 240 do
		local before = table.clone(s)
		-- One second of held initial input, then left/right AWAY while accelerating; identical A/B.
		local mask = if k <= 60
			then input
			elseif k <= 118 then 1 + (if side * math.cos(a + (if mode == "drift" then 0.18 * side else 0)) > 0
				then 4
				else 8)
			else 1
		D.step(s, K.decode(mask), C, C.step, t.ground, sweep)
		if s.collision and k <= 60 then
			hits += 1
		end
		if s.collision and not first then
			local inc = math.sqrt(ivx ^ 2 + ivz ^ 2)
			first = {
				version,
				fixture,
				side,
				mode,
				deg,
				k,
				nx,
				nz,
				ivx,
				ivz,
				s.vx,
				s.vz,
				inc,
				speed(s),
				100 * speed(s) / inc,
				s.x - before.x,
			}
			for _, v in ipairs({
				before.slip,
				s.slip,
				before.charge,
				s.charge,
				tostring(before.drifting),
				tostring(s.drifting),
				before.kind,
				s.kind,
			}) do
				table.insert(first, v)
			end
		end
		if k == 60 then
			along = s.x - startX
			lastSpeed = speed(s)
		end
		if k >= 61 and not clearTime and side * s.z <= 20 - C.radius - 1 then
			clearTime = (k - 60) / 60
		end
		if k >= 61 and not recover and side * s.z <= 20 - C.radius - 1 and speed(s) >= 60 then
			recover = (k - 60) / 60
		end
	end
	assert(first, "no contact")
	for j, v in ipairs({ along, hits, lastSpeed, recover or -1, clearTime or -1 }) do
		table.insert(first, 16 + j, v)
	end
	local columns = {}
	for _, v in ipairs(first) do
		table.insert(columns, if type(v) == "number" then string.format("%.8g", v) else v)
	end
	print(table.concat(columns, ","))
	return first
end
for _, fixture in ipairs({ "strip", "track" }) do
	for _, side in ipairs({ -1, 1 }) do
		for _, mode in ipairs({ "gas", "drift", "boost" }) do
			for _, deg in ipairs({ 10, 45, 90 }) do
				trial(fixture, side, mode, deg)
			end
		end
	end
end
