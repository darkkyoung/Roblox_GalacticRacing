-- Callback geometry is shared by Roblox, collision-clearance tests, and the art exporter.
local K = {}
local colors = {
	{ sand = 0xC9784F, rock = 0x874037, crown = 0xEB9555, glow = 0x5CFFEB, paint = 0xFF7A30, sky = 0xF6AD77 },
	{ sand = 0x173046, rock = 0x274860, crown = 0x6696AC, glow = 0x71ECFF, paint = 0xEF5489, sky = 0x6788AF },
	{ sand = 0x83BACE, rock = 0x4D7DA4, crown = 0xDEFAFF, glow = 0x58FFFF, paint = 0xFF7840, sky = 0xBBDBF8 },
}
function K.palette(id)
	local p = table.clone(colors[id])
	p.sill = 0x1C2537
	p.steel = 0x596C83
	p.snow = 0xE4ECF2
	p.lamp = 0xFFB841
	p.sign = 0xFDFAED
	p.boost = 0x00DFFF
	p.energy = 0xA5FF65
	p.jump = 0xFFB71A
	p.hazard = 0xFF4137
	p.tarmac = ({ 0x3A3B44, 0x252D3D, 0x394B5A })[id]
	return p
end
function K.build(t, quad, block)
	local id, L = t.id, t.length
	local function vec(x, y, z)
		return { x, y, z }
	end
	local function side(p, d, h)
		return vec(p.x - d * p.dz, p.y + t.bank(t.dist(p.t)) * d + h, p.z + d * p.dx)
	end
	local function box(p, d, h, z, width, height, length, color, roll)
		block(
			color,
			p.x - d * p.dz + z * p.dx,
			p.y + t.bank(t.dist(p.t)) * d + h,
			p.z + d * p.dx + z * p.dz,
			width,
			height,
			length,
			math.atan2(-p.dx, -p.dz),
			roll or 0
		)
	end
	-- Adaptive strips break exactly at lips and landing decks. Heights in this
	-- constructor always come from the same ribbon as the simulation.
	local breaks = { L }
	for _, j in ipairs(t.jumps) do
		for i = 0, 8 do
			table.insert(breaks, j.d - j.ramp * i / 8)
		end
		table.insert(breaks, j.d + j.length)
	end
	table.sort(breaks)
	local cut = 1
	local function strip(a, b, d, e)
		local ha, hb = t.half(d), t.half(e)
		local jump = nil
		for _, j in ipairs(t.jumps) do
			if d >= j.d - j.ramp and d < j.d + j.length then
				jump = j
			end
		end
		local gap = jump and d >= jump.d
		if gap and not jump.shortcut then
			return
		end
		local function vertex(p, x, u, y)
			return vec(p.x - u * p.dz, t.height(x, u) + y, p.z + u * p.dx)
		end
		local function band(c, l, r, l2, r2, h, k, tag)
			quad(c, vertex(a, d, l, h), vertex(b, e, l2, h), vertex(b, e, r2, k), vertex(a, d, r, k), tag)
		end
		if jump and jump.shortcut then
			local l, r = jump.side - jump.width / 2, jump.side + jump.width / 2
			band("tarmac", -ha, l, -hb, l, 0, 0, "floor")
			band("tarmac", r, ha, r, hb, 0, 0, "floor")
			if not gap then
				band("steel", l, l + 1.5, l, l + 1.5, 0, 0, "floor")
				band("steel", r - 1.5, r, r - 1.5, r, 0, 0, "floor")
				band("tarmac", l + 1.5, r - 1.5, l + 1.5, r - 1.5, 0, 0, "floor")
				band("sill", ha, -ha, hb, -hb, -4, -4, "bottom")
			else
				band("sill", l, -ha, l, -hb, -4, -4, "bottom")
				band("sill", ha, r, hb, r, -4, -4, "bottom")
				band("jump", l - 0.55, l, l - 0.55, l, 0.08, 0.08, "trim")
				band("jump", r, r + 0.55, r, r + 0.55, 0.08, 0.08, "trim")
				band("steel", l, l, l, l, 0, -4, "outer")
				band("steel", r, r, r, r, -4, 0, "outer")
			end
		else
			-- A banked ribbon twists. Split only the deck across its width where
			-- a single diagonal would cut through the hover plane.
			local left, right = vertex(a, d, -ha, 0), vertex(b, e, hb, 0)
			local mid = t.project((a.t + b.t) / 2, (left[1] + right[1]) / 2, (left[3] + right[3]) / 2)
			local bias = math.abs(t.height(t.dist(mid.t), mid.side) - (left[2] + right[2]) / 2)
			local lanes = math.min(7, math.max(1, math.ceil(bias / 0.32)))
			for idx = 1, lanes do
				local l, r = (idx - 1) * 2 / lanes - 1, idx * 2 / lanes - 1
				band("tarmac", ha * l, ha * r, hb * l, hb * r, 0, 0, "floor")
			end
			band("sill", ha, -ha, hb, -hb, -4, -4, "bottom")
		end
		for _, s in ipairs({ -1, 1 }) do
			local function edge(color, x, y, u, v, tag)
				if s == 1 then
					band(color, ha + x, ha + u, hb + x, hb + u, y, v, tag)
				else
					band(color, -ha - u, -ha - x, -hb - u, -hb - x, v, y, tag)
				end
			end
			edge("steel", 0, 0, 0, 2.6, "wall")
			edge(if jump then "jump" else "glow", 0, 2.6, 0, 3.15, "rail")
			edge("sill", 0, 3.15, 0.9, 3.15, "cap")
			edge("sill", 0.9, 3.15, 0.9, -4, "outer")
			edge(if d % 46 < 23 then "paint" else "snow", -1.7, 0.055, 0, 0.055, "curb")
			if not (jump and jump.shortcut and jump.side * s > 0) then
				edge("snow", -2.2, 0.08, -1.9, 0.08, "stripe")
			end
		end
	end
	do
		local pos = 0
		local a = t.sample(0)
		while pos < L do
			local endAt = breaks[cut]
			local span = math.min(50, endAt - pos)
			local b
			repeat
				b = t.sample(pos + span)
				local m = t.sample(pos + span * 0.5)
				local function err(sign)
					local u = side(a, sign * t.half(pos), 0)
					local v = side(b, sign * t.half(pos + span), 0)
					local mid = side(m, sign * t.half(pos + span / 2), 0)
					return math.max(
						math.abs(mid[2] - (u[2] + v[2]) * 0.5) / 0.21,
						math.sqrt((mid[1] - (u[1] + v[1]) * 0.5) ^ 2 + (mid[3] - (u[3] + v[3]) * 0.5) ^ 2) / 0.42
					)
				end
				if span <= 11 or math.max(err(-1), err(1)) <= 1 then
					break
				end
				span *= 0.68
			until false
			strip(a, b, pos, pos + span)
			pos += span
			if endAt - pos < 0.0001 then
				pos = endAt
				cut += 1
			end
			a = b
		end
	end
	-- Arrowheads are individual tapered strokes rather than flat glowing bars.
	local function mark(c, d, s, d2, s2, w, h)
		local function point(x, y)
			local p = t.sample(x)
			return vec(p.x - y * p.dz, t.height(x, y) + h, p.z + y * p.dx)
		end
		quad(c, point(d, s - w / 2), point(d2, s2 - w / 2), point(d2, s2 + w / 2), point(d, s + w / 2), "mark")
	end
	local function beacon(d, s, width, kind, step)
		local function point(x, y)
			local p = t.sample(x)
			return vec(p.x - y * p.dz, t.height(x, y) + 0.53, p.z + y * p.dx)
		end
		for _, dir in ipairs({ -1, 1 }) do
			local arm = s + width * 0.37 * dir
			local x = d + step * 0.52
			if dir == -1 then
				quad(kind, point(d, arm), point(d + step * 0.28, arm), point(x + step * 0.28, s), point(x, s), "glyph")
			else
				quad(kind, point(x, s), point(x + step * 0.28, s), point(d + step * 0.28, arm), point(d, arm), "glyph")
			end
		end
	end
	for _, pad in ipairs(t.pads) do
		local w, p, c = pad.width, pad.side, if pad.kind == "Energy" then "energy" else "boost"
		local x = pad.d - pad.length / 2
		local steps = math.floor(pad.length / 10 + 0.5)
		local inc = pad.length / steps
		for j = 0, steps - 1 do
			local d = x + j * inc
			mark("sill", d, p, d + inc, p, w, 0.39)
			beacon(d + 0.7, p, w, c, inc)
		end
		for _, s in ipairs({ -1, 1 }) do
			local y = p + s * (w / 2 - 0.38)
			for j = 1, steps, 3 do
				mark(c, x + (j - 1) * inc, y, x + math.min(j + 2, steps) * inc, y, 0.65, 0.51)
			end
		end
	end
	for _, j in ipairs(t.jumps) do
		local w = if j.shortcut then j.width - 3 else j.width - 6
		for i = 1, 4 do
			local d = j.d - i * 12
			beacon(d, j.side, math.min(w, 22), "jump", 12)
			for _, sgn in ipairs({ -1, 1 }) do
				local s = j.side + sgn * (w / 2 - 0.5)
				mark("jump", d, s, d + 12, s, 0.9, 0.27)
			end
		end
		-- Luminous landing portal, deliberately kept above the entire jump arc.
		for _, u in ipairs({ j.d, j.d + j.length }) do
			local p = t.sample(u)
			for _, sgn in ipairs({ -1, 1 }) do
				local s = j.side + sgn * (j.width / 2 + 0.75)
				box(p, s, 12, 0, 1.2, 28, 1.2, "jump")
			end
			box(p, j.side, 30, 0, j.width + 4, 1.6, 1.6, "jump")
		end
		if j.shortcut then
			if id > 1 then
				local dir = math.sign(j.side)
				for i = -5, 8 do
					local s = dir * math.clamp((3 - i) * 2.4, -5, 5)
					beacon(j.d + i * 21, s, 8, "sign", 9)
				end
			end
			for i = 1, 5 do
				local sideLane = j.side + math.sign(j.side) * (1 - i) * 2.3
				beacon(j.d - 51 - i * 23, sideLane, 11, "jump", 10)
			end
		end
	end
	-- Eight-sided impact columns with red warning stripes, cap beacons and
	-- a triangular approach stencil. Physics uses the circumscribed radius.
	for _, post in ipairs(t.posts) do
		local p = t.sample(post.d)
		local y = t.height(post.d, post.side)
		local x, z = p.x - post.side * p.dz, p.z + post.side * p.dx
		local function cylinder(key, lo, hi, r)
			local function pt(k, h)
				local angle = k * math.pi / 4
				return vec(x + math.sin(angle) * r, y + h, z + math.cos(angle) * r)
			end
			for i = 0, 7 do
				quad(key, pt(i, lo), pt(i, hi), pt(i + 1, hi), pt(i + 1, lo), "pillar")
				if hi == post.height then
					local top = vec(x, y + hi, z)
					quad(key, pt(i + 1, hi), pt(i, hi), top, top, "plate")
				end
			end
		end
		cylinder("sill", -3, post.height, post.radius)
		cylinder("hazard", 2.8, 4.4, post.radius + 0.14)
		cylinder("sign", post.height - 1.3, post.height - 0.15, post.radius + 0.1)
		local d = post.d
		local s = post.side
		for _, sgn in ipairs({ -1, 1 }) do
			mark("hazard", d - 22, s, d - 2, s + sgn * (post.radius + 0.75), 1.1, 0.3)
		end
	end
	-- Landmarks and illuminated turn boards outside of the running line.
	for d = 0, L - 1, 90 do
		local p = t.sample(d)
		local w = t.half(d)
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
	local function nearFlight(d)
		for _, j in ipairs(t.jumps) do
			if d > j.d - 80 and d < j.d + 280 then
				return true
			end
		end
		return false
	end
	for j = 0, 11 do
		if nearFlight(L * j / 12) then
			continue
		end
		local p = t.sample(L * j / 12)
		local w = t.half(L * j / 12)
		for _, s in ipairs({ -1, 1 }) do
			box(p, s * (w + 5), 11, 0, 7, 30, 8, "sill")
			box(p, s * (w + 4), 23, 0, 6, 11, 9, "paint", 0.23 * s)
			box(p, s * (w + 1), 21, 0, 0.8, 11, 9.5, "glow", 0.23 * s)
		end
		if j == 0 or j % 3 == 0 then
			box(p, 0, 27, 0, w * 2 + 15, 6, 7, "sill")
			box(p, 0, 24, 0, w * 2, 1, 7, "glow")
			for x = -2, 2 do
				box(p, x * 6, 27, -3.65, 4.7, 2, 0.42, if j == 0 then "sign" else "paint")
			end
		end
	end
	local start = t.sample(0)
	local grid = t.half(0)
	for j = -10, 9 do
		box(start, (j + 0.5) * grid * 0.095, 0.1, if j % 2 == 0 then -1.1 else 1.1, grid * 0.095, 0.15, 2.2, "snow")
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
	for d = 0, L - 1, 200 do
		local p = t.sample(d)
		local w = t.half(d)
		local crossing = id == 3 and math.abs(p.x + 420) < 160 and math.abs(p.z) < 170
		if not crossing and not nearFlight(d) then
			box(p, 0, -p.y * 0.5 - 20, 0, 14, p.y + 30, 18, "steel")
			box(p, 0, -9, 0, 1.58 * w, 10, 24, "sill")
		end
	end
	if id == 2 then
		for j = 0, 24 do
			local p = t.sample(L * 0.58 + j * 16)
			local w = t.half(L * 0.58 + j * 16)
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
	for j = -3, 4 do
		local p = t.sample(j * 48)
		local w = t.half(j * 48)
		for _, s in ipairs({ -1, 1 }) do
			box(p, s * (w + 22), 13, 0, 25, 34, 47, "steel")
			box(p, s * (w + 9), 15, 0, 1.6, 13, 45, "sill")
			box(p, s * (w + 8), 11, 0, 0.55, 1.3, 44, "glow")
			box(p, s * (w + 20), 31, 0, 32, 3, 47, "snow")
			box(p, s * (w + 7), 28, 0, 1.5, 3, 46, "paint")
			box(p, s * (w + 14), 40, 0, 0.7, 16, 1, "steel")
			box(p, s * (w + 14), 44, 6, 0.8, 8, 11, if j % 2 == 0 then "paint" else "glow")
		end
	end
	for j = 0, 15 do
		local p = t.sample(L * (j + 0.5) / 16)
		local sign = if p.curve >= 0 then -1 else 1
		for k = 0, 2 do
			local a = t.sample(L * (j + 0.5) / 16 + k * 14)
			local w = t.half(t.dist(a.t))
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
	local w = t.w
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
				local a = angle + i * math.pi / 3
				local f = rad * (0.84 + 0.16 * noise(i % 6 + x))
				return vec(x + math.cos(a) * f + bias, y, z + math.sin(a) * f)
			end
			for i = 0, 5 do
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
	local density = if id == 2 then 162 else 202
	for i = 1, density do
		local p = t.sample(i * L / density)
		local r = if id == 2 then 28 + noise(11 * i) * 50 else 42 + noise(11 * i) * 143
		local d = (if i % 2 == 0 then 1 else -1) * (w + r + 39 + noise(4 * i) * 600)
		local x, z = p.x - d * p.dz, p.z + d * p.dx
		local h = math.max(72, p.y + noise(3 * i) * 370 - 49)
		local angle = noise(i) * 6.28
		if clear(x, z, r * 1.16) then
			if id == 2 then
				block("rock", x, (floor + h) / 2, z, r * 1.46, h - floor, r * 1.25, angle, 0)
				block("crown", x, h - 14, z, r * 1.5, 18, r * 1.3, angle, 0)
				for j = 1, 2 do
					block(
						if i % 4 == 0 then "paint" else "glow",
						x,
						h - j * 24 - 18,
						z,
						r * 1.48,
						2,
						r * 1.28,
						angle,
						0
					)
				end
				if i % 4 == 1 then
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
