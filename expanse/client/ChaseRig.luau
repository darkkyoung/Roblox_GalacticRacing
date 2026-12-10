-- Client-side optical state. Distances are horizontal studs, not the length of the inclined boom.
local Rig = {}
local modes = { 1, 0.94, 1.23 }
local gains = { 0, 0.4, 1 }
local widths = { Sable = 2.8, Tern = 3.75, Iris = 1.45 }
local function sat(x)
	return math.clamp(x, 0, 1)
end
local function damp(a, b, dt, t90)
	return b + (a - b) * math.exp(-math.log(10) * dt / t90)
end
function Rig.state(body, class, racing)
	if not racing or body.cool > 0 then
		return "Cruise"
	end
	if body.thrustActive then
		return "Burn"
	end
	if body.boost > 0 and body.kind == "Boost" then
		return "Pulse"
	end
	if class == "Iris" and body.skill > 0 then
		return "Burst"
	end
	if body.boost > 0 and body.kind == "Exit" then
		return "Exit"
	end
	return "Cruise"
end
function Rig.targets(speed, top, state, mode, comfort, intensity)
	local u = sat(speed / math.max(1, top))
	local n = u * u * (3 - 2 * u)
	local d, f, g, l = 9 + 7 * n, 68 + 14 * n ^ 1.48, 0.85 * n * n, 0.23 * n * n
	if state == "Burn" then
		d, f, g, l = 28, 96, 4.5, 1
	elseif state == "Pulse" then
		d, f, g, l = 23, 90, 3, 0.79
	elseif state == "Burst" then
		d, f, g, l = 20, 86, 2.1, 0.57
	elseif state == "Exit" then
		d, f, g, l = 17.5, 83, 1.45, 0.40
	end
	local zoom = if comfort then 0.47 else 1
	d = (9 + (d - 9) * zoom) * modes[mode]
	f = 68 + (f - 68) * zoom
	local gain = gains[intensity]
	return d, f, 3.65 + (d - 9) * 0.155, 3.2 + (d - 9) * 0.27, g * gain, l * gain
end
function Rig.new()
	return {}
end
function Rig.reset(r)
	table.clear(r)
end
-- Track relative offsets, not world coordinates. A pilot at 200 stud/s must not
-- acquire a different camera distance simply because position damping lags behind.
function Rig.step(r, dt, q, top, class, racing, mode, comfort, intensity, aspect, limit)
	dt = math.clamp(dt, 0, 0.15)
	local state = Rig.state(q, class, racing)
	local d, f, h, look, blur, lines =
		Rig.targets(if racing then q.speed else 0, top, state, mode, comfort, if racing then intensity else 1)
	local shape = widths[class] or 3.75
	local function frameMin(fov)
		return 4.6 + shape / (math.tan(math.rad(fov / 2)) * math.max(0.36, aspect) * 0.88)
	end
	-- Preserve room for the widest rear wing on portrait displays.
	d = math.max(d, frameMin(f))
	if r.distance == nil then
		local idle, fov, height, look0 = Rig.targets(0, top, "Cruise", mode, comfort, 1)
		r.fov, r.height, r.look = fov, height, look0
		r.distance = math.max(idle, frameMin(fov))
		r.yaw = q.yaw
		r.pitch = q.pitch or 0
		r.blur, r.lines = 0, 0
	end
	local rate = if d > r.distance then 0.26 else 0.54
	r.distance = damp(r.distance, d, dt, rate)
	r.fov = damp(r.fov, f, dt, if f > r.fov then 0.26 else 0.54)
	r.height = damp(r.height, h, dt, rate)
	r.look = damp(r.look, look, dt, rate)
	r.blur = if not racing or intensity == 1 then 0 else damp(r.blur, blur, dt, rate)
	r.lines = if not racing or intensity == 1 then 0 else damp(r.lines, lines, dt, rate)
	local delta = q.yaw - r.yaw
	r.yaw += damp(0, math.atan2(math.sin(delta), math.cos(delta)), dt, 0.105)
	r.pitch = damp(r.pitch, math.clamp(q.pitch or 0, -0.3, 0.3), dt, 0.16)
	local dx, dz = math.cos(r.yaw), math.sin(r.yaw)
	-- Sweep from above the cabin. If pinned against a wall the camera stays above the hull.
	local pivot = q.y + 3.65
	local rise = r.height - 3.65 - r.distance * math.tan(r.pitch) * 0.70
	local clear = limit(q.x, pivot, q.z, -dx * r.distance, rise, -dz * r.distance)
	local safe = r.distance * sat(clear)
	r.arm = if not r.arm or safe < r.arm then safe else math.min(safe, damp(r.arm, r.distance, dt, 0.20))
	if clear >= 0.9999 and not r.blocked then
		r.arm = r.distance
	end
	r.blocked = clear < 0.9999 or r.arm < r.distance - 0.025
	local a = r.arm / r.distance
	r.x, r.y, r.z = q.x - dx * r.arm, pivot + rise * a, q.z - dz * r.arm
	local ahead = r.look * math.max(0.12, a)
	r.tx, r.ty, r.tz = q.x + dx * ahead, q.y + 0.65 * a + ahead * math.tan(r.pitch) * 0.55, q.z + dz * ahead
	r.state = state
	return r
end
return Rig
