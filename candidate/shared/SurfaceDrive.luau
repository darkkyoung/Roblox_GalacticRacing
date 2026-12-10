-- Analytical surface contact. Use slope times horizontal velocity for supported
-- vertical motion. A crest that would need more downward acceleration than gravity releases the chassis.
return function(D, T)
	local W = { new = D.new }
	function W.step(s, i, c, dt, ground, sweep, policy)
		local supported = s.ground
		local x, z = s.x, s.z
		local gx, gz = T.grade(x, z)
		local vx, vz = s.vx, s.vz
		local vy = gx * vx + gz * vz
		local nx, nz = T.grade(x + vx * dt, z + vz * dt)
		local crest = ((nx - gx) * vx + (nz - gz) * vz) / dt
		if supported then
			s.vy = vy
			if crest < -c.gravity then
				s.ground = false
			end
		end
		D.step(s, i, c, dt, ground, sweep, policy)
		local floor = ground(s.x, s.z)
		if floor and (s.ground or (supported and crest >= -c.gravity and math.abs(s.y - floor - c.hover) < 0.45)) then
			local ax, az = T.grade(s.x, s.z)
			s.ground = true
			s.y = floor + c.hover
			s.vy = ax * s.vx + az * s.vz
		end
	end
	return W
end
