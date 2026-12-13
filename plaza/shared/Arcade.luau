-- Directional traction, speed-shaped curvature, independent burst/heat. No track direction enters the controller.
return function(base, contact, terrain)
	local A = {}
	function A.new(x, z, y, heading)
		local s = base.new(x, z, y, heading)
		s.thrustActive = false -- Replicated with the body; presentation only.
		s.heat = 0
		s.cool = 0
		s.skill = 0
		s.skillCd = 0
		s.slide = 0
		s.bank = 0
		s.charge = 1
		s.skillHeld = false
		s.driftWork = 0
		return s
	end
	function A.step(s, i, c, dt, ground, sweep)
		local speed = math.sqrt(s.vx ^ 2 + s.vz ^ 2)
		local cs, sn = math.cos(s.yaw), math.sin(s.yaw)
		local fwd = s.vx * cs + s.vz * sn
		local steer = i.steer
		local active = i.drift and math.abs(steer) > 0.1 and fwd > 46 and s.ground
		s.slide += ((if active then 1 else 0) - s.slide) * (1 - math.exp(-dt * (if active then 8.5 else 14)))
		s.drifting = s.slide > 0.22
		if active then
			s.driftWork += dt * math.abs(steer)
		end
		s.skillCd = math.max(0, s.skillCd - dt)
		s.skill = math.max(0, s.skill - dt)
		s.cool = math.max(0, s.cool - dt)
		if i.skill and not s.skillHeld and s.skillCd == 0 and fwd > 34 then
			s.skill = if c.class == "Iris" then 0.65 else 1.65
			s.skillCd = 6.5
		end
		s.skillHeld = i.skill
		if i.boost and not s.prevBoost and s.charge >= 0.999 and fwd > 18 then
			s.boost = 0.92 * (c.boostTime / 1.55)
			s.kind = "Boost"
			s.charge = 0
		elseif s.prevDrift and not i.drift and s.driftWork > 0.65 and s.boost <= 0 and fwd > 50 then
			s.boost = 0.34
			s.kind = "Exit"
		end
		if not i.drift then
			s.driftWork = 0
		end
		local burn = i.burn and i.gas and fwd > 45 and s.cool <= 0 and s.ground
		if burn then
			s.heat = math.min(1, s.heat + dt * 0.33)
			if s.heat >= 1 then
				s.cool = 2.5
				burn = false
			end
		else
			s.heat = math.max(0, s.heat - dt * 0.235)
		end
		s.thrustActive = burn -- kind alone cannot distinguish overlapping pulse + thrust.
		local skill = s.skill > 0
		local target = c.top
		if s.boost > 0 then
			target += c.top * 0.233
		end
		if burn then
			target += c.top * 0.375
		end
		if skill and c.class == "Iris" then
			target += 65
		end
		if s.cool > 0 then
			target *= 0.74
		end
		local throttle = if i.brake
			then (if fwd > 0 then -c.brake else -c.acceleration * 0.62)
			elseif i.gas then c.acceleration
			else -math.sign(fwd) * 12
		if i.gas and not i.brake then
			throttle *= math.clamp((target - fwd) / 34, -1.5, 1)
			if burn or s.boost > 0 or (skill and c.class == "Iris") then
				throttle *= 2.15
			end
		end
		local gx, gz = terrain.grade(s.x, s.z)
		local axis = math.clamp(fwd / 21, -1, 1)
		if s.contactGrace > 0 and (i.gas or i.brake) and math.abs(fwd) < 21 then
			axis = if i.brake then -1 else 1
		end
		local turn = steer
			* c.steering
			* axis
			/ (1 + speed * 0.0037)
			* (1 + s.slide * 0.50)
			* (if skill and c.class == "Tern" then 1.42 else 1)
		-- Short taps should settle quickly, especially on direction changes.
		local neutral = math.abs(steer) < 0.05
		local counter = turn * s.turn < 0
		local response = c.response + (if neutral then 17 elseif counter then 15 else 7)
		s.turn += (turn - s.turn) * (1 - math.exp(-dt * response))
		s.yaw += s.turn * dt * (if s.ground then 1 else 0.3)
		cs, sn = math.cos(s.yaw), math.sin(s.yaw)
		local forward = s.vx * cs + s.vz * sn
		local lateral = -s.vx * sn + s.vz * cs
		local grip = c.grip * (1 - 0.73 * s.slide) * (if skill and c.class == "Sable" then 1.65 else 1)
		-- Hold some lateral momentum in a slide, then plant the hull on release.
		grip *= 1 + (if neutral or counter then 0.90 else 0.34) * (1 - s.slide)
		lateral *= math.exp(-grip * dt * (if s.ground then 1 else 0.12))
		forward = math.clamp(forward + (throttle - (gx * cs + gz * sn) * 19 - s.slide * 2) * dt, -32, c.top + 132)
		s.vx = forward * cs - lateral * sn
		s.vz = forward * sn + lateral * cs
		s.contactGrace = math.max(0, s.contactGrace - dt)
		local hit = contact(s, c, dt, sweep, forward)
		if hit and s.impact > c.wallBreakSpeed then
			s.driftWork = 0
		end
		local h = ground(s.x, s.z)
		local ax, az = terrain.grade(s.x, s.z)
		local vel = ax * s.vx + az * s.vz
		if h and ((s.ground and vel - s.vy >= -c.gravity * dt - 0.3) or s.y + s.vy * dt <= h + c.hover + 0.06) then
			s.y = h + c.hover
			s.vy = vel
			s.ground = true
		else
			s.vy -= c.gravity * dt
			s.y += s.vy * dt
			s.ground = false
		end
		s.slip = math.atan2(lateral, math.max(1, math.abs(forward)))
		s.bank += (-math.clamp(s.turn * speed / 650, -0.48, 0.48) * (if c.class == "Tern" then 1.3 else 0.8) - s.bank) * (1 - math.exp(
			-7 * dt
		))
		s.boost = math.max(0, s.boost - dt)
		if s.boost == 0 then
			s.kind = if burn then "Burn" elseif skill then "Ability" else "None"
		end
		if s.boost <= 0 and not hit and forward > 25 and s.ground then
			s.charge = math.min(1, s.charge + dt / 4.3 * (c.chargeRate / 0.96))
		end
		s.age += dt
		s.prevGas = i.gas
		s.prevDrift = i.drift
		s.prevBoost = i.boost
	end
	return A
end
