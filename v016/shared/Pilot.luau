-- Authoritative and predicted 60 Hz hover simulation. Coordinates are studs, seconds and radians.
return function(tune, contact)
	local P = { dt = 1 / 60 }
	P.stats = {
		Sable = { 170, 86, 1.78, 9 },
		Iris = { 176, 82, 1.74, 8.7 },
		Tern = { 166, 90, 1.92, 9.3 },
		Manta = { 164, 94, 1.95, 9.6 },
		Vector = { 178, 80, 1.70, 8.5 },
		Anvil = { 168, 91, 1.81, 10 },
	}
	local configs = {}
	for key, v in pairs(P.stats) do
		local c = table.clone(tune)
		c.top, c.acceleration, c.steering, c.grip = table.unpack(v)
		c.radius = 3.5
		configs[key] = c
	end
	P.config = configs
	local function spawn(t, s, d, side)
		local p = t.sample(d)
		s.t, s.d, s.x, s.y, s.z = p.t, d, p.x - side * p.dz, t.height(d, side) + tune.hover, p.z + side * p.dx
		s.yaw, s.pitch, s.bank = math.atan2(p.dz, p.dx), math.atan(p.slope), math.atan(t.bank(d))
		s.vx, s.vz, s.speed, s.turn, s.boost, s.contactGrace = 0, 0, 0, 0, 0, 0
		s.cool, s.skill = 0, 0
		s.impact, s.wallStamp, s.wallPeak, s.slip = 0, -1, 0, 0
		s.collision, s.fatal = false, false
		s.wreck, s.shield, s.draft, s.flash, s.land = 0, 0, 0, 0, 0
		s.air, s.shortcut = false, false
		s.flight, s.vy, s.lip, s.jump = 0, 0, 0, 0
		s.kind = "None"
		s.drift, s.earned, s.skid, s.bridge, s.routeTime = 0, 0, 0, false, 0
		s.surface, s.traction, s.motor, s.roll = table.unpack(t.surface(d))
		s.displayCut = 0
		s.padTail = 0
		s.resetCd = 2
	end
	function P.new(t, key, i)
		local s = { craft = key, charge = 0, path = {}, gate = 0, epoch = 0, age = 0, stall = 0, safe = -9, high = -9 }
		spawn(t, s, -9 - math.floor((i - 1) / 2) * 16, if i % 2 == 0 then 9 else -9)
		s.resetCd, s.safe, s.high = 0, s.d, s.d
		return s
	end
	function P.copy(s)
		local a = table.clone(s)
		a.path = {}
		return a
	end
	function P.pack(s)
		local a = table.clone(s)
		a.path = nil
		return a
	end

	local function recover(t, s, automatic)
		spawn(t, s, s.safe, 0)
		s.epoch += 1
		if automatic then
			s.shield = 1.5
			s.speed = 48
			s.vx, s.vz = math.cos(s.yaw) * 48, math.sin(s.yaw) * 48
		end
	end

	local function wreck(s)
		if s.bridge then
			-- A failed crossing cannot leave unearned sectors on the scoreboard.
			s.d, s.gate, s.high = s.lip, s.takeGate, s.takeHigh
			s.t = s.takeT
		end
		s.wreck = 2
		s.bridge, s.drift, s.earned, s.skid = false, 0, 0, 0
		s.vx, s.vz, s.vy, s.speed, s.boost, s.turn, s.draft = 0, 0, 0, 0, 0, 0, 0
		s.kind, s.air, s.shortcut = "None", false, false
	end

	local function activate(s, c, duration)
		s.padTail = math.max(s.padTail, duration)
		if s.boost <= 0 or s.kind == "Pad" then
			s.boost, s.kind = math.max(s.boost, duration), "Pad"
		end
		local cs, sn = math.cos(s.yaw), math.sin(s.yaw)
		local impulse = math.max(0, c.top * 1.13 - (s.vx * cs + s.vz * sn))
		s.vx += impulse * cs
		s.vz += impulse * sn
	end

	-- Route distance is unwrapped but each zone is defined on a single lap.
	local function distance(a, b, length)
		return (a - b + length * 0.5) % length - length * 0.5
	end
	local function awardPad(t, s, c, d, side)
		for _, pad in ipairs(t.pads) do
			local delta = distance(d, pad.d, t.length)
			local center = d - delta
			if
				math.abs(delta) <= pad.length * 0.5
				and center > (s.padMark or -1) + 0.01
				and math.abs(side - pad.side) <= pad.width * 0.5
				and (not pad.exit or (s.rewardMark and math.abs(s.rewardMark - (center - pad.d + pad.exit)) < 0.01))
			then
				s.padMark = center
				if pad.kind == "Speed" then
					activate(s, c, 1)
				else
					s.charge = math.min(1, s.charge + 0.4)
					s.flash = 0.65
				end
				break
			end
		end
	end

	-- Cache vertical and horizontal bounds once per circuit, not per physics step.
	local cylinders = setmetatable({}, { __mode = "k" })
	local function posts(t)
		local list = cylinders[t]
		if not list then
			list = {}
			for _, b in ipairs(t.posts) do
				local p = t.sample(b.d)
				local y = t.height(b.d, b.side)
				table.insert(list, {
					x = p.x - b.side * p.dz,
					z = p.z + b.side * p.dx,
					base = y,
					top = y + b.height,
					r = b.radius,
					d = b.d,
				})
			end
			cylinders[t] = list
		end
		return list
	end

	-- First intersection between a finite displacement and a radius-expanded post.
	local function pillar(b, r, x, z, dx, dz)
		local a, c = x - b.x, z - b.z
		local rr = b.r + r
		local v = a * dx + c * dz
		local len = dx * dx + dz * dz
		local sep = a * a + c * c - rr * rr
		if sep >= 0 and (v >= 0 or len == 0 or v * v < len * sep) then
			return nil
		end
		local alpha = if sep <= 0 then 0 else sep / (-v + math.sqrt(math.max(0, v * v - len * sep)))
		if alpha > 1 then
			return nil
		end
		a, c = a + dx * alpha, c + dz * alpha
		local normal = math.sqrt(a * a + c * c)
		if normal < 1e-6 then
			a, c = 1, 0
		else
			a, c = a / normal, c / normal
		end
		return b.x + (rr + 0.005) * a, b.z + (rr + 0.005) * c, a, c, true, alpha
	end
	local function wall(t, s, c, x, z, dx, dz)
		local b = t.project(s.t, x + dx, z + dz)
		local bw = t.half(t.dist(b.t)) - c.radius
		if math.abs(b.side) <= bw then
			return x + dx, z + dz, 0, 0, false, 1
		end
		local sign = math.sign(b.side)
		local a = t.project(s.t, x, z)
		local before = t.half(t.dist(a.t)) - c.radius - sign * a.side
		local alpha = math.clamp(before / math.max(1e-9, before + sign * b.side - bw), 0, 1)
		local p = t.project(s.t, x + dx * alpha, z + dz * alpha)
		local half, grade = t.half(t.dist(p.t))
		local w = half - c.radius
		local bank = grade / math.max(0.1, 1 - sign * w * p.curve)
		local scale = math.sqrt(1 + bank * bank)
		local wx, wz = (sign * p.dz + bank * p.dx) / scale, (-sign * p.dx + bank * p.dz) / scale
		return p.x - sign * p.dz * (w - 0.005), p.z + sign * p.dx * (w - 0.005), wx, wz, true, alpha
	end

	local function safeGate(t, d)
		-- Recover on intact center pavement, clear of the jump itself and its landing.
		for _, o in ipairs(t.movers) do
			if math.abs(distance(d, o.d, t.length)) < 26 then
				return false
			end
		end
		for _, j in ipairs(t.jumps) do
			local u = distance(d, j.d, t.length)
			if u >= -j.ramp - 12 and u <= j.length + 15 then
				return false
			end
		end
		for _, b in ipairs(t.posts) do
			if math.abs(distance(d, b.d, t.length)) < b.radius + 15 and math.abs(b.side) < b.radius + 6 then
				return false
			end
		end
		return true
	end

	-- Launch is a physical choice of lane. Flight is a gravity arc with limited steering.
	-- Use the predicted height of the far deck to set takeoff pitch on graded circuits.
	local duration, gravity = 0.8, 150
	local function lift(t, s, j, index, p, d, speed)
		s.jump, s.lip = index, d - distance(d, j.d, t.length)
		s.air, s.shortcut = true, j.shortcut
		s.drift, s.skid = 0, 0
		if
			j.shortcut
			and s.kind == "Boost"
			and s.boost > 0
			and speed >= 204
			and math.abs(p.side - j.side) <= 7.3
			and s.lip > (s.rewardMark or -1) + 0.01
		then
			s.bridge = true
			s.takeT, s.takeGate, s.takeHigh = p.t, s.gate, math.max(s.high, d)
			s.side = p.side - j.side
			s.cross = math.clamp(s.vz * p.dx - s.vx * p.dz, -20, 20)
			s.offset = math.max(d - s.lip, 0)
			s.flight = 0
			s.vy = 115
			s.turn, s.slip = 0, 0
			return
		end
		if not j.shortcut and speed < 96 then
			local add = 96 - speed
			s.vx += add * p.dx
			s.vz += add * p.dz
			speed = 96
		end
		s.flight = math.max(0, (d - s.lip) / math.max(1, speed))
		-- Only a live propulsion burn engages the full lift on an amber ramp.
		-- Even a rear collision cannot propel an unpowered craft across the break.
		local hang = if j.shortcut then math.min(duration, 134 / math.max(speed, 1)) else duration
		local fromY = t.height(j.d, p.side) + tune.hover
		local toY = t.base(s.lip + speed * hang, p.side) + tune.hover
		local launchV = (toY - fromY) / hang + gravity * hang * 0.5
		s.vy = launchV - gravity * s.flight
		s.y = fromY + (launchV + s.vy) * 0.5 * s.flight
	end
	local function flight(t, s, c, p, d, dt)
		local j = t.jumps[s.jump]
		local baseY = t.base(d, p.side) + tune.hover
		s.flight += dt
		s.y += dt * (s.vy - gravity * dt * 0.5)
		s.vy -= gravity * dt
		local cleared = d >= s.lip + j.length
		if not cleared and (d < s.lip or math.abs(p.side - j.side) > j.width * 0.5) then
			wreck(s)
			return
		end
		if s.vy < 0 and s.y <= baseY then
			if not cleared then
				-- Missing the far lip is a fall, even if the next tick reaches it.
				wreck(s)
				return
			end
			if j.shortcut then
				wreck(s)
				return
			end
			s.air, s.shortcut, s.land, s.vy = false, false, 0.32, 0
			s.y = t.height(d, p.side) + tune.hover
		end
	end
	local function ground(t, s, p, d)
		s.y = t.height(d, p.side) + tune.hover
		for index, j in ipairs(t.jumps) do
			local u = distance(d, j.d, t.length)
			if u >= 0 and u < j.length and math.abs(p.side - j.side) <= j.width * 0.5 then
				local speed = p.dx * s.vx + p.dz * s.vz
				if d > s.d and d - s.d > u and speed > 0 then
					lift(t, s, j, index, p, d, speed)
				else
					-- Lateral entry or reverse entry into open space has no takeoff impulse.
					wreck(s)
				end
				return
			end
		end
	end

	local function decay(value, dt)
		return if value < dt + 1e-7 then 0 else value - dt
	end
	-- Magnetic jump stream. Forward speed and lateral motion remain controllable.
	-- Simulate one tick of travel, with no direct jump to a gate or the landing.
	local function fly(t, s, c, steer, gas, brake, dt)
		local b = t.branch
		local u = s.offset / b.span
		local approach = math.clamp((u - 0.74) / 0.26, 0, 1)
		local speed = if brake then 142 elseif gas then 306 else 236
		local target = speed + (186 - speed) * approach
		s.speed += (target - s.speed) * (1 - math.exp(-dt * 6))
		s.offset = math.min(b.span, s.offset + s.speed * dt)
		s.flight += dt
		s.cross += (steer * 35 - s.cross) * (1 - math.exp(-dt * 7))
		s.side += s.cross * dt
		if math.abs(s.side) > b.limit or (s.offset >= b.span and math.abs(s.side) > 9) then
			wreck(s)
			return
		end
		local p = b.point(s.offset)
		local f = s.offset / b.span
		local d = s.lip + f * (b.to - b.from)
		local sector = t.length / 24
		local gate = (s.gate + 1) * sector
		if d >= gate and s.d < gate then
			s.gate += 1
		end
		s.t, s.d, s.high = t.sample(d).t, d, math.max(d, s.high)
		s.x, s.z = p.x - p.dz * s.side, p.z + p.dx * s.side
		s.y = p.y + tune.hover
		s.yaw = math.atan2(p.dz, p.dx) + math.atan2(s.cross, s.speed)
		local along = s.speed / math.sqrt(1 + p.slope * p.slope)
		s.vx, s.vz, s.vy = along * p.dx - s.cross * p.dz, along * p.dz + s.cross * p.dx, p.slope * along
		s.pitch += (math.atan(p.slope) - s.pitch) * (1 - math.exp(-dt * 10))
		s.bank += (-steer * 0.31 - s.bank) * (1 - math.exp(-dt * 8))
		s.kind, s.boost = "Pad", 0.3
		if s.offset >= b.span then
			s.air, s.shortcut, s.bridge = false, false, false
			s.y, s.vy, s.land = t.height(d, s.side) + tune.hover, 0, 0.32
			s.rewardMark, s.displayCut, s.routeTime = s.lip, 1.15, s.flight
			s.safe = d
			s.pitch = math.atan(t.sample(d).slope)
			s.charge = math.min(1, s.charge + 0.22)
			activate(s, c, 0.72)
		end
	end
	function P.step(t, s, mask)
		if s.finish then
			return
		end
		local c, dt = configs[s.craft], P.dt
		local function on(bit)
			return bit32.band(mask, bit) ~= 0
		end
		local gas, brake = on(1), on(2)
		local steer = (if on(8) then 1 else 0) - (if on(4) then 1 else 0)
		local reset, fire = on(64) and not s.wasReset, on(32) and not s.wasBoost
		s.wasReset, s.wasBoost = on(64), on(32)
		s.age += dt
		s.displayCut = decay(s.displayCut, dt)
		s.earned = 0
		s.flash, s.land = decay(s.flash, dt), decay(s.land, dt)
		s.resetCd = decay(s.resetCd, dt)
		if s.wreck > 0 then
			s.collision, s.impact = false, 0
			s.wreck = decay(s.wreck, dt)
			if s.wreck == 0 then
				recover(t, s, true)
			end
			return
		end
		if s.stall > 0 then
			s.stall = decay(s.stall, dt)
			return
		end
		if reset and s.resetCd == 0 and not s.air then
			recover(t, s, false)
			return
		end
		if s.bridge then
			fly(t, s, c, steer, gas, brake, dt)
			return
		end
		local surface = t.surface(s.d)
		s.surface = surface[1]
		local blend = 1 - math.exp(-dt * 9)
		s.traction += (surface[2] - s.traction) * blend
		s.motor += (surface[3] - s.motor) * blend
		s.roll += (surface[4] - s.roll) * blend
		local q = t.at(s.t)
		local sn, cs = math.sin(s.yaw), math.cos(s.yaw)
		local f = s.vx * cs + s.vz * sn
		s.boost = decay(s.boost, dt)
		s.padTail = decay(s.padTail, dt)
		if s.boost == 0 then
			s.boost = s.padTail
			s.kind = if s.boost > 0 then "Pad" else "None"
		end
		if fire and s.charge >= 0.99999 and f > 18 and not brake and not s.air and s.kind ~= "Boost" then
			s.boost, s.kind, s.charge = 2.5, "Boost", 0
		end
		local axis = math.clamp(f / 21, -1, 1)
		if s.contactGrace > 0 and (gas or brake) and math.abs(f) < 21 then
			axis = if brake then -1 else 1
		end
		-- Steering authority rises before lateral grip eases. Short taps dodge;
		-- releasing or counter-steering catches the tail without a snap.
		local slide = on(16) and steer ~= 0 and not brake and not s.air and f > 56 and s.contactGrace <= 0
		s.drift += ((if slide then 1 else 0) - s.drift) * (1 - math.exp(-dt * (if slide then 24 else 15)))
		if s.drift < 0.002 then
			s.drift = 0
		end
		local turn = steer
			* (1 + 1.16 * s.drift)
			* c.steering
			* axis
			/ (1 + s.speed * 0.0037)
			* (if s.air then 0.55 else 1)
		local counter = turn * s.turn < 0
		s.turn += (turn - s.turn) * (1 - math.exp(
			-dt * (if steer == 0 then 25 elseif counter then 30 else 15 + 19 * s.drift)
		))
		s.yaw += s.turn * dt
		sn, cs = math.sin(s.yaw), math.cos(s.yaw)
		f = s.vx * cs + s.vz * sn
		local lateral = -s.vx * sn + s.vz * cs
		local grip = c.grip * (if steer == 0 or counter then 1.9 else 1.34)
		grip *= s.traction * (if slide and not counter
			then 1 - 0.32 * s.drift
			elseif s.drift > 0 then 1 + 0.65 * s.drift
			else 1)
		lateral *= math.exp(-grip * dt * (if s.air then 0.62 else 1))
		local ratio = if s.kind == "Boost"
			then 1.6
			elseif s.kind == "Pad" then 1.4
			elseif s.boost > 0 then 1.36
			else s.roll + s.draft * 0.06
		local target = c.top * ratio
		local throttle = if brake
			then (if f > 0 then -c.brake * 1.7 else -c.acceleration * 0.62)
			elseif gas then c.acceleration * math.clamp((target - f) / 34, -1.5, 1) * (if s.boost > 0
				then 2.4
				else 1)
			else -math.sign(f) * math.min(12, math.abs(f) / dt)
		if not s.air then
			f = math.clamp(
				f
					+ dt
						* (throttle * (if s.boost > 0 then 1 else s.motor) - s.drift * 17 - 19 * q.slope * (q.dx * cs + q.dz * sn)),
				-32,
				c.top * 1.64
			)
		end
		s.vx, s.vz = f * cs - lateral * sn, f * sn + lateral * cs
		local list = posts(t)
		local function sweep(x, z, dx, dz)
			local ex, ez, nx, nz, hit, alpha = wall(t, s, c, x, z, dx, dz)
			for _, b in ipairs(list) do
				if
					math.abs(x - b.x) < b.r + 11
					and math.abs(z - b.z) < b.r + 11
					and s.y >= b.base - 1
					and s.y <= b.top + 1
					and math.abs(distance(s.d, b.d, t.length)) < b.r + 38
				then
					local px, pz, wx, wz, touch, frac = pillar(b, c.radius, x, z, dx, dz)
					if touch and frac <= alpha then
						ex, ez, nx, nz, hit, alpha = px, pz, wx, wz, true, frac
					end
				end
			end
			-- Sweep against the moving centre in relative coordinates. Respect
			-- the remaining fraction when the same tick also grazes a wall.
			local elapsed = 0
			for _, seg in ipairs(s.path) do
				elapsed += seg.dt
			end
			for _, o in ipairs(t.movers) do
				if math.abs(distance(s.d, o.d, t.length)) > 35 then
					continue
				end
				local side = t.slide(o, s.age - dt + elapsed)
				local shift = t.slide(o, s.age) - side
				local m = o.p
				local base = m.y + o.grade * side
				if s.y < base - 1 or s.y > base + o.height + 1 then
					continue
				end
				local hull = { x = m.x - m.dz * side, z = m.z + m.dx * side, r = o.radius }
				local ux, uz = -m.dz * shift, m.dx * shift
				local px, pz, wx, wz, touch, frac = pillar(hull, c.radius, x, z, dx - ux, dz - uz)
				if touch and frac <= alpha then
					ex, ez, nx, nz, hit, alpha = px + ux * frac, pz + uz * frac, wx, wz, true, frac
				end
			end
			return ex, ez, nx, nz, hit, alpha
		end
		s.contactGrace = decay(s.contactGrace, dt)
		local hit = contact(s, c, dt, sweep, f)
		s.shield = decay(s.shield, dt)
		if s.fatal then
			wreck(s)
			return
		end
		local p = t.project(s.t, s.x, s.z)
		local d: number = t.dist(p.t)
		local advancing = d > s.d
		local newGround = d > s.high and advancing
		local previouslyAir = s.air
		if s.air then
			flight(t, s, c, p, d, dt)
		else
			ground(t, s, p, d)
		end
		if s.wreck > 0 then
			return
		end
		local valid = newGround
			and not brake
			and not hit
			and f > 25
			and s.contactGrace <= 0
			and not s.air
			and not previouslyAir
		s.skid = if slide and valid and math.abs(lateral) > 5 then s.drift else 0
		if valid then
			if gas and s.boost == 0 then
				local base = math.min(1, s.charge + dt * 0.07)
				local gain = 0.18 * s.skid * math.clamp((math.abs(lateral) - 5) / 14, 0, 1)
				s.charge = math.min(1, base + dt * gain)
				s.earned = s.charge - base
			end
			awardPad(t, s, c, d, p.side)
		end
		if newGround then
			s.high = d
		end
		s.slip = math.atan2(lateral, math.max(1, math.abs(f)))
		s.speed = math.sqrt(s.vx * s.vx + s.vz * s.vz)
		local along, across = p.dx * cs + p.dz * sn, p.dx * sn - p.dz * cs
		local grade = t.bank(d)
		local bank = if s.air then 0 else math.atan(grade * along - p.slope * across)
		s.bank += (bank - math.clamp(s.turn * s.speed / 760, -0.34, 0.34) - s.bank) * (1 - math.exp(-7 * dt))
		local pitch = if s.air
			then math.atan2(s.vy, math.max(1, s.speed))
			else math.atan(p.slope * along + grade * across)
		if not s.air then
			for _, j in ipairs(t.jumps) do
				local delta = distance(d, j.d, t.length)
				if delta >= -j.ramp and delta <= 0 and math.abs(p.side - j.side) <= j.width * 0.5 then
					pitch += math.atan(j.rise / j.ramp) * along
				end
			end
		end
		s.pitch += (pitch - s.pitch) * (1 - math.exp(-19 * dt))
		local sector = t.length / 24
		local nextGate = (s.gate + 1) * sector
		if advancing and d >= nextGate and s.d < nextGate then
			s.gate += 1
			if not s.air and safeGate(t, nextGate) then
				s.safe = nextGate
			end
			if s.gate % 24 == 0 then
				local crossed = s.age - dt * (d - nextGate) / (d - s.d)
				local lap = crossed - (s.lapStart or 0)
				if not s.best or lap < s.best then
					s.best = lap
				end
				s.lapStart = crossed
				if s.gate == 24 * t.laps then
					s.finish = crossed
				end
			end
		end
		s.d, s.t = d, p.t
	end
	-- Resolve hull contact in the tangent plane. Never switch road sheets or award progress.
	function P.bump(t, a, b)
		-- Do not allow a perfect launch to catapult a stalled pilot in front.
		if a.bridge or b.bridge or a.age < 1.65 or b.age < 1.65 then
			return
		end
		if
			a.finish
			or b.finish
			or a.wreck > 0
			or b.wreck > 0
			or a.shield > 0
			or b.shield > 0
			or a.stall > 0
			or b.stall > 0
			or math.abs(a.y - b.y) > 5
		then
			return
		end
		local x, z = b.x - a.x, b.z - a.z
		local r = math.sqrt(x * x + z * z)
		if r >= 7 then
			return
		end
		if r < 0.00001 then
			x, z = 1, 0
		else
			x, z = x / r, z / r
		end
		local closing = (a.vx - b.vx) * x + (a.vz - b.vz) * z
		-- Clamp the accumulated separation when a packed grid concertinas.
		local impulse = math.max(0, closing * 0.57 + math.min(4, (7 - r) * 1.2))
		a.vx -= x * impulse
		a.vz -= z * impulse
		b.vx += x * impulse
		b.vz += z * impulse
	end
	return P
end
