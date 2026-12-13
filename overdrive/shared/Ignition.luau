-- Server and cockpit use the same integer integrator. One unit is 1/3 percent.
-- The last 20% revs more slowly, giving 16 ticks to hit the green band at 60 Hz.
local M = {}
function M.rev(s, mask)
	local gas = bit32.band(mask, 3) == 1
	local n = s.rev or 0
	if gas then
		n = math.min(360, n + (if n < 240 then 8 else 2))
	else
		n = math.max(0, n - 4)
	end
	s.rev = n
	s.power = n / 3
	s.overload = s.overload or n > 300
end

function M.release(s)
	if s.start then
		return
	end
	local n = s.rev or 0
	if s.overload or n > 300 then
		s.start = "Bad"
		s.stall = 0.85
		return
	end
	local impulse
	if n >= 270 then
		s.start = "Perfect"
		s.boost = 1.65
		impulse = 140
	elseif n >= 195 then
		s.start = "Good"
		s.boost = 0.90
		impulse = 74
	else
		s.start = "Weak"
		impulse = 0
	end
	if impulse > 0 then
		s.kind = "Launch"
		s.speed = impulse
		s.vx, s.vz = math.cos(s.yaw) * impulse, math.sin(s.yaw) * impulse
	end
end
return M
