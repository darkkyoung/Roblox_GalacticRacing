-- The editable environment, presentation cameras and validators all read the playable courses.
local H = require("../v016/client/Hangar")
for _, v in ipairs(H.stands) do
	print("STAND", v.x, v.y, v.z, v.yaw, v.scale)
end
local C = require("../v019/shared/Circuit")
local K = require("../v019/shared/Kit")
for i = 4, 4 do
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
	local function rig(m)
		local age = if m.style == 10 then 7 elseif m.style == 1 then 1.38 elseif m.style == 6 then 0.42 else 0
		while m.style ~= 10 and t.lift(m, age) > 0 do
			age += 0.05
		end
		for _, v in ipairs(K.rig(m.style)) do
			local c, x, y, z, a, b, alpha = K.pose(t, m, v, age)
			if alpha < 0.98 then
				print(if v[10] then "BALL" else "BOX", c, x, y, z, v[5], v[6], v[7], a, b)
			end
		end
	end
	for _, m in ipairs(t.movers) do
		rig(m)
	end
	for _, l in ipairs(t.lanes) do
		if l.kind == "Gate" then
			rig({ style = 10, side = l.side, p = t.sample(l.from), grade = t.bank(l.from) })
		end
	end
	local p = t.branch.point(t.branch.span * 0.218)
	print("LINK", p.x, p.y, p.z, p.dx, p.dz, p.slope)
	K.build(t, function(color, a, b, c, d, tag)
		print("QUAD", color, tag, a[1], a[2], a[3], b[1], b[2], b[3], c[1], c[2], c[3], d[1], d[2], d[3])
	end, function(color, ...)
		print("BOX", color, ...)
	end)
end
