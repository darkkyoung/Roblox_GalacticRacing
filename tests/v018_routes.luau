-- Check all render ribbons against the hover sheet, including both approaches
-- to the shortcut and the two complete breaks on each course.
local C = require("../v018/shared/Circuit")
local K = require("../v018/shared/Kit")
for i = 1, 3 do
	local t = C.get(i)
	local lo, hi, minY, maxY, grade, bank = 1e9, 0, 1e9, -1e9, 0, 0
	for d = -15, t.length + 15, 3 do
		local p = t.sample(d)
		local half, tangent = t.half(d)
		assert(math.abs(t.dist(p.t) - d) < 1e-5)
		assert(math.abs(tangent - (t.half(d + 0.1) - t.half(d - 0.1)) * 5) < 0.001)
		assert(math.abs(half * p.curve) < 0.6)
		for _, offset in ipairs({ -half + 3.5, 0, half - 3.5 }) do
			local q = t.project(p.t - 0.002, p.x - p.dz * offset, p.z + p.dx * offset)
			assert(math.abs(q.t - p.t) < 1e-6 and math.abs(q.side - offset) < 0.001)
		end
		lo, hi = math.min(lo, half * 2), math.max(hi, half * 2)
		minY, maxY = math.min(minY, p.y), math.max(maxY, p.y)
		grade, bank = math.max(grade, math.abs(p.slope)), math.max(bank, math.abs(t.bank(d)))
	end
	local speeds, energies = 0, 0
	for _, pad in ipairs(t.pads) do
		if pad.kind == "Speed" then
			speeds += 1
		else
			energies += 1
		end
		for _, d in ipairs({ pad.d - pad.length / 2, pad.d, pad.d + pad.length / 2 }) do
			assert(math.abs(pad.side) + pad.width / 2 <= t.half(d) - 1.7, "pad outside curb")
			for _, post in ipairs(t.posts) do
				assert(
					math.abs(d - post.d) >= post.radius or math.abs(pad.side - post.side) >= pad.width / 2 + post.radius,
					"pad blocked " .. pad.d .. " " .. post.d
				)
			end
		end
	end
	for _, post in ipairs(t.posts) do
		assert(math.abs(post.side) + post.radius <= t.half(post.d) + 0.01, "post overrun")
	end
	assert(#t.jumps == 3 and speeds >= 20 and energies >= 4 and #t.posts + #t.movers >= 20 and #t.lanes == 3)
	assert(lo >= 25 and hi >= 80 and hi - lo >= 50 and maxY - minY < 100 and grade < 0.115 and bank < 0.21)
	local cuts = 0
	for _, j in ipairs(t.jumps) do
		local y = t.height(j.d, j.side) - t.base(j.d, j.side)
		assert(math.abs(y - j.rise) < 1e-6)
		assert(j.width / 2 + math.abs(j.side) <= t.half(j.d))
		if j.shortcut then
			cuts += 1
			local exit = false
			for _, pad in ipairs(t.pads) do
				if pad.exit == j.d then
					assert(pad.d - pad.length / 2 == t.branch.to and pad.side == 0)
					exit = true
				end
			end
			assert(exit and j.length > 160)
		else
			assert(j.width == t.half(j.d) * 2 and j.length < 70)
		end
	end
	assert(cuts == 1)
	local floorCount, peak, mean, where = 0, 0, 0, 0
	local marker, columns = 0, 0
	local lastD = 0
	local colors = K.palette(i)
	K.build(t, function(c, a, b, v, e, tag)
		assert(colors[c])
		if tag == "pillar" then
			columns += 1
		end
		if tag == "glyph" then
			marker += 1
		end
		if tag == "glyph" or tag == "floor" then
			local area = (b[1] - a[1]) * (v[3] - a[3]) - (b[3] - a[3]) * (v[1] - a[1])
			assert(area > 0, tag .. " face winding")
		end
		if tag ~= "floor" then
			return
		end
		local p = t.project(lastD, (a[1] + v[1]) / 2, (a[3] + v[3]) / 2)
		lastD = p.t
		local d = t.dist(p.t)
		local error = math.abs(t.height(d, p.side) - (a[2] + v[2]) / 2)
		for _, j in ipairs(t.jumps) do
			assert(d <= j.d or d >= j.d + j.length or math.abs(p.side - j.side) > j.width / 2)
		end
		if error > peak then
			peak = error
			where = d
		end
		mean += error
		floorCount += 1
	end, function(c, x, y, z, w, h, depth)
		assert(colors[c] and w > 0 and h > 0 and depth > 0)
	end)
	assert(columns == #t.posts * 24 and marker >= #t.pads * 6)
	assert(peak < 0.45 and mean / floorCount < 0.2, "deck diagonal deviation")
	print(
		string.format(
			"%s width %.1f-%.1f elevation %.1f-%.1f grade %.2f bank %.1f deg pads %d+%d posts %d floor %d error %.3f peak %.3f at %.1f",
			t.spec.theme,
			lo,
			hi,
			minY,
			maxY,
			grade,
			math.deg(math.atan(bank)),
			speeds,
			energies,
			#t.posts,
			floorCount,
			mean / floorCount,
			peak,
			where
		)
	)
end
