-- Residual-time sweep shared by rails and solid pylons.
-- An incidence near 1 is head-on. A side scrape is never lethal, even at full power.
return function(s, c, dt, sweep, f)
	local nx, nz = math.cos(s.yaw), math.sin(s.yaw)
	local x, z = s.x, s.z
	local left = dt
	local hit = false
	table.clear(s.path)
	s.impact = 0
	s.fatal = false
	-- Consume only time actually travelled. Seam corrections are not scoreable motion.
	for _ = 1, c.wallSweeps do
		local dx, dz = s.vx * left, s.vz * left
		local ex, ez, wx, wz, touch, frac = sweep(x, z, dx, dz, c.radius)
		local fraction = if touch then math.clamp(frac or 0, 0, 1) else 1
		if touch or hit then
			table.insert(
				s.path,
				{ ax = x, az = z, bx = x + dx * fraction, bz = z + dz * fraction, dt = left * fraction }
			)
		end
		left *= 1 - fraction
		x, z = ex, ez
		if not touch then
			break
		end
		hit = true
		s.contactGrace = c.wallSteerGrace
		local normal = s.vx * wx + s.vz * wz
		if normal < 0 then
			local before = math.sqrt(s.vx * s.vx + s.vz * s.vz)
			local incidence = -normal / math.max(before, 1e-8)
			s.impact = math.max(s.impact, -normal)
			local heavy = math.clamp((incidence - 0.25) / 0.75, 0, 1) * math.clamp(-normal / 32, 0, 1)
			local tangentKeep = 1 - c.wallScrub * heavy * heavy
			local outward = -normal * c.wallRebound * heavy * heavy
			s.vx = (s.vx - normal * wx) * tangentKeep + outward * wx
			s.vz = (s.vz - normal * wz) * tangentKeep + outward * wz
			if s.age - s.wallStamp > 0.40 or -normal > s.wallPeak then
				s.wallAngle = math.deg(math.asin(math.clamp(incidence, 0, 1)))
				s.wallKeep = 100 * math.sqrt(s.vx * s.vx + s.vz * s.vz) / before
				s.wallPeak = -normal
			end
			s.wallStamp = s.age
			if s.shield <= 0 and before >= 105 and -normal >= 93 and incidence >= 0.75 then
				s.fatal = true
				break
			end
			-- Small passive yaw alignment when pushing along a rail. Never inject propulsion.
			local tx, tz = -wz, wx
			local parallel = s.vx * tx + s.vz * tz
			if math.abs(parallel) > 3 and nx * wx + nz * wz < 0 and f > 0 then
				local goal = math.atan2(tz * math.sign(parallel), tx * math.sign(parallel))
				local err = math.atan2(math.sin(goal - s.yaw), math.cos(goal - s.yaw))
				local rate = c.wallAlign
				s.yaw += math.clamp(err, -rate * dt, rate * dt)
				nx, nz = math.cos(s.yaw), math.sin(s.yaw)
			end
		end
		if left < 1e-10 then
			break
		end
	end
	if hit and left > 1e-10 then
		table.insert(s.path, { ax = x, az = z, bx = x, bz = z, dt = left })
	end
	s.x = x
	s.z = z
	s.collision = hit
	return hit
end
