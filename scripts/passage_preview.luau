local series = require("../expanse/shared/Series")
local geo = require("../expanse/shared/Course")
local legacy = require("../src/shared/Track")
local gates = require("../expanse/shared/Sectors")
print("-- Generated lightweight 2D garage chart. No track models, obstacles or LOD.\nreturn {")
for _, k in ipairs(series.keys) do
	local t = series.track(geo, legacy, gates, k)
	print(k .. " = {")
	for i = 1, t.activeCount do
		local e = t.sectors[i]
		for _, p in ipairs({ e.main, e.cut }) do
			for j = 1, #p.rows - 1, 4 do
				local v = p.rows[j]
				print(
					string.format(
						"{%.4f,%.4f,%s},",
						(v.x + geo.extentX) / (2 * geo.extentX),
						(v.z + geo.extentZ) / (2 * geo.extentZ),
						tostring(p.cut)
					)
				)
			end
		end
	end
	print("},")
end
print("}")
