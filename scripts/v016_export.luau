-- The editable environment, presentation cameras and validators all read the playable courses.
local H = require("../v016/client/Hangar")
for _, v in ipairs(H.stands) do
	print("STAND", v.x, v.y, v.z, v.yaw, v.scale)
end
local C = require("../v016/shared/Circuit")
local K = require("../v016/shared/Kit")
for i = 1, 3 do
	local t = C.get(i)
	print("TRACK", i, t.spec.theme, t.length)
	local palette = K.palette(i)
	for k, v in pairs(palette) do
		print("COLOR", k, v)
	end
	for d = 0, math.floor(t.length), 2 do
		local p = t.sample(d)
		print("POINT", d, p.x, p.y, p.z, p.dx, p.dz, p.slope, t.bank(d), t.half(d))
	end
	for _, v in ipairs(t.pads) do
		print("PAD", v.kind, v.d, v.side, v.width, v.length)
	end
	for _, v in ipairs(t.jumps) do
		print("JUMP", if v.shortcut then "Boost" else "Jump", v.d, v.side, v.width, v.length, v.ramp, v.rise)
	end
	for _, v in ipairs(t.posts) do
		print("POST", v.d, v.side, v.radius)
	end
	for _, m in ipairs(t.movers) do
		local side = t.slide(m, 0)
		print("MOVER", m.p.x - m.p.dz * side, m.p.y + m.grade * side, m.p.z + m.p.dx * side, m.radius)
	end
	local p = t.branch.point(t.branch.span * 0.218)
	print("LINK", p.x, p.y, p.z, p.dx, p.dz, p.slope)
	K.build(t, function(color, a, b, c, d, tag)
		print("QUAD", color, tag, a[1], a[2], a[3], b[1], b[2], b[3], c[1], c[2], c[3], d[1], d[2], d[3])
	end, function(color, ...)
		print("BOX", color, ...)
	end)
end
