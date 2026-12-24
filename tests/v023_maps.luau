local R = require("../v023/shared/Relief")
local last = 0
for i = 0, 1000 do
	local v = R.film(i / 100)
	assert(v >= last and v <= 1)
	last = v
end
for _, key in ipairs({ "sand", "stone", "alloy", "caustic" }) do
	local d = R.make(key)
	local function spread(map, ch)
		local lo, hi = 255, 0
		assert(buffer.len(map) == R.size ^ 2 * 4)
		for i = 0, R.size ^ 2 - 1 do
			local value = buffer.readu8(map, 4 * i + ch)
			lo, hi = math.min(lo, value), math.max(hi, value)
		end
		return hi - lo
	end
	if key == "caustic" then
		assert(spread(d.albedo, 3) > 200)
	else
		assert(spread(d.ao, 0) > 30 and spread(d.albedo, 0) > 18 and spread(d.normal, 0) > 20)
		if key == "alloy" then
			assert(spread(d.rough, 0) > 185 and spread(d.metal, 0) > 210)
		end
		print(
			key,
			"normal X, roughness, metalness, AO byte ranges",
			spread(d.normal, 0),
			spread(d.rough, 0),
			spread(d.metal, 0),
			spread(d.ao, 0)
		)
	end
end
print("PASS periodic textures, caustic transparency, bounded film curve")
