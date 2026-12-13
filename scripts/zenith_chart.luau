-- Derived exclusively from the shipped centre lines. No map geometry in the garage.
local series = require("../zenith/shared/Series")
local course = require("../zenith/shared/Course")
local sectors = require("../zenith/shared/Sectors")
local legacy = require("../src/shared/Track")
print("-- Generated via scripts/zenith_chart.luau")
print("return {")
for _, key in ipairs(series.keys) do
	local t = series.track(course, legacy, sectors, key)
	print("\t" .. key .. " = {")
	for _, path in ipairs(t.mapPaths) do
		local count = math.ceil(path.len / 175)
		for j = 0, count - 1 do
			local q = t.atLane(path, j * path.len / count)
			print(
				string.format(
					"\t\t{ %.4f, %.4f, %s },",
					0.5 + q.x / (2 * course.extentX),
					0.5 + q.z / (2 * course.extentZ),
					tostring(path.cut)
				)
			)
		end
	end
	print("\t},")
end
print("}")
