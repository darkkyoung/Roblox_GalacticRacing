local T = require("../candidate/shared/Course")
local A = require("../candidate/shared/Art")
local props = require("../candidate/shared/Scenery")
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
emit("Basin", A.basin())
emit("KilnRibbon", A.road(t, T.surface))
emit("KilnRibbon_LOD1", A.road(t, T.surface, 2))
for _, id in ipairs({ "Sable", "Iris", "Tern" }) do
	emit(id, A.ship(id))
end
for _, v in ipairs(props(t)) do
	print("PROP", table.unpack(v))
end
for _, k in ipairs({ "asphalt", "ceramic", "oxide", "lamp", "metal", "glass", "gold", "rock", "dust", "sand", "basalt" }) do
	print("MAT", k, table.unpack(A.colors[k]))
end
