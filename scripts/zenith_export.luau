-- Geometry exchange for the optional offline GLBs and art-direction stills.
local key = ...
local legacy = require("../src/shared/Track")
local t = require("../zenith/shared/Routes").build(
	require("../zenith/shared/Series").track(
		require("../zenith/shared/Course"),
		legacy,
		require("../zenith/shared/Sectors"),
		key
	),
	legacy
)
local art = require("../zenith/shared/Art").forVenue(t.venue.theme)
local road = require("../zenith/shared/RoadArt")
local geo = t.geo

local function emit(name, mesh)
	print("OBJECT", name)
	for _, v in ipairs(mesh.v) do
		print(string.format("v %.6f %.6f %.6f", table.unpack(v)))
	end
	for _, f in ipairs(mesh.faces) do
		print(string.format("f %d %d %d %s", table.unpack(f)))
	end
end
local colors = road.palette(art, t.venue.theme)
local keys = {}
for k in colors do
	table.insert(keys, k)
end
table.sort(keys)
for _, k in keys do
	print("MAT", k, table.unpack(colors[k]))
end
local deck, shell, trim = road.build(t)
emit("Pavement", deck)
emit("Structures", shell)
emit("Markings", trim)
emit(
	"Terrain",
	art.field(geo.bed, art.paintGrid(t), -geo.extentX, -geo.extentZ, geo.extentX / 48, geo.extentZ / 48, 96)
)
emit("Outcrops", art.outcrop(t, geo.surface))
emit("Landmarks", art.landmarks(t, geo.surface))
emit("Parallax", art.parallax(t, geo.surface))
for _, id in ipairs({ "Sable", "Iris", "Tern", "Manta", "Vector", "Anvil" }) do
	emit(id, art.ship(id))
end

for i, sector in ipairs(t.sectors) do
	local path = sector.main
	for j = 0, 100 do
		local a = t.atLane(path, path.len * j / 100)
		local y = geo.surface(a.x, a.z)
		local gx, gz = geo.grade(a.x, a.z)
		print("ROW", i, j, a.x, y, a.z, a.dx, gx * a.dx + gz * a.dz, a.dz)
	end
end
