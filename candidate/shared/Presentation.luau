-- Samples are labelled in the server clock domain, never arrival time.
local P = {}
function P.new()
	return { q = {}, epoch = nil, last = -math.huge }
end
function P.push(b, s)
	if b.epoch ~= s.epoch then
		table.clear(b.q)
		b.epoch = s.epoch
		b.last = -math.huge
	end
	local q = b.q
	if #q > 0 and s.stamp <= q[#q].stamp then
		return
	end
	q[#q + 1] = s
	if #q > 24 then
		table.remove(q, 1)
	end
end
function P.at(b, now)
	local q = b.q
	if #q == 0 then
		return
	end
	local t = math.max(b.last, now - 0.105)
	b.last = t
	while #q > 2 and q[2].stamp <= t do
		table.remove(q, 1)
	end
	local a = q[1]
	local c = q[2] or a
	local u = math.clamp((t - a.stamp) / math.max(0.00001, c.stamp - a.stamp), 0, 1)
	local ext = math.clamp(t - c.stamp, 0, 0.055)
	local r = {}
	for _, k in ipairs({ "x", "y", "z", "slip", "speed", "pitch", "roll" }) do
		r[k] = (a[k] or 0) + ((c[k] or 0) - (a[k] or 0)) * u
	end
	local dy = c.yaw - a.yaw
	r.yaw = a.yaw + math.atan2(math.sin(dy), math.cos(dy)) * u + (c.turn or 0) * ext
	r.x += (c.vx or 0) * ext
	r.y += (c.vy or 0) * ext
	r.z += (c.vz or 0) * ext
	return r
end
return P
