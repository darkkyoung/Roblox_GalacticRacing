local C = require("../v023/shared/Circuit")
local K = require("../v023/shared/Kit")
for id = 4, 4 do
	local t = C.get(id)
	local list = {}
	local points = {}
	for d = 0, t.length, 2 do
		local p = t.sample(d)
		local w = t.half(d)
		for i = -2, 2 do
			local side = i * (w - 3.6) / 2
			local y = t.height(d, side) + 2.5
			for _, j in ipairs(t.jumps) do
				if d > j.d and d < j.d + j.length and math.abs(side - j.side) <= j.width / 2 then
					y += 12
				end
			end
			local x, z = p.x - side * p.dz, p.z + side * p.dx
			local k = math.floor(x / 80) * 1000 + math.floor(z / 80)
			points[k] = points[k] or {}
			table.insert(points[k], { x, y, z, d, side })
		end
	end
	for m = 0, t.branch.span, 2 do
		local p = t.branch.point(m)
		for i = -2, 2 do
			local side = i * (if m > t.branch.span - 120 then 4 else (t.branch.limit * 0.5))
			local x, y, z = p.x - p.dz * side, p.y + 2.5, p.z + p.dx * side
			local k = math.floor(x / 80) * 1000 + math.floor(z / 80)
			points[k] = points[k] or {}
			table.insert(points[k], { x, y, z, -m, side })
		end
	end
	for _, l in ipairs(t.lanes) do
		for m = 0, l.span, 2 do
			local p = l.point(m / l.span)
			for i = -2, 2 do
				local side = i * 2.9
				local x, y, z = p.x - p.dz * side, p.y + 2.4, p.z + p.dx * side
				local k = math.floor(x / 80) * 1000 + math.floor(z / 80)
				points[k] = points[k] or {}
				table.insert(points[k], { x, y, z, 10000 * l.id + m, side })
			end
		end
	end
	local totals = { Plain = 0, Rift = 0, Tunnel = 0, Highway = 0, Bridge = 0, Carrier = 0 }
	for _, section in ipairs(t.sectors) do
		local name, offset, length = t.zone(section[1])
		assert(name == section[2] and offset == 0)
		totals[name] += length
		if name == "Carrier" then
			assert(t.zone(section[1] + length + 0.1) == "Bridge" and length >= 380)
		end
	end
	local land = (totals.Plain + totals.Rift) / t.length
	local elevated = totals.Bridge / t.length
	local covered = (totals.Tunnel + totals.Carrier) / t.length
	print(
		string.format(
			"%s open %.1f%% enclosed %.1f%% road %.1f%% bridge %.1f%%",
			t.spec.theme,
			land * 100,
			covered * 100,
			totals.Highway * 100 / t.length,
			elevated * 100
		)
	)
	assert(land > 0.8 and elevated == 0 and covered > 0.03)
	local sides, roofs = 0, 0
	-- Check actual triangles against the same dense flight envelope used for props.
	local function sub(a, b)
		return { a[1] - b[1], a[2] - b[2], a[3] - b[3] }
	end
	local function dot(a, b)
		return a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
	end
	local function testFace(a, b, c)
		local ab, ac = sub(b, a), sub(c, a)
		local u, v, w = dot(ab, ab), dot(ab, ac), dot(ac, ac)
		local det = u * w - v * v
		if det < 1e-8 then
			return
		end
		local function range(k)
			return math.floor((math.min(a[k], b[k], c[k]) - 1) / 80), math.floor((math.max(a[k], b[k], c[k]) + 1) / 80)
		end
		local x0, x1 = range(1)
		local z0, z1 = range(3)
		for x = x0, x1 do
			for z = z0, z1 do
				local set = points[x * 1000 + z]
				if not set then
					continue
				end
				for _, r in ipairs(set) do
					local ap = sub(r, a)
					local f, g = dot(ap, ab), dot(ap, ac)
					local m, n = (w * f - v * g) / det, (u * g - v * f) / det
					if m >= 0 and n >= 0 and m + n <= 1 then
						assert(dot(ap, ap) - m * f - n * g > 0.85 ^ 2, "obstruction at " .. r[4])
					end
				end
			end
		end
	end
	local function check(_, a, b, c, d, label)
		if label == "bank" then
			sides += 1
		elseif label == "shell" then
			roofs += 1
		end
		if
			label == "floor"
			or label == "bypass"
			or label == "mark"
			or label == "glyph"
			or label == "trim"
			or label == "arrow"
			or label == "pillar"
			or label == "plate"
			or label == "stripe"
			or label == "rut"
			or label == "curb"
		then
			return
		end
		testFace(a, b, c)
		testFace(a, c, d)
	end
	K.build(t, check, function(c, x, y, z, w, h, l, a, b)
		if w > 1400 or h <= 0.2 then
			return
		end
		local n = math.ceil((w + h + l) * 0.5 / 80)
		local ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b)
		sb = math.sin(b)
		for i = -n, n do
			for j = -n, n do
				local data = points[(math.floor(x / 80) + i) * 1000 + math.floor(z / 80) + j]
				if not data then
					continue
				end
				for _, row in ipairs(data) do
					local u, v, q = row[1] - x, row[2] - y, row[3] - z
					local xx, zz = u * ca - q * sa, u * sa + q * ca
					if
						math.abs(zz) < l / 2
						and math.abs(xx * cb + v * sb) < w / 2
						and math.abs(-xx * sb + v * cb) < h / 2
					then
						table.insert(list, { c, x, y, z, w, h, l, row[4], row[5] })
						return
					end
				end
			end
		end
	end)
	for _, v in ipairs(list) do
		print("hit", table.unpack(v))
	end
	assert(#list == 0 and sides > 400 and roofs > 40)
	print("PASS structure clearance, 5 lanes at 2 stud intervals", id)
end
