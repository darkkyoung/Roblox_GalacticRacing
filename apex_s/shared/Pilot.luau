-- A single 60 Hz step for the authoritative server, local prediction and driving tests.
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
		s.t, s.d, s.x, s.y, s.z = p.t, d, p.x - side * p.dz, p.y + tune.hover, p.z + side * p.dx
		s.yaw, s.pitch, s.bank = math.atan2(p.dz, p.dx), math.atan(p.slope), 0
		s.vx, s.vz, s.speed, s.slide, s.turn, s.boost, s.drift, s.contactGrace = 0, 0, 0, 0, 0, 0, 0, 0
		s.cool, s.skill, s.impact, s.wallStamp, s.wallPeak = 0, 0, 0, -1, 0
		s.collision = false
		s.kind = "None"
		s.resetCd = 2
		s.slip = 0
		s.bonus = false
	end
	function P.new(t, key, i)
		local s = { craft = key, charge = 0, path = {}, gate = 0, epoch = 0, age = 0 }
		spawn(t, s, -9 - math.floor((i - 1) / 2) * 16, if i % 2 == 0 then 9 else -9)
		s.resetCd = 0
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
	function P.step(t, s, mask)
		if s.finish then
			return
		end
		local c = configs[s.craft]
		local dt = P.dt
		local function on(bit)
			return bit32.band(mask, bit) ~= 0
		end
		local gas, brake = on(1), on(2)
		local steer = (if on(8) then 1 else 0) - (if on(4) then 1 else 0)
		s.age += dt
		s.resetCd = math.max(0, s.resetCd - dt)
		local sector = t.length / 24
		if on(64) and not s.wasReset and s.resetCd == 0 then
			spawn(t, s, if s.gate == 0 then -9 else s.gate * sector, 0)
			s.epoch += 1
			s.wasReset = true
			return
		end
		s.wasReset = on(64)
		local q = t.at(s.t)
		local sn, cs = math.sin(s.yaw), math.cos(s.yaw)
		local f = s.vx * cs + s.vz * sn
		local active = on(16) and steer ~= 0 and f > 47 and not brake
		s.slide += ((if active then 1 else 0) - s.slide) * (1 - math.exp(-dt * (if active then 9 else 14)))
		s.drifting = s.slide > 0.22
		if on(32) and not s.wasBoost and s.charge >= 0.99999 and f > 18 and not brake then
			s.boost = 1.85
			s.charge = 0
		end
		s.wasBoost = on(32)
		local axis = math.clamp(f / 21, -1, 1)
		if s.contactGrace > 0 and (gas or brake) and math.abs(f) < 21 then
			axis = if brake then -1 else 1
		end
		local turn = steer * c.steering * axis / (1 + s.speed * 0.0037) * (1 + 0.50 * s.slide)
		local counter = turn * s.turn < 0
		s.turn += (turn - s.turn) * (1 - math.exp(-dt * (if steer == 0 then 25 elseif counter then 23 else 15)))
		s.yaw += s.turn * dt
		sn, cs = math.sin(s.yaw), math.cos(s.yaw)
		f = s.vx * cs + s.vz * sn
		local lateral = -s.vx * sn + s.vz * cs
		local grip = c.grip * (1 - 0.73 * s.slide) * (1 + (if steer == 0 or counter then 0.9 else 0.34) * (1 - s.slide))
		lateral *= math.exp(-grip * dt)
		local target = if s.boost > 0 then c.top * 1.34 else c.top
		local throttle = if brake
			then (if f > 0 then -c.brake else -c.acceleration * 0.62)
			elseif gas then c.acceleration * math.clamp((target - f) / 34, -1.5, 1) * (if s.boost > 0
				then 2.15
				else 1)
			else -math.sign(f) * math.min(12, math.abs(f) / dt)
		f = math.clamp(f + dt * (throttle - 19 * q.slope * (q.dx * cs + q.dz * sn) - s.slide * 2), -32, c.top * 1.4)
		s.vx, s.vz = f * cs - lateral * sn, f * sn + lateral * cs

		local function sweep(x, z, dx, dz)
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
		s.contactGrace = math.max(0, s.contactGrace - dt)
		local hit = contact(s, c, dt, sweep, f)
		local p = t.project(s.t, s.x, s.z)
		local d = t.dist(p.t)
		local advancing = d > s.d
		s.slip = math.atan2(lateral, math.max(1, math.abs(f)))
		s.bank += (-math.clamp(s.turn * s.speed / 600 + s.slide * steer * 0.10, -0.52, 0.52) - s.bank) * (1 - math.exp(
			-7 * dt
		))
		s.pitch = math.atan(p.slope * (p.dx * cs + p.dz * sn))
		s.y = p.y + c.hover
		s.speed = math.sqrt(s.vx * s.vx + s.vz * s.vz)
		-- Repeating a sector in reverse, swinging on a straight and scraping give no bonus.
		local valid = gas and not brake and advancing and not hit and f > 25 and s.contactGrace <= 0 and s.boost <= 0
		local bend = valid
			and active
			and p.curve * steer > 0.00115
			and math.abs(s.slip) > 0.079
			and s.turn * steer > 0.42
		s.drift = if bend then s.drift + dt else 0
		s.bonus = s.drift >= 0.10
		if valid then
			s.charge = math.min(1, s.charge + dt * (if s.bonus then 0.12 else 0.04))
		end
		s.boost = math.max(0, s.boost - dt)
		s.kind = if s.boost > 0 then "Boost" else "None"
		if advancing and d >= (s.gate + 1) * sector and s.d < (s.gate + 1) * sector then
			s.gate += 1
			if s.gate == 24 * t.laps then
				s.finish = s.age - dt * (d - t.laps * t.length) / (d - s.d)
			end
		end
		s.d, s.t = d, p.t
	end
	-- Resolve hull contact in the tangent plane. Never switch road sheets or award progress.
	function P.bump(t, a, b)
		if a.finish or b.finish or math.abs(a.y - b.y) > 5 then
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
