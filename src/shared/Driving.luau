--!strict
local M = {}
export type Input = { gas: boolean, brake: boolean, steer: number, drift: boolean, boost: boolean }
export type Policy = (number, number) -> number -- fresh acceleration at current speed and sim time; server-selected
function M.new(x: number, z: number, y: number, heading: number)
	return {
		x = x,
		z = z,
		y = y,
		yaw = heading,
		vx = 0,
		vz = 0,
		vy = 0,
		slip = 0,
		turn = 0,
		ground = true,
		drifting = false,
		dir = 0,
		slideTime = 0,
		charge = 0,
		boost = 0,
		kind = "None",
		window = 0,
		prevGas = false,
		prevBoost = false,
		prevDrift = false,
		collision = false,
		age = 0,
	}
end
export type State = typeof(M.new(0, 0, 0, 0))
function M.step(
	s: State,
	i: Input,
	c: { [string]: any },
	dt: number,
	groundAt: (number, number) -> number?,
	sweep: (number, number, number, number, number) -> (number, number, number, number, boolean),
	extra: Policy?
)
	local fx, fz = math.cos(s.yaw), math.sin(s.yaw)
	local f = s.vx * fx + s.vz * fz
	local l = -s.vx * fz + s.vz * fx
	local speed = math.sqrt(f * f + l * l)
	local steer = math.clamp(i.steer, -1, 1)
	if not s.drifting and i.drift and not s.prevDrift and math.abs(steer) > 0.2 and f >= c.entry and s.ground then
		s.drifting = true
		s.dir = math.sign(steer)
		s.slideTime = 0
	end
	if s.drifting then
		s.slideTime += dt
		if
			f < c.exit
			or not s.ground
			or (not i.drift and (s.dir * steer < -0.35 or (math.abs(steer) < 0.12 and math.abs(s.slip) < 0.13)))
		then
			s.drifting = false
			if s.slideTime >= 0.17 and f >= c.exit and s.ground then
				s.window = c.instantWindow
			end
		end
	end
	if i.boost and not s.prevBoost and s.charge >= 1 and s.boost <= 0 and s.ground then
		s.boost = c.boostTime
		s.kind = "Boost"
		s.charge = 0
	elseif i.gas and not s.prevGas and s.window > 0 and s.boost <= 0 and s.ground then
		s.boost = c.instantTime
		s.kind = "Instant"
		s.window = 0
	end
	local target = (if s.drifting then c.slideSteering else c.steering)
		* steer
		* math.clamp(f / 24, -1, 1)
		/ (1 + speed * 0.003)
	s.turn += (target - s.turn) * (1 - math.exp(-dt * (if s.drifting then 8 else 12)))
	s.yaw += s.turn * dt * (if s.ground then 1 else 0.14)
	local nx, nz = math.cos(s.yaw), math.sin(s.yaw)
	f = s.vx * nx + s.vz * nz
	l = -s.vx * nz + s.vz * nx
	local push = if i.brake
		then (if f > 1 then -c.brake else -c.acceleration * 0.48)
		elseif i.gas then c.acceleration
		else 0
	if s.boost > 0 and not i.brake then
		push += c.boostAccel
	end
	if extra and s.ground then
		push += math.clamp(extra(speed, s.age), 0, 30)
	end
	local h = groundAt(s.x, s.z)
	local ahead = groundAt(s.x + nx, s.z + nz)
	local slope = if s.ground and h and ahead then math.clamp(ahead - h, -0.5, 0.5) else 0
	local resist = (c.rolling + c.drag * f * f + (if s.drifting then math.min(12, math.abs(l) * 0.18) else 0))
	local drive = f + (push * (if s.ground then 1 else 0.08) - c.gravity * slope) * dt
	f = math.sign(drive) * math.max(0, math.abs(drive) - resist * dt)
	f = math.clamp(
		f,
		-c.reverse,
		if s.boost > 0 then c.boostTop else math.max(c.top, math.abs(s.vx * nx + s.vz * nz) - 24 * dt)
	)
	l *= math.exp(-dt * (if not s.ground then 0.05 elseif s.drifting then c.slideGrip else c.grip))
	s.vx = f * nx - l * nz
	s.vz = f * nz + l * nx
	local x, z, wx, wz, hit = sweep(s.x, s.z, s.vx * dt, s.vz * dt, c.radius)
	s.x = x
	s.z = z
	s.collision = hit
	if hit then
		local into = math.min(0, s.vx * wx + s.vz * wz)
		s.vx = (s.vx - 1.10 * into * wx) * 0.90
		s.vz = (s.vz - 1.10 * into * wz) * 0.90
		s.drifting = false
		s.window = 0
	end
	local surface = groundAt(x, z)
	local floor = if surface then surface + c.hover else -math.huge
	s.vy -= c.gravity * dt
	if s.y + s.vy * dt <= floor + 0.045 then
		s.vy = math.clamp((floor - s.y) / dt, -25, 29)
		s.y = floor
		s.ground = true
	else
		s.y += s.vy * dt
		s.ground = false
	end
	s.slip = math.atan2(l, math.max(1, math.abs(f)))
	if s.drifting and s.ground and not hit and f >= c.exit then
		s.charge =
			math.min(1, s.charge + c.chargeRate * math.max(0, math.abs(s.slip) - c.minSlip) * math.min(1, f / 60) * dt)
	end
	s.boost = math.max(0, s.boost - dt)
	if s.boost == 0 then
		s.kind = "None"
	end
	s.window = math.max(0, s.window - dt)
	s.age += dt
	s.prevGas = i.gas
	s.prevBoost = i.boost
	s.prevDrift = i.drift
end
return M
