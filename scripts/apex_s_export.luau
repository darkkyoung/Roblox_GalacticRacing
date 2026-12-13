local C = require("../apex_s/shared/Circuit")
local K = require("../apex_s/shared/Kit")
for i = 1, 3 do
	local t = C.get(i)
	print("TRACK", i, t.spec.theme, t.length)
	local palette = K.palette(i)
	for k, v in pairs(palette) do
		print("COLOR", k, v)
	end
	for j = 0, 179 do
		local p = t.sample(t.length * j / 180)
		print("POINT", p.x, p.y, p.z, p.dx, p.dz)
	end
	K.build(t, function(color, a, b, c, d, tag)
		print("QUAD", color, tag, a[1], a[2], a[3], b[1], b[2], b[3], c[1], c[2], c[3], d[1], d[2], d[3])
	end, function(color, ...)
		print("BOX", color, ...)
	end)
end
