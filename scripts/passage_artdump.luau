local T = require("../expanse/shared/Course")
local A = require("../expanse/shared/Art")
local key = ... or "Loop"
local t = require("../expanse/shared/Series").track(
	T,
	require("../src/shared/Track"),
	require("../expanse/shared/Sectors"),
	key
)
t = require("../passage/shared/Routes").build(t, require("../src/shared/Track"))
local road = require("../passage/shared/RoadArt")
T = t.geo
A = A.forVenue(t.venue.theme)
local function emit(name, m)
	print("OBJECT", name)
	for _, v in ipairs(m.v) do
		print(string.format("v %.6f %.6f %.6f", table.unpack(v)))
	end
	for _, f in ipairs(m.faces) do
		print(string.format("f %d %d %d %s", table.unpack(f)))
	end
end
A.colors = road.palette(A, t.venue.theme)
local d, h, b = road.build(t)
emit("Pavement", d)
emit("Structures", h)
emit("Markings", b)
local grid = A.paintGrid(t)
emit("MeridianField", A.field(T.bed, grid, -T.extentX, -T.extentZ, 60, 44, 96))
emit("COL_Field", A.field(T.bed, grid, -T.extentX, -T.extentZ, 30, 22, 192))
emit("MesaRing", A.outcrop(t, T.surface))
emit("SolarArray", A.landmarks(t, T.surface))

for _, id in ipairs({ "Sable", "Iris", "Tern", "Manta", "Vector", "Anvil" }) do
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
