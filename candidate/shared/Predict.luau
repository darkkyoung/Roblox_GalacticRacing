-- Local visual prediction only. Each sample restarts from the authoritative body.
-- Replay a short, time-stamped input history; bounded decaying correction is display-only.
local P = {}
function P.new()
	return { keys = {}, off = { 0, 0, 0 }, epoch = -1 }
end
function P.key(p, time, mask)
	table.insert(p.keys, { time, mask })
	if #p.keys > 64 then
		table.remove(p.keys, 1)
	end
end
function P.pose(p, now, step)
	if not p.base then
		return
	end
	local s = table.clone(p.base)
	s.path = {}
	local elapsed = math.clamp(now - p.stamp, 0, 0.16)
	if p.active then
		local n = math.floor(elapsed * 60)
		local prev
		for k = 1, n + 1 do
			local m = p.mask or 0
			local t = p.stamp + (k - 1) / 60
			for _, v in ipairs(p.keys) do
				if v[1] <= t then
					m = v[2]
				end
			end
			if k == n + 1 then
				prev = { s.x, s.y, s.z, s.yaw, s.slip }
			end
			step(s, m)
		end
		local u = elapsed * 60 - n
		s.x = prev[1] + (s.x - prev[1]) * u
		s.y = prev[2] + (s.y - prev[2]) * u
		s.z = prev[3] + (s.z - prev[3]) * u
		s.yaw = prev[4] + (s.yaw - prev[4]) * u
		s.slip = prev[5] + (s.slip - prev[5]) * u
	end
	local decay = math.exp(-18 * math.max(0, now - p.arrival))
	s.x += p.off[1] * decay
	s.y += p.off[2] * decay
	s.z += p.off[3] * decay
	return s
end
function P.accept(p, body, s, now, mask, step)
	if p.epoch == s.epoch and p.stamp and s.stamp <= p.stamp then
		return
	end
	local old = p.epoch == s.epoch and P.pose(p, now, step)
	p.base = body
	p.mask = mask
	p.stamp = s.stamp
	p.arrival = now
	p.epoch = s.epoch
	p.active = s.phase == "Racing"
	p.off = { 0, 0, 0 }
	if old then
		local cur = P.pose(p, now, step)
		local dx, dy, dz = old.x - cur.x, old.y - cur.y, old.z - cur.z
		local d = math.sqrt(dx ^ 2 + dy ^ 2 + dz ^ 2)
		p.error = d
		if d < 12 then
			local n = math.min(1, 2.5 / math.max(0.001, d))
			p.off = { dx * n, dy * n, dz * n }
		end
	end
end
return P
