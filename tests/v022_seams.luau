-- Match the two transverse cross sections in 3D, including adaptive subdivisions.
local kit = require("../v022/shared/Kit")
local t = require("../v021/shared/Circuit").get(4)
local function dist(a, b)
	return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
end
local function perpendicular(q, a, b)
	local top, den = 0, 0
	for i = 1, 3 do
		top += (q[i] - a[i]) * (b[i] - a[i])
		den += (b[i] - a[i]) ^ 2
	end
	local f = math.clamp(top / den, 0, 1)
	local p = {}
	for i = 1, 3 do
		p[i] = a[i] + f * (b[i] - a[i])
	end
	return dist(q, p)
end
for _, tag in ipairs({ "floor", "bypass" }) do
	local front, back = {}, {}
	kit.build(t, function(_, a, b, c, d, label)
		if label ~= tag then
			return
		end
		table.insert(front, { a, d })
		table.insert(back, { b, c })
	end, function() end)
	local peak, count, open = 0, 0, 0
	local function check(one, two)
		for _, segment in ipairs(one) do
			for j = 0, 4 do
				local p = {}
				for i = 1, 3 do
					p[i] = segment[1][i] + (segment[2][i] - segment[1][i]) * j / 4
				end
				local best = math.huge
				for _, v in ipairs(two) do
					if math.abs(v[1][1] - p[1]) < 190 and math.abs(v[1][3] - p[3]) < 190 then
						best = math.min(best, perpendicular(p, v[1], v[2]))
					end
				end
				if best > 0.0001 then
					local allowed = false
					if tag == "bypass" then
						for _, lane in ipairs(t.lanes) do
							if not lane.point then
								continue
							end
							for _, u in ipairs({ 0, 1 }) do
								local q = lane.point(u)
								local d = if u == 0 then lane.from else lane.to
								local along = (p[1] - q.x) * q.dx + (p[3] - q.z) * q.dz
								local side = (p[3] - q.z) * q.dx - (p[1] - q.x) * q.dz
								if math.abs(along) < 0.001 and math.abs(side) < 12.001 then
									assert(math.abs(p[2] - (q.y + side * t.bank(d))) < 0.0001)
									allowed = true
								end
							end
						end
					end
					for _, jump in ipairs(t.jumps) do
						for _, d in ipairs({ jump.d, jump.d + jump.length }) do
							local q = t.sample(d)
							local u = (p[1] - q.x) * q.dx + (p[3] - q.z) * q.dz
							local side = (p[3] - q.z) * q.dx - (p[1] - q.x) * q.dz
							if
								math.abs(u) < 0.001
								and (not jump.shortcut or math.abs(side - jump.side) < jump.width / 2 + 0.001)
							then
								allowed = true
							end
						end
					end
					assert(allowed, ("unexpected gap %.5f at %.2f %.2f %.2f"):format(best, table.unpack(p)))
					open += 1
				else
					peak = math.max(peak, best)
					count += 1
				end
			end
		end
	end
	check(front, back)
	check(back, front)
	print(
		("%s: %d joined samples, max separation %.9f stud, %d samples on intentional openings"):format(
			tag,
			count,
			peak,
			open
		)
	)
	assert(count > 100)
end
