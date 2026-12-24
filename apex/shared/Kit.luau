-- Callback geometry is shared by Roblox, collision-clearance tests, and the art exporter.
local K = {}
local colors = {
	{ sand = 0xC9784F, rock = 0x874037, crown = 0xEB9555, glow = 0x5CFFEB, paint = 0xFF7A30, sky = 0xF6AD77 },
	{ sand = 0x173046, rock = 0x274860, crown = 0x6696AC, glow = 0x71ECFF, paint = 0xEF5489, sky = 0x6788AF },
	{ sand = 0x83BACE, rock = 0x4D7DA4, crown = 0xDEFAFF, glow = 0x58FFFF, paint = 0xFF7840, sky = 0xBBDBF8 },
}
function K.palette(id)
	local p = table.clone(colors[id])
	p.tarmac = 0x313D4D
	p.sill = 0x1C2537
	p.steel = 0x596C83
	p.snow = 0xE4ECF2
	p.lamp = 0xFFB841
	p.sign = 0xFDFAED
	return p
end
function K.build(t, quad, block)
	local id, w, L = t.id, t.w, t.length
	local function vec(x, y, z)
		return { x, y, z }
	end
	local function side(p, d, h)
		return vec(p.x - d * p.dz, p.y + h, p.z + d * p.dx)
	end
	local function box(p, d, h, z, width, height, length, color, roll)
		block(
			color,
			p.x - d * p.dz + z * p.dx,
			p.y + h,
			p.z + d * p.dx + z * p.dz,
			width,
			height,
			length,
			math.atan2(-p.dx, -p.dz),
			roll or 0
		)
	end
	-- X across road (local right), -Z forward. Contiguous shoulders share vertices.
	local count = math.ceil(L / 20)
	for i = 1, count do
		local a, b = t.sample((i - 1) * L / count), t.sample(i * L / count)
		local function strip(c, d, h, e, y, tag)
			quad(c, side(a, d, h), side(b, d, h), side(b, e, y), side(a, e, y), tag)
		end
		strip("tarmac", -w, 0, w, 0, "floor")
		strip("sill", w, -7, -w, -7, "bottom")
		for _, s in ipairs({ -1, 1 }) do
			local function edge(color, x, y, u, v, tag)
				if s == 1 then
					strip(color, x, y, u, v, tag)
				else
					strip(color, -u, v, -x, y, tag)
				end
			end
			edge("steel", w, 0, w, 3.8, "wall")
			edge("glow", w, 3.8, w, 4.55, "rail")
			edge("sill", w, 4.55, w + 2, 4.55, "cap")
			edge("sill", w + 2, 4.55, w + 2, -7, "outer")
			edge(if i % 2 == 0 then "snow" else "paint", w - 5, 0.09, w, 0.09, "curb")
			edge("snow", w - 6.5, 0.115, w - 5.7, 0.115, "stripe")
			if i % 3 == 0 then
				edge("steel", w * 0.37, 0.14, w * 0.37 + 0.55, 0.14, "dash")
			end
		end
	end
	-- Landmarks and illuminated turn boards outside of the running line.
	for d = 0, L - 1, 90 do
		local p = t.sample(d)
		local k = p.curve
		if math.abs(k) > 0.002 then
			local s = -math.sign(k)
			box(p, s * (w + 4), 8, 0, 3, 9, 19, "sill")
			for _, z in ipairs({ -4, 3 }) do
				for _, j in ipairs({ -1, 1 }) do
					local r = t.sample(d + z)
					local e = side(r, s * (w + 1.8), 8 + j * 3)
					local f = side(t.sample(d + z + 3.8), s * (w + 1.8), 8)
					local u = side(t.sample(d + z + 2.4), s * (w + 1.8), 8 + j * 3)
					local v = side(t.sample(d + z + 6.2), s * (w + 1.8), 8)
					quad("lamp", e, f, v, u, "arrow")
				end
			end
		end
	end
	for j = 0, 11 do
		local p = t.sample(L * j / 12)
		for _, s in ipairs({ -1, 1 }) do
			box(p, s * (w + 5), 11, 0, 7, 30, 8, "sill")
			box(p, s * (w + 4), 23, 0, 6, 11, 9, "paint", 0.23 * s)
			box(p, s * (w + 1), 21, 0, 0.8, 11, 9.5, "glow", 0.23 * s)
		end
		if j == 0 or j % 3 == 0 then
			box(p, 0, 27, 0, w * 2 + 15, 6, 7, "sill")
			box(p, 0, 24, 0, w * 2, 1, 7, "glow")
			for x = -3, 3 do
				box(p, x * 6, 27, -3.65, 4.7, 2, 0.42, if j == 0 then "sign" else "paint")
			end
		end
	end
	local start = t.sample(0)
	for j = -10, 9 do
		box(start, (j + 0.5) * w * 0.095, 0.1, if j % 2 == 0 then -1.8 else 1.8, w * 0.095, 0.15, 3.6, "snow")
	end
	for j = 1, 8 do
		local x = if j % 2 == 0 then 9 else -9
		local z = -9 - math.floor((j - 1) / 2) * 16
		box(start, x, 0.1, z + 5, 11, 0.15, 0.55, "paint")
		for _, s in ipairs({ -1, 1 }) do
			box(start, x + s * 5.25, 0.1, z + 3, 0.5, 0.15, 4, "snow")
		end
	end
	-- Repeated structural modules, with clear spans under the figure-eight.
	for d = 0, L - 1, 150 do
		local p = t.sample(d)
		local crossing = id == 3 and math.abs(p.x + 420) < 160 and math.abs(p.z) < 170
		if not crossing then
			for _, s in ipairs({ -1, 1 }) do
				box(p, s * w * 0.74, -p.y * 0.5 - 20, 0, 11, p.y + 30, 20, "steel")
				box(p, s * w * 0.74, -13, 0, 19, 12, 27, "sill")
			end
		end
	end
	if id == 2 then
		for j = 0, 24 do
			local p = t.sample(L * 0.58 + j * 16)
			for _, s in ipairs({ -1, 1 }) do
				box(p, (w + 10) * s, 13, 0, 6, 42, 18, "rock", s * 0.21)
				box(p, (w + 5.5) * s, 14, 0, 1.5, 32, 2, if j % 3 == 0 then "paint" else "glow", s * 0.21)
			end
			box(p, 0, 32, 0, 2 * w + 24, 6, 18, "sill")
			box(p, 0, 28, 0, 2 * w + 9, 2, 2, if j % 3 == 0 then "paint" else "glow")
		end
	end
	local function noise(i)
		return math.sin(12.9898 * i + id * 71.53) * 43758.5453 % 1
	end
	-- Pit lane trusses, flags and countdown lamps, clear of the racing line.
	for j = -6, 7 do
		local p = t.sample(j * 29)
		for _, s in ipairs({ -1, 1 }) do
			box(p, s * (w + 22), 13, 0, 25, 34, 28, "steel")
			box(p, s * (w + 9), 15, 0, 1.6, 13, 26, "sill")
			box(p, s * (w + 8), 11, 0, 0.55, 1.3, 25, "glow")
			box(p, s * (w + 20), 31, 0, 32, 3, 28, "snow")
			box(p, s * (w + 7), 28, 0, 1.5, 3, 27, "paint")
			box(p, s * (w + 14), 40, 0, 0.7, 16, 1, "steel")
			box(p, s * (w + 14), 44, 6, 0.8, 8, 11, if j % 2 == 0 then "paint" else "glow")
		end
	end
	for j = 0, 15 do
		local p = t.sample(L * (j + 0.5) / 16)
		local sign = if p.curve >= 0 then -1 else 1
		for k = 0, 4 do
			local a = t.sample(L * (j + 0.5) / 16 + k * 14)
			box(a, sign * (w + 7), 7, 0, 2, 25, 4, "sill", sign * 0.27)
			box(a, sign * (w + 8), 10, 0, 2.25, 12, 2, "glow", sign * 0.27)
		end
	end
	local floor = -24
	block("sand", 0, floor - 12, 0, 5200, 24, 5600, 0, 0)
	local path = {}
	for i = 0, L, 24 do
		table.insert(path, t.sample(i))
	end
	local function clear(x, z, r)
		for _, p in ipairs(path) do
			if (x - p.x) ^ 2 + (z - p.z) ^ 2 < (w + r + 28) ^ 2 then
				return false
			end
		end
		return true
	end
	local function mesa(x, z, h, r, angle)
		local function layer(m, y0, y1, lo, hi, lean)
			local function pt(i, y, rad, bias)
				local a = angle + i * math.pi / 4
				local f = rad * (0.84 + 0.16 * noise(i % 8 + x))
				return vec(x + math.cos(a) * f + bias, y, z + math.sin(a) * f)
			end
			for i = 0, 7 do
				quad(m, pt(i, y0, lo, 0), pt(i, y1, hi, lean), pt(i + 1, y1, hi, lean), pt(i + 1, y0, lo, 0), "cliff")
				quad(m, pt(i + 1, y1, hi, lean), pt(i, y1, hi, lean), vec(x + lean, y1, z), vec(x + lean, y1, z), "lid")
			end
		end
		if id == 1 then
			layer("rock", floor, h, r, r * 0.64, 0)
			layer("crown", h - 18, h + 3, r * 0.70, r * 0.68, 0)
			layer("sand", h * 0.5 - 16, h * 0.5, r * 0.87, r * 0.83, 0)
		else
			layer("rock", floor, h * 0.69, r, r * 0.48, 0)
			layer("crown", h * 0.58, h + 19, r * 0.61, r * 0.06, 0.38 * r)
		end
	end
	for i = 1, 310 do
		local p = t.sample(i * L / 310)
		local r = if id == 2 then 28 + noise(11 * i) * 50 else 42 + noise(11 * i) * 143
		local d = (if i % 2 == 0 then 1 else -1) * (w + r + 39 + noise(4 * i) * 600)
		local x, z = p.x - d * p.dz, p.z + d * p.dx
		local h = p.y + noise(3 * i) * 370 - 49
		local angle = noise(i) * 6.28
		if clear(x, z, r * 1.12) then
			if id == 2 then
				block("rock", x, (floor + h) / 2, z, r * 1.46, h - floor, r * 1.25, angle, 0)
				block("crown", x, h - 14, z, r * 1.5, 18, r * 1.3, angle, 0)
				for j = 1, 4 do
					block(
						if i % 4 == 0 then "paint" else "glow",
						x,
						h - j * 14 - 20,
						z,
						r * 1.48,
						2,
						r * 1.28,
						angle,
						0
					)
				end
				if i % 2 == 1 then
					block("steel", x, h + 29, z, 5, 62, 5, 0, 0)
					block("lamp", x, h + 63, z, 6, 7, 6, 0, 0)
				end
			else
				mesa(x, z, h, r, angle)
			end
		end
	end
end
return K
