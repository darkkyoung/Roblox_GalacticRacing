local T = require("../src/shared/Track").build(require("../src/shared/Tune").halfWidth)
for _, s in ipairs(T.segments) do
	local a = s.a
	print("P", a.x, a.z, a.y, a.lx, a.lz, a.rx, a.rz)
end
for i, g in ipairs(T.gates) do
	print("G", i, g.x, g.z)
end
