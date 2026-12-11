--!strict
local Race = {}
export type Gate = { x: number, z: number, dx: number, dz: number, y: number, w: number, s: number }
function Race.new(gates: { Gate }, start: Gate, laps: number, mode: string, delay: number, timeout: number)
	assert(#gates > 0 and laps >= 1 and (mode == "Circuit" or mode == "Segment"))
	return {
		phase = "Idle",
		next = 1,
		passed = 0,
		lap = 1,
		laps = if mode == "Segment" then 1 else laps,
		gates = gates,
		mode = mode,
		anchor = start,
		start = start,
		clock = 0,
		wait = delay,
		delay = delay,
		timeout = timeout,
		finish = -1,
		rank = 1,
	}
end
type Run = typeof(Race.new({} :: { Gate }, {} :: Gate, 1, "Circuit", 3, 200))
function Race.begin(r: Run)
	r.phase = "Countdown"
	r.next = 1
	r.passed = 0
	r.lap = 1
	r.anchor = r.start
	r.clock = 0
	r.wait = r.delay
	r.finish = -1
end
function Race.count(r: Run, dt: number)
	if r.phase == "Countdown" then
		r.wait = math.max(0, r.wait - dt)
		if r.wait < 1e-8 then
			r.wait = 0
			r.phase = "Racing"
		end
	end
end
function Race.advance(r: Run, dt: number, ax: number, az: number, bx: number, bz: number, y: number)
	if r.phase ~= "Racing" then
		return
	end
	local g = r.gates[r.next]
	local a = (ax - g.x) * g.dx + (az - g.z) * g.dz
	local b = (bx - g.x) * g.dx + (bz - g.z) * g.dz
	if a < 0 and b >= 0 and b > a then
		local k = -a / (b - a)
		local offset = -(ax + (bx - ax) * k - g.x) * g.dz + (az + (bz - az) * k - g.z) * g.dx
		if math.abs(offset) <= g.w and math.abs(y - g.y) < 10 and r.clock + dt * k <= r.timeout then
			r.anchor = g
			r.passed += 1
			r.next += 1
			if r.next > #r.gates then
				if r.lap == r.laps then
					r.next = #r.gates
					r.finish = r.clock + dt * k
					r.clock = r.finish
					r.phase = "Finished"
					return
				end
				r.next = 1
				r.lap += 1
			end
		end
	end
	r.clock += dt
	if r.clock >= r.timeout then
		r.clock = r.timeout
		r.phase = "DNF"
	end
end
-- Use swept movement legs, not the chord between start and end or the skin offsets.
function Race.advancePath(r: Run, path: { { ax: number, az: number, bx: number, bz: number, dt: number } }, y: number)
	local passed = r.passed
	for _, leg in ipairs(path) do
		if leg.dt <= 0 then
			continue
		end
		if passed == r.passed then
			Race.advance(r, leg.dt, leg.ax, leg.az, leg.bx, leg.bz, y)
		else
			Race.advance(r, leg.dt, leg.bx, leg.bz, leg.bx, leg.bz, y)
		end
	end
end
function Race.progress(r: Run, arc: number, length: number)
	if r.phase == "Finished" then
		return r.passed
	end
	local d = arc - r.anchor.s
	local span = r.gates[r.next].s - r.anchor.s
	if r.mode == "Circuit" then
		if span <= 0 then
			span += length
		end
		if d < -length / 2 then
			d += length
		end
	end
	return r.passed + math.clamp(d / math.max(0.001, span), 0, 0.9999)
end
type Entry = { id: string, status: string, time: number, progress: number }
function Race.ranking(rows: { Entry }): { Entry }
	local a = table.clone(rows)
	local bucket: { [string]: number } = { Finished = 1, Racing = 2, DNF = 3 }
	table.sort(a, function(l: Entry, r: Entry)
		if l.status ~= r.status then
			return bucket[l.status] < bucket[r.status]
		end
		if l.status == "Finished" then
			if l.time ~= r.time then
				return l.time < r.time
			end
		elseif l.progress ~= r.progress then
			return l.progress > r.progress
		end
		return l.id < r.id
	end)
	return a
end
function Race.roster(ids: { string }, teams: { [string]: string }?): boolean
	if #ids < 2 or #ids > 8 then
		return false
	end
	local used: { [string]: boolean } = {}
	local red, blue = 0, 0
	for _, id in ipairs(ids) do
		if id == "" or used[id] then
			return false
		end
		used[id] = true
		if teams then
			if teams[id] == "R" then
				red += 1
			elseif teams[id] == "B" then
				blue += 1
			else
				return false
			end
		end
	end
	if teams then
		for id in pairs(teams) do
			if not used[id] then
				return false
			end
		end
	end
	return not teams or (red == blue and red >= 2)
end
return Race
