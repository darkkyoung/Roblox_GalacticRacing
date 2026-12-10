local T = require("../expanse/shared/Course")
local A = require("../expanse/shared/Art")
local t = T.build(require("../src/shared/Track"), false)
local function emit(name, m)
	print("OBJECT", name)
	for _, v in ipairs(m.v) do
		print(string.format("v %.6f %.6f %.6f", table.unpack(v)))
	end
	for _, f in ipairs(m.faces) do
		print(string.format("f %d %d %d %s", table.unpack(f)))
	end
end
local grid = A.paintGrid(t)
emit("MeridianField", A.field(T.surface, grid, -T.extentX, -T.extentZ, 120, 88, 48))
emit("COL_Field", A.field(T.surface, grid, -T.extentX, -T.extentZ, 30, 22, 192))
emit("MesaRing", A.outcrop(t, T.surface))
emit("SolarArray", A.landmarks(t, T.surface))
emit("RouteLights", A.beacons(t, T.surface))
for _, id in ipairs({ "Sable", "Iris", "Tern" }) do
	emit(id, A.ship(id))
end
local keys = {}
for k in A.colors do
	table.insert(keys, k)
end
table.sort(keys)
for _, k in keys do
	print("MAT", k, table.unpack(A.colors[k]))
end
