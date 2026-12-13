-- Compute wakes simultaneously before advancing any pilot. Rank is never a factor.
local function eligible(s)
	return not s.finish and s.wreck <= 0 and s.shield <= 0 and s.stall <= 0 and not s.air and s.speed >= 78
end
return function(t, roster, dt)
	for _, row in ipairs(roster) do
		local p = row.s
		if not eligible(p) or bit32.band(row.keys, 3) ~= 1 or row.stamp >= 0.45 then
			p.draft = 0
			continue
		end
		local hx, hz = math.cos(p.yaw), math.sin(p.yaw)
		local wake = false
		for _, other in ipairs(roster) do
			local a = other.s
			-- Unwrap at the start line. Exclude other road sheets at flyovers.
			local ds = (a.d - p.d) % t.length
			if a == p or ds < 9 or ds > 70 or not eligible(a) or math.cos(p.yaw - a.yaw) < 0.964 then
				continue
			end
			local x, z = a.x - p.x, a.z - p.z
			local ahead = x * hx + z * hz
			if
				ahead < 8
				or ahead > 72
				or math.abs(hx * z - hz * x) > 4 + 0.045 * ahead
				or math.abs(p.y - a.y) > 6 + 0.38 * ds
			then
				continue
			end
			local f = t.at(a.t)
			if a.vx * f.dx + a.vz * f.dz > 64 and hx * f.dx + hz * f.dz > 0.90 then
				wake = true
				break
			end
		end
		p.draft = math.clamp((p.draft or 0) + dt * (if wake then 1.6 else -3.5), 0, 1)
	end
end
