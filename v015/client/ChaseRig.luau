-- Cosmetic camera, never writes to the predicted pose or the server.
local Rig = {}
local modes = { 1, 0.94, 1.23 }
local gains = { 0, 0.4, 1 }
local widths = { Sable = 2.8, Tern = 3.75, Iris = 1.45 }
-- Rear arm, vertical FOV, optical softness, line power, impulse.
local profiles = {
	Draft = { 17.5, 85, 1, 0.45, 0 },
	Pad = { 24, 95, 1.5, 0.88, 0.87 },
	Launch = { 26, 99, 1.65, 0.95, 1.0 },
	Boost = { 29, 103, 1.75, 1, 1.12 },
	Wreck = { 18, 83, 0, 0, 1 },
}
local function damp(a, b, dt, t90)
	return b + (a - b) * math.exp(-math.log(10) * dt / t90)
end
function Rig.state(q, _class, racing)
	if not racing or q.finish then
		return "Cruise"
	end
	if (q.wreck or 0) > 0 then
		return "Wreck"
	end
	if q.boost > 0 then
		return if q.kind == "Launch" or q.kind == "Pad" then q.kind else "Boost"
	end
	return if (q.draft or 0) > 0.12 then "Draft" else "Cruise"
end
function Rig.targets(speed, top, state, mode, comfort, intensity)
	local u = math.clamp(speed / math.max(1, top), 0, 1)
	local n = u * u * (3 - 2 * u)
	local d, f, g, l = 9 + 7 * n, 68 + 14 * n ^ 1.48, 0.42 * n * n, 0.21 * n * n
	if profiles[state] then
		d, f, g, l = table.unpack(profiles[state], 1, 4)
	end
	local zoom = if comfort then 0.47 else 1
	d = (9 + (d - 9) * zoom) * modes[mode]
	f = 68 + (f - 68) * zoom
	return d, f, 3.65 + (d - 9) * 0.155, 3.2 + (d - 9) * 0.27, g * gains[intensity], l * gains[intensity]
end
function Rig.new()
	return {}
end
function Rig.reset(r)
	table.clear(r)
end
function Rig.step(r, dt, q, top, class, racing, mode, comfort, intensity, aspect, limit, shake, surface)
	dt = math.clamp(dt, 0, 0.15)
	local state = Rig.state(q, class, racing)
	local d, f, h, look, blur, lines =
		Rig.targets(if racing then q.speed else 0, top, state, mode, comfort, if racing then intensity else 1)
	local shape = widths[class] or 3.75
	local function frameMin(fov)
		return 4.6 + shape / (math.tan(math.rad(fov / 2)) * math.max(0.36, aspect) * 0.88)
	end
	d = math.max(d, frameMin(f))
	if not r.distance then
		local idle, fov, height, look0 = Rig.targets(0, top, "Cruise", mode, comfort, 1)
		r.fov, r.height, r.look = fov, height, look0
		r.distance = math.max(idle, frameMin(fov))
		r.yaw, r.pitch = q.yaw, q.pitch or 0
		r.blur, r.lines, r.crest = 0, 0, 0
		r.t, r.kick, r.landing = 0, 0, 0
	end
	local profile = profiles[state]
	if profile and profile[5] > 0 and state ~= r.state then
		r.t, r.kick, r.landing = 0, profile[5], 0
	elseif r.air and not q.air and state ~= "Wreck" then
		r.t, r.kick, r.landing = 0, 0.47, 0.31
	end
	r.air = q.air
	if not shake or comfort or intensity == 1 or not racing then
		r.kick, r.landing = 0, 0
	end
	r.t += dt
	local rate = if d > r.distance then (if profile then 0.16 else 0.26) else 0.54
	r.distance = damp(r.distance, d, dt, rate)
	r.fov = damp(r.fov, f, dt, if f > r.fov then 0.23 else 0.54)
	r.height = damp(r.height, h, dt, rate)
	r.look = damp(r.look, look, dt, rate)
	r.blur = if not racing or intensity == 1 then 0 else damp(r.blur, blur, dt, rate)
	r.lines = if not racing or intensity == 1 then 0 else damp(r.lines, lines, dt, rate)
	local delta = q.yaw - r.yaw
	r.yaw += damp(0, math.atan2(math.sin(delta), math.cos(delta)), dt, 0.105)
	r.pitch = damp(r.pitch, math.clamp(q.pitch or 0, -0.52, 0.52), dt, 0.16)
	local dx, dz = math.cos(r.yaw), math.sin(r.yaw)
	-- A short, bounded optical knock with no permanent vibration.
	local strength = r.kick * math.exp(-10 * r.t)
	local shift = 0.13 * strength * math.sin(74 * r.t)
	local bob = 0.16 * strength * math.sin(57 * r.t) - r.landing * math.exp(-11 * r.t)
	local pivot = q.y + 3.65
	local rise = r.height - 3.65 - r.distance * math.tan(r.pitch) * 0.86
	local clear = limit(q.x, pivot, q.z, -dx * r.distance, rise, -dz * r.distance)
	r.arm = r.distance
	r.blocked = clear < 0.9999
	r.x, r.y, r.z = q.x - dx * r.arm - dz * shift, pivot + rise + bob, q.z - dz * r.arm + dx * shift
	-- Clamp from below only. A bridge encountered at an underpass must not
	-- jump to an unrelated road sheet, so surface() uses the pilot's sheet.
	if surface then
		local floor = surface(r.x, r.z)
		local minRise = if floor then math.max(0, floor + 1.8 - r.y) else 0
		r.crest = math.max(minRise, damp(r.crest, 0, dt, 0.24))
		r.y += r.crest
	end
	local ahead = r.look
	r.tx, r.ty, r.tz = q.x + dx * ahead, q.y + 0.65 + ahead * math.tan(r.pitch) * 0.64, q.z + dz * ahead
	r.state = state
	return r
end
return Rig
