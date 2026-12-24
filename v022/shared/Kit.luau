-- Callback geometry is shared by Roblox, collision-clearance tests, and the art exporter.
local K = {}
local colors = {
	{ sand = 0xC9784F, rock = 0x874037, crown = 0xEB9555, glow = 0x5CFFEB, paint = 0xFF7A30, sky = 0xF6AD77 },
	{ sand = 0x173046, rock = 0x274860, crown = 0x6696AC, glow = 0x71ECFF, paint = 0xEF5489, sky = 0x6788AF },
	{ sand = 0x83BACE, rock = 0x4D7DA4, crown = 0xDEFAFF, glow = 0x58FFFF, paint = 0xFF7840, sky = 0xBBDBF8 },
}
function K.palette(id)
	local desert = id == 4
	if desert then
		id = 1
	end
	local p = table.clone(colors[id])
	p.sill = 0x1C2537
	p.steel = 0x596C83
	p.snow = 0xE4ECF2
	p.lamp = 0xFFB841
	p.sign = 0xFDFAED
	p.boost = 0x00DFFF
	p.energy = 0xA5FF65
	p.jump = 0xFFB71A
	p.ice = 0x73AED9
	p.hazard = 0xFF4137
	p.tarmac = ({ 0x3A3B44, 0x252D3D, 0x394B5A })[id]
	p.path = ({ 0xD58652, 0x9CAABB, 0xAFD8E5 })[id]
	p.clay = ({ 0xB65F3B, 0x65788F, 0x80AAC5 })[id]
	p.shale = ({ 0x703A32, 0x364865, 0x354D74 })[id]
	p.field = ({ 0xCA7247, 0x8192A3, 0x90BBD7 })[id]
	p.ridge = ({ 0xF59F64, 0xC6B9AC, 0xC7F4FF })[id]
	p.cargo = ({ 0xBB562A, 0xBC435C, 0xE7732E })[id]
	p.panel = 0x34435A
	p.hull = 0xA7B2BD
	p.slit = 0x101927
	p.dust = ({ 0xEC995C, 0xBFC6CF, 0xC5ECF2 })[id]
	if desert then
		p.sand, p.rock, p.crown, p.glow, p.paint, p.sky = 0xBE8149, 0x834735, 0xDDA66A, 0x54BFCF, 0xF0B04A, 0xDCA380
		p.tarmac, p.path, p.field, p.ridge, p.shale, p.clay, p.dust =
			0x353B40, 0xAC794E, 0xAF7347, 0xDB9B5A, 0x4D3738, 0xA85A39, 0xD8AD76
		p.board = 0x111A24
		p.salt, p.chalk = 0xB7B2A0, 0xB6A487
		p.sill, p.steel, p.panel = 0x242C31, 0x5B6664, 0x334044
		p.hull, p.cargo, p.slit = 0xC9B9A1, 0xAD6338, 0x20262A
		p.asphalt, p.seam, p.oxide = 0x40474A, 0x252D2F, 0x81513E
		p.glass, p.duneLight, p.duneDark = 0x4A6971, 0xCB985C, 0xA76C42
		p.saltVein, p.copper, p.cream = 0xE0D4B3, 0xC8783D, 0xE3CDA2
	end
	return p
end
function K.build(t: any, quad, block)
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
	for i, s in ipairs(t.sectors) do
		if i > 1 then
			table.insert(breaks, s[1])
		end
	end
	local function noise(i)
		return math.sin(12.9898 * i + id * 71.53) * 43758.5453 % 1
	end
	local function natural(zone)
		return zone == "Plain" or zone == "Rift" or (zone == "Tunnel" and id ~= 2)
	end
	local function bay(zone)
		return zone == "Carrier" or zone == "Tunnel"
	end
	-- A sampled section is ordered from the driving edge to the surrounding basin.
	-- Both ends of adjacent panels call this same function, including at district seams.
	local function profile(p, d, w, s)
		local f = d % L
		local zone, _, to = t.zone(f)
		local x = f * 0.017 + s * 4
		local rough = math.sin(7.3 * x) * 0.44 + math.sin(1.75 * x) * 0.39 + math.sin(x * 4.46) * 0.17
		local ridge = 0
		for _, seg in ipairs(t.sectors) do
			if seg[2] == "Rift" or seg[2] == "Tunnel" then
				-- A short crest ahead of each transition makes the mouth readable at speed.
				local dist = math.abs(seg[1] - f)
				ridge = math.max(ridge, math.clamp(1 - dist / 175, 0, 1))
			end
		end
		local cliff = math.max(ridge, if zone == "Rift" or zone == "Tunnel" then math.clamp(to / 130, 0, 1) else 0)
		if id == 4 then
			-- Give the fork its own ravine instead of extruding a wall through it.
			local cut = if s == 1
				then (d > 2090 and d < 2940)
				else ((d > 4400 and d < 5570) or (d > 6660 and d < 7120) or (d > 7620 and d < 7970))
			if cut then
				local y = t.base(d, w * s)
				local function g(u, h)
					return vec(p.x - (w + u) * s * p.dz, y + h, p.z + (w + u) * s * p.dx)
				end
				return { g(0, 0), g(0.5, -2), g(1, -9), g(2, -28), g(8, -52), g(24, -63), g(48, 82 - y) }
			end
		end
		local radius = math.min(136, 0.85 / math.max(0.001, math.abs(p.curve)))
		local spread = math.clamp(radius - w, 58, 99)
		local y = t.height(d, w * s)
		local h = math.min(102, 53 + 30 * cliff + 26 * rough)
		local function node(u, alt)
			return vec(p.x - s * (u + w) * p.dz, alt, p.z + s * (u + w) * p.dx)
		end
		return {
			node(0, y),
			node(3 + rough, y + 1.6 + 0.4 * rough),
			node(12 + 4 * rough, y + 3 + cliff * h * 0.35 + rough * 1.6),
			node(24 + 7 * rough, y + 4 + cliff * h * 0.42 + 2.5 * rough),
			node(35 + 10 * rough, y + 6 + cliff * h + 5 * rough),
			node(spread, y + 12 + cliff * h * 0.8 + 9 * rough),
			node(spread + 10, if id == 4 then y - 30 else 82),
		}
	end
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
		local zone = t.zone((d + e) * 0.5)
		local surface = if natural(zone) then "path" elseif zone == "Carrier" then "panel" else "tarmac"
		if t.surface((d + e) / 2)[1] == "빙판" then
			surface = "ice"
		end
		if id == 4 then
			if t.surface((d + e) * 0.5)[1] == "염전" then
				surface = "salt"
			elseif zone == "Highway" then
				surface = "asphalt"
			elseif zone == "Rift" then
				surface = "asphalt"
			end
		end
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
			band(surface, -ha, l, -hb, l, 0, 0, "floor")
			band(surface, r, ha, r, hb, 0, 0, "floor")
			if not gap then
				band("steel", l, l + 1.5, l, l + 1.5, 0, 0, "floor")
				band("steel", r - 1.5, r, r - 1.5, r, 0, 0, "floor")
				band(surface, l + 1.5, r - 1.5, l + 1.5, r - 1.5, 0, 0, "floor")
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
				band(surface, ha * l, ha * r, hb * l, hb * r, 0, 0, "floor")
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
			if zone ~= "Bridge" then
				local u, v = profile(a, d, ha, s), profile(b, e, hb, s)
				local function sew(c, k, tag)
					local aa, bb, cc, dd = u[k], v[k], v[k + 1], u[k + 1]
					if s < 0 then
						aa, bb, cc, dd = dd, cc, bb, aa
					end
					quad(c, aa, bb, cc, dd, tag)
				end
				local albedo = math.sin(0.012 * d + s)
				sew(if surface == "salt" then "chalk" elseif natural(zone) then "clay" else "steel", 1, "bank")
				sew(if natural(zone) then "field" else "panel", 2, "apron")
				sew(if zone == "Rift" then "ridge" elseif albedo > 0.7 then "dust" else "field", 3, "shelf")
				sew(
					if zone == "Rift" or bay(zone) then (if albedo > 0 then "rock" else "shale") else "clay",
					4,
					"bluff"
				)
				sew(if zone == "Rift" then "crown" else "field", 5, "outcrop")
				sew("clay", 6, "skirt")
				-- Follow the two real profiles. Never bridge the ravine used by a shortcut.
				if zone == "Rift" and u[5][2] - u[4][2] > 18 and v[5][2] - v[4][2] > 18 then
					local function ledge(chain, p, x, level, depth)
						local q, r = chain[4], chain[5]
						local ratio = level + math.sin(x * 0.013 + s) * 0.045
						return vec(
							q[1] + ratio * (r[1] - q[1]) + s * depth * p.dz,
							q[2] + ratio * (r[2] - q[2]),
							q[3] + ratio * (r[3] - q[3]) - s * depth * p.dx
						)
					end
					for _, level in ipairs({ 0.22, 0.58, 0.74 }) do
						local function vein(c, l, h, w1, w2)
							local aa, bb = ledge(u, a, d, l, w1), ledge(v, b, e, l, w1)
							local cc, dd = ledge(v, b, e, h, w2), ledge(u, a, d, h, w2)
							if s < 0 then
								aa, bb, cc, dd = dd, cc, bb, aa
							end
							quad(c, aa, bb, cc, dd, "strata")
						end
						vein("shale", level, level + 0.035, 0.05, 2.5)
						vein(if level == 0.58 then "crown" else "clay", level + 0.035, level + 0.065, 2.5, 0.05)
					end
				end
			end
			if natural(zone) then
				-- A cut into hardpan, with a pale racing line and buried reflectors, no bridge rail.
				edge(
					if jump then "jump" elseif math.floor(d / 46) % 4 == 0 then "sign" else "ridge",
					-1.28,
					0.085,
					-0.3,
					0.085,
					"curb"
				)
				edge("clay", -3.6, 0.062, -3.12, 0.062, "stripe")
				if not jump then
					local rut = math.sin(0.017 * d) * 1.1
					edge(
						if math.sin(0.009 * d + s) > 0.1 then "dust" else "field",
						-8 + rut,
						0.066,
						-6.6 + rut,
						0.066,
						"rut"
					)
					edge("field", -12, 0.069, -11.6, 0.069, "rut")
				end
			else
				local guard = if zone == "Carrier" then 1.65 else 3.15
				edge("steel", 0, 0, 0, guard - 0.55, "wall")
				edge(if jump then "jump" else "glow", 0, guard - 0.55, 0, guard, "rail")
				edge("sill", 0, guard, 0.9, guard, "cap")
				edge("sill", 0.9, guard, 0.9, -4, "outer")
				edge(if d % 46 < 23 then "paint" else "snow", -1.7, 0.055, 0, 0.055, "curb")
				edge("snow", -2.2, 0.08, -1.9, 0.08, "stripe")
				if not jump then
					edge("steel", -7, 0.06, -6.68, 0.06, "stripe")
					if zone == "Highway" and math.floor(d / 30) % 2 == 0 then
						band(
							"snow",
							ha * 0.35 * s,
							ha * 0.35 * s + 0.52,
							hb * 0.35 * s,
							hb * 0.35 * s + 0.52,
							0.08,
							0.08,
							"trim"
						)
					end
				end
			end
			if bay(zone) then
				local hangar = zone == "Carrier"
				local height = if hangar then 46 elseif id == 3 then 29 else 27
				local reach = if hangar then 19 else 5
				local elbow = if hangar then 13 else 7
				local casing = if hangar then "panel" elseif id == 2 then "sill" else "shale"
				local function bulkhead(c, u, y, r, z, tag)
					-- Normals face the player in the enclosed bore.
					edge(c, u, y, r, z, tag)
				end
				bulkhead(casing, reach, -5, reach, height - elbow, "liner")
				bulkhead(if hangar then "steel" else "rock", reach, height - elbow, reach - elbow, height, "haunch")
				if s == 1 then
					band(
						if hangar then "slit" else casing,
						ha + reach - elbow,
						-ha - reach + elbow,
						hb + reach - elbow,
						-hb - reach + elbow,
						height,
						height,
						"canopy"
					)
				end
				-- The far half width can vary independently, so close to the real centre.
				bulkhead("glow", reach - 0.14, 5.9, reach - 0.14, 6.38, "trim")
				bulkhead(
					if hangar then "lamp" else "glow",
					reach - elbow - 0.6,
					height - 0.22,
					reach - elbow - 2,
					height - 0.22,
					"trim"
				)
			end
		end
	end
	do
		local pos = 0
		local a = t.sample(0)
		while pos < L do
			while breaks[cut] and breaks[cut] - pos < 0.0001 do
				cut += 1
			end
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
						math.abs(mid[2] - (u[2] + v[2]) * 0.5) / 0.17,
						math.sqrt((mid[1] - (u[1] + v[1]) * 0.5) ^ 2 + (mid[3] - (u[3] + v[3]) * 0.5) ^ 2) / 0.36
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
	-- The tarmac has expansion joints; salt has broken mineral veins; the
	-- red rift gets a clean pale edge. Restrict overlays to safe, flat strips.
	if id == 4 then
		for d = 70, L - 80, 78 do
			local zone = t.zone(d)
			if zone == "Highway" then
				local w = math.min(t.half(d), t.half(d + 0.4)) - 3.2
				mark("seam", d, -w, d + 0.12, w, 0.125, 0.09)
			elseif zone == "Plain" and t.surface(d)[1] == "염전" and d % 1000 > 100 then
				local w = t.half(d)
				local x = (noise(d) - 0.5) * w
				mark("saltVein", d, x, d + 14, x + 6, 0.52, 0.095)
				mark("saltVein", d + 14, x + 6, d + 24, x + 3, 0.40, 0.095)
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
		for _, u in ipairs(if j.shortcut then { j.d } else { j.d, j.d + j.length }) do
			local p = t.sample(u)
			for _, sgn in ipairs({ -1, 1 }) do
				local s = j.side + sgn * (if id == 4 then 13.9 else j.width / 2 + 0.75)
				box(p, s, 12, 0, 1.2, 28, 1.2, "jump")
			end
			box(p, j.side, 30, 0, if id == 4 then 29 else j.width + 4, 1.6, 1.6, "jump")
		end
		if j.shortcut then
			if id == 4 then
				for i = -9, 9 do
					beacon(j.d + i * 22, 5, 8, "sign", 10)
				end
			end
			if id > 1 and id ~= 4 then
				local dir = math.sign(j.side)
				for i = -5, 8 do
					local s = dir * math.clamp((3 - i) * 2.4, -5, 5)
					beacon(j.d + i * 21, s, 8, "sign", 9)
				end
			end
			for i = 1, if id == 4 then 10 else 5 do
				local sideLane = j.side + math.sign(j.side) * (1 - i) * (if id == 4 then 1.35 else 2.3)
				beacon(j.d - 51 - i * 23, sideLane, 11, "jump", 10)
			end
		end
	end
	-- Slotted warning rails cover just the lateral travel of each machine.
	-- The three working environments have different lifting assemblies.
	for _, o in ipairs(t.movers) do
		local p, m = o.p, o.sign * o.mid
		local w = o.amp * 2 + 7
		local column = o.sign * (t.half(o.d) + 1.25)
		local shade = ({ "cargo", "panel", "hull", "cargo" })[id]
		box(p, column, 9, 0, 3, 23, 6, shade)
		box(p, column, 16, 0, 3.3, 1.8, 6.3, "hazard")
		box(p, m, 18, 0, w + 3, 2, 4, shade)
		box(p, m, 16.6, 0, w, 0.8, 1.6, "slit")
		box(p, m, 18, -2.1, w - 1, 0.45, 0.4, "lamp")
		for j = -2, 2 do
			local arm = m + j * o.amp * 0.41
			box(p, arm, 18, -2.4, 1.5, 2.2, 0.58, "steel", 0.42 * o.sign)
			mark("hazard", o.d - 8, arm - 1, o.d - 4, arm + 1, 1.6, 0.44)
		end
		if id == 1 or id == 4 then
			box(p, column, 24, -1, 6, 7, 7, "steel")
			box(p, m, 24, 0, w, 1.6, 1.8, "lamp", -0.21 * o.sign)
		elseif id == 2 then
			for k = -1, 1 do
				box(p, m + o.amp * k * 0.68, 23.4, 0, o.amp * 0.62, 8, 7, "cargo")
				box(p, m + o.amp * k * 0.68, 25, -3.52, o.amp * 0.51, 1, 0.3, "glow")
			end
		else
			for k = -1, 1 do
				box(p, column + k * 2, 19, 0, 2.8, 23 - 5 * k, 4, "ice", k * 0.19)
				box(p, column + k * 2, 21, -2.2, 0.48, 14, 0.6, "boost", k * 0.19)
			end
		end
		for _, dir in ipairs({ -1, 1 }) do
			local x = m + dir * w * 0.5
			mark("hazard", o.d - 41, x, o.d + 6, x, 0.68, 0.29)
		end
		for k = 1, 4 do
			beacon(o.d - 49 - k * 19, -o.sign * math.min(9, t.half(o.d - 49 - k * 19) * 0.47), 8, "sign", 9)
		end
	end
	-- Splitter islands and aperture frame follow the same banked cross sections as the pilot.
	for _, l in ipairs(t.lanes) do
		local x = l.side
		local idiv = 13.6 * l.sign
		local c = l.color
		if l.point then
			-- Generate the same banked channel the pilot samples. Recessed lamps
			-- continue between each of the ribs in the spillway.
			local tunnel = l.kind == "Gate"
			local w = if tunnel then 11 else 12
			local n = if tunnel then 54 else 42
			local function v(p, u, h)
				-- Feather the bypass bank into the main road at each mouth.
				local slope = math.max(0, 1 - p.mix * 6) * t.bank(l.from)
					+ math.max(0, 1 - (1 - p.mix) * 6) * t.bank(l.to)
				return vec(p.x - p.dz * u, p.y + h + slope * u, p.z + p.dx * u)
			end
			for i = 0, n - 1 do
				local a, b = l.point(i / n), l.point((i + 1) / n)
				a.mix, b.mix = i / n, (i + 1) / n
				local function sew(c, r, h, x, y, tag)
					quad(c, v(a, r, h), v(b, r, h), v(b, x, y), v(a, x, y), tag)
				end
				sew(if tunnel then "panel" else "dust", -w, 0, w, 0, "bypass")
				for _, s in ipairs({ -1, 1 }) do
					local z = w * s
					sew(l.color, z - s, 0.14, z, 0.14, "trim")
					if i >= 5 and i < n - 8 then
						sew("shale", z, 0, z + 6 * s, -92, "shell")
						if tunnel and i >= 9 and i < n - 7 then
							sew("steel", z, 0, z, 10, "shell")
							sew("panel", z, 10, 0.62 * z, 15, "shell")
							if i % 3 == 0 then
								sew("glow", z, 4, z, 4.55, "shell")
							end
						elseif not tunnel and i >= 8 and i < n - 12 then
							local rise = 18 + 16 * noise(i + s)
							sew("rock", z, 0, z + s * 3, rise, "shell")
							sew("ridge", z + s * 3, rise, z + s * 7, rise + 2, "shell")
						end
					end
				end
				if tunnel and i >= 9 and i < n - 8 then
					sew("sill", w * 0.62, 15, -w * 0.62, 15, "shell")
					if i % 4 == 1 then
						block("lamp", a.x, a.y + 14.6, a.z, 12, 0.62, 1.6, math.atan2(-a.dx, -a.dz), 0)
					end
				end
			end
			for i = 0, 3 do
				local d = l.from + 16 * i
				local p = t.sample(d + 8)
				box(p, 13.6 * l.sign, 2, 0, 1.65, 4.4, 16, "panel")
				box(p, 13.6 * l.sign, 4.3, 0, 1.7, 0.48, 16, l.color)
			end
		else
			local length = l.to - l.from - 130
			local n = math.ceil(length / 27)
			for j = 0, n - 1 do
				local a = l.from + j * length / n
				local b = l.from + (j + 1) * length / n
				local pt = t.sample((a + b) * 0.5)
				local len = (b - a) * (1 - idiv * pt.curve)
				box(pt, idiv, 1.85, 0, 1.65, 4.35, len + 0.13, "panel")
				box(pt, idiv, 4, 0, 1.73, 0.55, len + 0.15, c)
				mark(c, a, x - 8, b, x - 8, 0.59, 0.35)
				mark(c, a, x + 8, b, x + 8, 0.59, 0.35)
				if j % 3 == 1 then
					beacon(a, x, 12, c, 14)
				end
				if l.kind == "Hidden" and (j < 3 or j >= n - 2) then
					box(pt, idiv, 7, 0, 2.1, 14.6, len + 0.2, if id == 2 then "steel" else "rock")
					box(
						pt,
						x,
						15.4,
						0,
						22,
						2.7,
						(b - a) * (1 - x * pt.curve) + 0.9,
						if id == 3 then "snow" elseif id == 2 then "panel" else "shale"
					)
					box(pt, x, 13.8, 0, 13, 0.4, 1.3, "lamp")
				end
			end
		end
		local entry = t.sample(l.from)
		for _, edgeSign in ipairs({ -1, 1 }) do
			box(entry, x + edgeSign * 10.5, 7, 0, 1.55, 16, 4, "sill")
			box(entry, x + edgeSign * 10.5, 6.6, -2.2, 0.68, 12, 0.46, c)
		end
		box(entry, x, 14.2, 0, 23, 2.8, 3, "panel")
		if l.kind ~= "Gate" then
			for k = -2, 2 do
				box(entry, x + 3.45 * k, 14, -1.8, 2.2, 1.2, 0.64, c, 0.33 * l.sign)
			end
		end
		for j = 1, if l.kind == "Hidden" then 1 else 5 do
			beacon(l.from - 19 * j, x - l.sign * (j - 1) * 2, 9, c, 12)
		end
		for j = 1, 5 do
			local d = l.to - 130 + 22 * j
			local u = (l.to - d) / 130
			beacon(d, x * u * u * (3 - 2 * u), 8, c, 10)
		end
	end
	-- The main road continues beneath these amber navigation hoops.
	local branch = t.branch
	for i = 1, 8 do
		local p = branch.point(branch.span * (i - 0.25) / 8.5)
		local radius = branch.limit + 4.5
		local n = 12
		for j = 0, n - 1 do
			local theta = 2 * math.pi * j / n
			local m = radius * math.cos(theta)
			local y = radius * math.sin(theta)
			block(
				if j % 3 == 0 then "sign" else "jump",
				p.x - m * p.dz,
				p.y + y + 2.6,
				p.z + m * p.dx,
				(if j % 3 == 0 then 1.75 else 0.85),
				radius * 2 * math.tan(math.pi / n) + 0.04,
				1.6,
				math.atan2(-p.dx, -p.dz),
				theta
			)
		end
	end
	-- Eight-sided impact columns with red warning stripes, cap beacons and
	-- a triangular approach stencil. Physics uses the circumscribed radius.
	for _, post in ipairs(t.posts) do
		local p = t.sample(post.d)
		local y = t.height(post.d, post.side)
		local x, z = p.x - post.side * p.dz, p.z + post.side * p.dx
		local zone = t.zone(post.d)
		local function cylinder(key, lo, hi, r)
			local function pt(k, h)
				local angle = k * math.pi / 4
				local radius = r
				if zone == "Plain" or zone == "Rift" then
					local taper = math.clamp((h - 4.4) / (post.height - 4.4), 0, 1)
					radius *= 1 - taper * (0.21 + 0.37 * noise(k % 8 + post.d))
				end
				return vec(x + math.sin(angle) * radius, y + h, z + math.cos(angle) * radius)
			end
			for i = 0, 7 do
				quad(key, pt(i, lo), pt(i, hi), pt(i + 1, hi), pt(i + 1, lo), "pillar")
				if hi == post.height then
					local top = vec(x, y + hi, z)
					quad(key, pt(i + 1, hi), pt(i, hi), top, top, "plate")
				end
			end
		end
		local hue = if zone == "Carrier" then "cargo" elseif natural(zone) then "shale" else "sill"
		cylinder(hue, -3, post.height, post.radius)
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
		if
			not (id == 4 and ((d > 2120 and d < 2920 and k < 0) or (d > 4400 and d < 5550 and k > 0)))
			and math.abs(k) > 0.002
			and t.zone(d) ~= "Tunnel"
		then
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
	do
		local j = 0

		local p = t.sample(L * j / 12)
		local w = t.half(L * j / 12)
		for _, s in ipairs({ -1, 1 }) do
			box(p, s * (w + 5), 11, 0, 7, 30, 8, "sill")
			box(p, s * (w + 4), 23, 0, 6, 11, 9, "paint", 0.23 * s)
			box(p, s * (w + 1), 21, 0, 0.8, 11, 9.5, "glow", 0.23 * s)
		end
		do
			box(p, 0, 27, 0, w * 2 + 15, 6, 7, "sill")
			box(p, 0, 24, 0, w * 2, 1, 7, "glow")
			for x = -2, 2 do
				box(p, x * 6, 27, -3.65, 4.7, 2, 0.42, "sign")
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
	if id == 4 then
		-- Three numbered timing gantries spanning the open sections, outside ramp approaches.
		for _, d in ipairs({ 1240, 3680, 5880 }) do
			local p = t.sample(d)
			local reach = t.half(d) + 10
			for _, sign in ipairs({ -1, 1 }) do
				local x = sign * reach
				box(p, x, 11, 0, 7, 61, 10, "steel")
				box(p, x, 21, -5.4, 4, 35, 1, "copper")
				box(p, x, 25, -6, 1.3, 20, 0.6, "lamp")
				box(p, x, 41, 0, 11, 7, 13, "hull")
				box(p, x, 50, 0, 1, 15, 1, "panel")
				box(p, x, 58, 0, 1.6, 1.6, 1.6, "hazard")
				box(p, sign * (reach - 6), 35, 0, 3, 17, 5, "panel", -sign * 0.81)
			end
			box(p, 0, 42, 0, 2 * reach, 7, 7, "panel")
			box(p, 0, 46, 0, 2 * reach, 0.8, 8, "copper")
			box(p, 0, 38.3, 0, 2 * reach, 0.6, 1.6, "glow")
			box(p, 0, 42, -4.1, 57, 7, 1, "board")
			for _, s in ipairs({ -1, 1 }) do
				for j = 1, 4 do
					box(p, (30 + j * 2.2) * s, 42, -3.85, 1.1, 5.2, 0.5, "lamp", s * 0.43)
				end
			end
		end
		-- Original Saffron port: low loading halls alternate with taller
		-- service towers, tapering facades and recessed observation windows.
		for _, sign in ipairs({ -1, 1 }) do
			for j = 0, 8 do
				local d = (j * 104 - 184) % L
				local p = t.sample(d)
				local x = (t.half(d) + 54 + noise(d) * 15) * sign
				local tall = (j + (if sign == 1 then 1 else 0)) % 3 == 1
				local h = if tall then 70 + noise(d) * 24 else 30 + noise(d) * 20
				box(p, x, h / 2 - 24, 0, 63, h + 48, 82, "oxide")
				box(p, x, h * 0.5, 0, 62, h * 0.8, 77, "hull")
				box(p, x, h - 3, 0, 66, 8, 80, "panel")
				box(p, x, h + 3, 0, 56, 5, 72, "copper")
				box(p, x - sign * 31.4, h * 0.63, 0, 0.8, 8, 62, "slit")
				box(p, x - sign * 31.9, h * 0.63, 0, 0.55, 5, 59, "glass")
				box(p, x - sign * 32.4, h * 0.63 - 3.7, 0, 0.5, 0.66, 59, "glow")
				box(p, x - 33 * sign, 17, 0, 10, 3, 64, "panel", -sign * 0.16)
				box(p, x - 31.6 * sign, 5, 0, 0.7, 12, 32, "slit")
				for _, s in ipairs({ -1, 1 }) do
					box(p, x - 32 * sign, 9, s * 28, 3, 19, 5, "steel")
				end
				if tall then
					box(p, x, h + 13, 0, 28, 22, 36, "panel")
					box(p, x - sign * 14.5, h + 16, 0, 0.7, 6, 31, "glass")
					box(p, x, h + 37, 0, 2.5, 28, 2.5, "steel")
					box(p, x, h + 52, 0, 3, 3, 3, "hazard")
				end
			end
		end
		-- Covered transit gate: broad industrial ribbed canopy on the port
		-- straight, no change to track geometry or collision envelope.
		for n = 0, 7 do
			local d = 765 + n * 28
			local p = t.sample(d)
			local w = t.half(d)
			local h = 38
			for _, sign in ipairs({ -1, 1 }) do
				box(p, sign * (w + 8), 14, 0, 5, 36, 8, "panel")
				box(p, sign * (w + 4), 28, 0, 4.5, 27, 8, "steel", sign * 0.48)
				box(p, sign * (w + 2), 20, -4.5, 1.2, 13, 0.5, "lamp")
			end
			box(p, 0, h + 1.5, 0, 2 * (w + 8), 5, 8, "panel")
			box(p, 0, h - 1.1, -1.4, 2 * w - 16, 0.62, 1.6, "glow")
			if n < 7 then
				-- Contiguous dark roof, with the bright ribs below it.
				local q = t.sample(d + 28)
				local w2 = t.half(d + 28)
				quad(
					"sill",
					side(p, w + 7, h + 3),
					side(q, w2 + 7, h + 3),
					side(q, -w2 - 7, h + 3),
					side(p, -w - 7, h + 3),
					"shell"
				)
			end
		end
		-- Three solar receivers rise above the salt pans. Segmented,
		-- luminous annuli are static and cost no per-frame transforms.
		for k, d in ipairs({ 1190, 3690, 6010 }) do
			local p = t.sample(d)
			local sign = if k == 2 then 1 else -1
			local x = (t.half(d) + 146) * sign
			box(p, x, 28, 0, 34, 236, 34, "rock")
			box(p, x, 129, 0, 40, 24, 40, "panel")
			box(p, x, 142, 0, 42, 5, 42, "lamp")
			for i = 0, 15 do
				local a = i * math.pi / 8
				local r = if i % 4 == 0 then 59 else 56
				box(p, x + r * math.cos(a), 142 + r * math.sin(a), 0, 12, 22, 9, "hull", a)
				box(p, x + 50 * math.cos(a), 142 + 50 * math.sin(a), -4, 3, 18, 2, "glow", a)
			end
			for j = -3, 3 do
				local q = t.sample(d + j * 58)
				local offset = sign * (t.half(d + j * 58) + 33)
				box(q, offset, 8, 0, 3, 42, 4, "steel")
				box(q, offset, 28, 0, 40, 2.5, 38, "panel", -sign * 0.48)
				box(q, offset - 17 * sign, 37, 0, 2.7, 2.7, 38, "glow")
			end
		end
		-- Sandstone bridges on the outside of the fork envelopes.
		for _, d in ipairs({ 3080, 3260, 7290, 7540 }) do
			local p = t.sample(d)
			local w = t.half(d)
			for _, s in ipairs({ -1, 1 }) do
				box(p, s * (w + 18), 16, 0, 17, 88, 34, "rock", s * 0.14)
				box(p, s * (w + 15), 34, 0, 19, 6, 36, "clay", s * 0.14)
			end
			for j = -3, 3 do
				box(
					p,
					j * (w + 15) / 3,
					50 + 8 * math.cos(j * 0.5),
					0,
					(w + 15) * 0.48,
					20 + noise(j + d) * 9,
					24 + noise(d * j) * 14,
					if j % 2 == 0 then "clay" else "rock",
					j * 0.12
				)
			end
		end
		-- Striated fins and low wind-cut dunes mark transitions without props on the line.
		for _, range in ipairs({ { 1020, 1970 }, { 3340, 4350 }, { 5670, 6540 } }) do
			for d = range[1], range[2], 74 do
				local p = t.sample(d)
				local x = t.half(d) + 78 + noise(d) * 24
				local h = 20 + noise(d * 7) * 35
				box(p, x, h / 2 - 25, 0, 22, h + 50, 36, "clay", -0.23)
				box(p, x + 5, h - 3, 0, 24, 7, 39, "crown", -0.23)
			end
		end
	else
		-- The short exit viaduct is the only elevated road. Leave the lower
		-- ice course clear at the crossing.
		for _, seg in ipairs(t.sectors) do
			local zone = seg[2]
			local startAt = seg[1]
			local _, _, len = t.zone(startAt)
			if zone == "Bridge" then
				for d = startAt + 48, startAt + len - 25, 138 do
					local p = t.sample(d)
					if not nearFlight(d) and (id ~= 3 or math.abs(p.z) > 95) then
						box(p, 0, -(p.y - 80) * 0.5, 0, 14, p.y - 80, 19, "steel")
						box(p, 0, -8, 0, t.half(d) * 1.6, 10, 22, "sill")
					end
				end
			elseif bay(zone) then
				local ship = zone == "Carrier"
				local count = math.floor(len / (if ship then 56 else 72))
				local h = if ship then 46 elseif id == 3 then 29 else 27
				for i = 0, count do
					local d = startAt + len * i / count
					local p = t.sample(d)
					local w = t.half(d)
					local rim = if i == 0 or i == count then "lamp" else "glow"
					box(p, 0, h - 1, 0, 2 * w + 10, 3, 4, "steel")
					box(p, 0, h - 2.6, 0, w * 1.4, 0.53, 1.7, rim)
					for _, s in ipairs({ -1, 1 }) do
						box(p, s * (w + 3), h * 0.41, 0, 3, h * 0.95, 4, if ship then "hull" else "steel")
						box(p, s * (w + 1.4), h * 0.42, 0, 0.44, h * 0.56, 1.6, rim)
						box(p, s * (w + 0.8), h - 5, 0, 3, 14, 5, "panel", s * 0.77)
						if ship and i < count then
							-- The view through each rib reveals individual cargo bays.
							local q = t.sample(d + 0.46 * len / count)
							local m = t.half(d + 0.46 * len / count)
							for j = 0, (if (i + s) % 3 == 0 then 2 else 1) do
								box(
									q,
									s * (m + 10),
									4 + 8 * j,
									0,
									11,
									7.8,
									25,
									if j == 0 then "steel" elseif i % 2 == 0 then "cargo" else "hull"
								)
								box(q, s * (m + 4.36), 4 + 8 * j, 0, 0.32, 4, 23, "panel")
								box(q, s * (m + 4.12), 5 + 8 * j, 7, 0.22, 0.8, 5, "lamp")
							end
							box(q, s * (m + 12), 29, 0, 10, 4, 46, "slit")
							box(q, s * (m + 6.8), 29, 0, 0.5, 1.6, 44, "glow")
						end
					end
				end
				if ship then
					-- Broad stepped bows, outboard thruster housings, command towers
					-- and an armoured cargo aperture at both ends of the carrier.
					for _, e in ipairs({ 0, 1 }) do
						local d = startAt + len * e
						local p = t.sample(d)
						local w = t.half(d)
						local sign = 1 - 2 * e
						for _, s in ipairs({ -1, 1 }) do
							local m = w + 8
							box(p, s * (m + 49), 23, sign * 7, 98, 74, 22, "panel", -0.095 * s)
							box(p, s * (m + 108), 22, sign * 11, 41, 46, 32, "hull", 0.28 * s)
							box(p, s * (m + 72), 9, sign * 6, 114, 9, 32, "steel")
							box(p, s * (m + 57), 22, -sign * 6, 98, 4, 8, "cargo")
							box(p, s * (m + 59), 25, -sign * 10.1, 94, 1.6, 0.8, "lamp")
							for i = 1, 4 do
								box(p, s * (m + 18 * i), 41, -sign * 6, 14, 16, 8, "steel", s * 0.22)
								box(p, s * (m + 18 * i), 41, -sign * 10.2, 9, 3, 0.7, "slit")
							end
							box(p, s * (w + 3), 19, -sign * 2, 5, 46, 12, "sill")
							box(p, s * (w + 2), 19, -sign * 8, 2, 37, 0.6, "lamp")
						end
						box(p, 0, 54, sign * 5, 2 * w + 94, 19, 32, "hull")
						box(p, 0, 50, -sign * 12, w * 2 + 14, 6, 4, "slit")
						box(p, 0, 49, -sign * 14.3, w * 1.65, 1.5, 1, "glow")
						if e == 0 then
							box(p, 12, 76, 29, 32, 44, 41, "panel", 0.13)
							box(p, 9, 94, 29, 73, 13, 47, "hull")
							box(p, 9, 94, 5.2, 64, 6, 1, "slit")
							box(p, 9, 95, 4.55, 59, 1.5, 0.6, "glow")
							box(p, 1, 110, 31, 3, 25, 4, "steel")
							box(p, 1, 123, 31, 3.4, 2, 4.2, "hazard")
						end
					end
					for i = 1, 7 do
						local p = t.sample(startAt + len * i / 8)
						for _, s in ipairs({ -1, 1 }) do
							box(p, 98 * s, 26, 0, 85, 58, len / 6, "steel")
							box(p, 130 * s, 44, 0, 46, 21, len / 6, "panel", s * 0.28)
						end
						box(p, 0, 53, 0, 160, 14, len / 6, "panel")
					end
				end
			else
				local step = if zone == "Highway" then 83 elseif zone == "Rift" then 62 else 113
				for d = startAt + 35, startAt + len - 8, step do
					local p = t.sample(d)
					for _, s in ipairs({ -1, 1 }) do
						local w = t.half(d)
						if zone == "Highway" then
							box(p, s * (w + 5), 10, 0, 2, 28, 3, "panel", s * 0.21)
							box(p, s * (w + 1), 23, 0, 14, 1.8, 3, "steel")
							box(p, s * (w - 2), 22, 0, 7, 0.5, 2.5, "sign")
						elseif d > 195 and d < L - 160 then
							box(p, s * (w + 1), 2.1, 0, 0.92, 6, 1.18, "shale")
							box(p, s * (w + 1), 4.8, 0, 1.1, 1.56, 1.3, if zone == "Rift" then "lamp" else "glow")
						end
					end
				end
			end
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
		-- Sight lines before the fast sections. Marks on these silhouettes
		-- distinguish the copper mine, salt railway and glacial shelf.
		if id == 1 then
			for _, d in ipairs({ 370, 2100, 5250, 6870 }) do
				local p = t.sample(d)
				local sign = if p.curve >= 0 then -1 else 1
				for _, s in ipairs({ -1, 1 }) do
					box(p, sign * 72 + s * 10, 29, 0, 4, 91, 5, "steel", s * 0.21)
					box(p, sign * 72 + s * 10, 35, 0, 5, 6, 6, "cargo")
				end
				box(p, sign * 72, 76, 0, 33, 8, 19, "panel")
				box(p, sign * 72, 81, 0, 32, 1, 16, "lamp")
				box(p, sign * 51, 67, 0, 83, 6, 5, "cargo", sign * 0.08)
				box(p, sign * 22, 57, 0, 0.9, 14, 0.9, "panel")
				box(p, sign * 22, 49, 0, 11, 5, 6, "steel")
			end
		elseif id == 2 then
			for _, d in ipairs({ 1600, 5100, 6530, 7890 }) do
				local p = t.sample(d)
				local span = t.half(d) + 23
				for _, s in ipairs({ -1, 1 }) do
					box(p, s * span, 18, 0, 8, 65, 13, "panel")
					box(p, s * (span - 4), 22, 0, 1, 41, 3, "glow")
				end
				box(p, 0, 51, 0, span * 3.4, 5, 18, "steel")
				for j = -2, 2 do
					box(p, j * 24, 59, 0, 23, 10, 12, "hull")
					box(p, j * 24, 60, -6.2, 20, 4, 0.55, "slit")
					box(p, j * 24, 57, -6.5, 22, 1, 0.35, "paint")
				end
			end
		else
			for _, d in ipairs({ 940, 2480, 3420, 7070, 8520, 9210 }) do
				local p = t.sample(d)
				local w = t.half(d)
				for _, s in ipairs({ -1, 1 }) do
					box(p, s * (w + 17), 17, 0, 13, 72, 19, "rock", s * 0.34)
					box(p, s * (w + 17), 17, 0, 13.2, 49, 12, "ridge", s * 0.34)
				end
				for j = -3, 3 do
					box(
						p,
						j * w * 0.365,
						49 + noise(j + d) * 10,
						0,
						w * 0.46,
						24,
						15 + noise(d * j) * 19,
						if j % 2 == 0 then "ridge" else "crown",
						j * 0.11
					)
				end
			end
		end
	end
	local floor = 89
	block("field", 0, floor - 12, 0, 5900, 24, 5900, 0, 0)
	local path = {}
	for i = 0, L, 24 do
		table.insert(path, t.sample(i))
	end
	for d = 0, branch.span, 24 do
		table.insert(path, branch.point(d))
	end
	for _, l in ipairs(t.lanes) do
		if l.point then
			for i = 0, 48 do
				table.insert(path, l.point(i / 48))
			end
		end
	end
	local w = if id == 4 then 66 else 44
	local function clear(x, z, r)
		for _, p in ipairs(path) do
			if (x - p.x) ^ 2 + (z - p.z) ^ 2 < (w + r + 28) ^ 2 then
				return false
			end
		end
		return true
	end
	if id == 4 then
		-- Low cost rolling erg. The same spatial bins protect the racing surface,
		-- including the spillway, while grading the dune field into the shoulders.
		local cells = {}
		local function register(p, width)
			local key = math.floor(p.x / 256) * 100 + math.floor(p.z / 256)
			cells[key] = cells[key] or {}
			table.insert(cells[key], { p.x, p.y, p.z, width })
		end
		for d = 0, L, 34 do
			register(t.sample(d), t.half(d) + 24)
		end
		for _, l in ipairs(t.lanes) do
			for j = 0, 40 do
				register(l.point(j / 40), 30)
			end
		end
		local function vertex(i, j)
			local x, z = i * 104 + 37 * (noise(i * 317 + j) - 0.5), j * 104 + 37 * (noise(j * 139 - i) - 0.5)
			local wave = 19 * math.sin(x * 0.009 + z * 0.006)
				+ 12 * math.sin(x * 0.013 - z * 0.009)
				+ 6 * noise(19 * i + j)
			local y = 122 + wave
			local nearY = 122
			local cap = math.huge
			local key = math.floor(x / 256) * 100 + math.floor(z / 256)
			local dist = 999
			for u = -1, 1 do
				for v = -1, 1 do
					local list = cells[key + 100 * u + v]
					if list then
						for _, p in ipairs(list) do
							local r = math.sqrt((x - p[1]) ^ 2 + (z - p[3]) ^ 2) - p[4]
							y = math.min(y, p[2] - 30 + 0.32 * math.max(0, r - 72))
							dist = math.min(dist, r)
						end
					end
				end
			end
			local influence = math.clamp(1 - math.max(0, dist) / 340, 0, 1)
			y = math.min(cap, y + (nearY - 30 - y) * influence)
			if math.abs(i) == 19 or math.abs(j) == 17 then
				y = floor - 1
			end
			return { x, math.max(floor - 0.7, y), z }, dist
		end
		local prev = {}
		for i = -19, 19 do
			local row = {}
			for j = -17, 17 do
				local p, dist = vertex(i, j)
				row[j] = p
				if i > -19 and j > -17 then
					local a, b, e = prev[j - 1], row[j - 1], prev[j]
					local tint = math.sin(i * 0.72 + j * 0.89) + math.sin(j * 0.4 - i * 0.62) * 0.45
					local key = if tint > 0.72 then "duneLight" elseif tint < -0.68 then "duneDark" else "sand"
					quad(key, a, b, p, e, if i % 2 == 0 and j % 2 == 0 and dist > 207 then "dune" else "drift")
				end
			end
			prev = row
		end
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
		if id == 4 then
			local m = floor + 0.38 * (h - floor)
			local taper = 0.31 + noise(x - z) * 0.38
			local shoulder = 0.72 + noise(x + z) * 0.06
			layer("shale", floor, m, r, r * shoulder, 0)
			layer("rock", m - 2, m + 10, r * shoulder, r * (shoulder - 0.03), 0)
			layer("clay", m + 9, h - 9, r * (shoulder - 0.03), r * taper, r * 0.08)
			layer("crown", h - 10, h + 3, r * (taper + 0.015), r * taper * 0.85, r * 0.08)
		elseif id == 1 then
			layer("rock", floor, h, r, r * 0.64, 0)
			layer("crown", h - 18, h + 3, r * 0.70, r * 0.68, 0)
			layer("sand", h * 0.5 - 16, h * 0.5, r * 0.87, r * 0.83, 0)
		else
			layer("rock", floor, h * 0.69, r, r * 0.48, 0)
			layer("crown", h * 0.58, h + 19, r * 0.61, r * 0.06, 0.38 * r)
		end
	end
	local density = if id == 4 then 85 elseif id == 2 then 102 else 166
	for i = 1, density do
		local p = t.sample(i * L / density)
		local r = if id == 2 then 28 + noise(11 * i) * 50 else 42 + noise(11 * i) * 143
		local d = (if i % 2 == 0 then 1 else -1) * (w + r + 39 + noise(4 * i) * 600)
		local x, z = p.x - d * p.dz, p.z + d * p.dx
		local h = math.max(132, p.y + noise(3 * i) * 220 - 23)
		local angle = noise(i) * 6.28
		if clear(x, z, r * 1.16) then
			if id == 2 and i % 3 ~= 0 then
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
-- One description for runtime instances, Blender and collision alignment probes.
-- Right, up and along offsets, then size, bank and optional animated group.
function K.rig(k)
	local out = {}
	local function box(mat, x, y, z, w, h, d, b, g, shape)
		table.insert(out, { mat, x, y, z, w, h, d, b or 0, g, shape })
	end
	local function pair(mat, x, y, z, w, h, d, b, g)
		for _, sign in ipairs({ -1, 1 }) do
			box(mat, x * sign, y, z, w, h, d, (b or 0) * sign, g)
		end
	end
	if k == 1 then
		box("steel", 0, 12, 0, 2, 10, 2)
		pair("cargo", 1.5, 11.4, 0, 0.8, 11, 3)
		box("slit", 0, 6.5, 0, 5.4, 3, 4.5)
		box("cargo", 0, 3.1, 0.7, 6.7, 5, 4.8)
		pair("paint", 3.18, 3.3, -1.4, 0.63, 4.5, 3.1, 0.1)
		box("slit", 0, 3.2, -2, 5.9, 3.9, 0.5)
		box("hazard", 0, 5.1, -2.5, 6.5, 0.65, 1)
		for j = -2, 2 do
			box("lamp", j * 1.41, 1, -3, 1, 1.4, 2)
		end
	elseif k == 2 then
		box("sill", 0, 2, 0, 7.2, 2.3, 7)
		box("cargo", 0, 4, -1.9, 6, 3, 3.4)
		box("slit", 0, 4.4, -3.69, 5.4, 1.5, 0.3)
		box("paint", 0, 5.8, -2, 6.8, 0.6, 3.6)
		box("steel", 0, 4, 2, 7.2, 3.5, 4.2)
		for i = -1, 1 do
			pair("slit", 3.5, 1.5, i * 2.7, 1.15, 2.85, 2.43)
		end
		pair("sign", 2, 2.5, -3.6, 1.46, 0.62, 0.4)
		pair("lamp", 2, 6.5, -2, 0.85, 0.85, 1, 0, "flash")
	elseif k == 3 then
		box("shale", 0, 4, 0, 6.7, 7, 6, 0.4, "rock")
		box("rock", 0.4, 4.3, -0.5, 5.6, 6.4, 6.4, -0.35, "rock")
		pair("clay", 2.25, 2, -0.9, 3.3, 3.7, 4, 0.48, "rock")
		box("hazard", 0, 0.24, 0, 8, 0.16, 7, 0, "warning")
	elseif k == 4 then
		box("panel", 0, 3.6, 0, 6.3, 4.3, 8)
		box("cargo", 0, 5.5, 0.8, 7, 2.7, 6.2)
		box("slit", 0, 4, -4.06, 5.9, 1.8, 0.4)
		pair("hull", 3.52, 2.5, 0, 1.67, 2.5, 8, -0.12)
		pair("glow", 3.52, 2.5, -4, 1.1, 1.4, 0.51)
		pair("boost", 3.52, 1, 0, 1, 0.8, 5.3)
		pair("lamp", 2.6, 5.92, -2.4, 0.6, 1.7, 0.5)
		for i = -1, 1 do
			box("steel", i * 2, 5.7, -2.35, 0.44, 2.4, 0.25)
		end
	elseif k == 5 or k == 10 then
		local w = if k == 10 then 21 else 9
		box("panel", 0, 5.25, 0, w, 11, 1.3)
		for i = 1, 4 do
			box("steel", 0, i * 2.1, 0, w - 0.6, 1.74, 1.68)
		end
		pair("slit", w * 0.4, 5, 0, 0.7, 11, 2.1)
		box("hazard", 0, 1, 0, w, 1.2, 2.4)
		for i = -2, 2 do
			box("lamp", i * w / 5, 1, -1.3, w * 0.08, 1.15, 0.26, -0.42)
		end
		box("hazard", 0, 5.3, -0.97, w * 0.52, 0.78, 0.45)
		if k == 10 then
			box("energy", 0, 13.6, -1.7, 19, 0.72, 0.8, 0, "light")
		end
	elseif k == 6 then
		box("sill", 0, 11, 0.9, 1.5, 11, 2)
		for j = 0, 7 do
			local a = j * math.pi / 4
			box("hull", math.cos(a) * 2.86, 5 + math.sin(a) * 2.86, 0, 4.35, 1.43, 2.7, a + 0.2, "rotor")
			box("hazard", math.cos(a) * 4.63, 5 + math.sin(a) * 4.63, -1.35, 0.8, 1.5, 0.4, a + 0.2, "rotor")
		end
		box("steel", 0, 5, 0, 4, 4, 4, 0, "rotor")
		box("glow", 0, 5, -2.2, 2, 2, 0.52, 0, "rotor")
	elseif k == 7 then
		box("ice", 0, 7, 0, 5, 12, 5.2, 0.12)
		pair("snow", 2, 6, 0, 2.8, 11.8, 3.6, 0.22)
		pair("boost", 1.75, 7, -2.1, 0.48, 8.4, 1, 0.12)
		box("snow", 0, 1, 0, 1.4, 2.4, 2.6)
		box("hazard", 0, 0.24, 0, 8, 0.16, 7, 0, "warning")
	elseif k == 8 then
		box("ice", 0, 5, 0, 8.1, 10.6, 5)
		box("steel", 0, 1, 0, 9, 0.95, 6)
		box("hazard", 0, 2, 0, 8.6, 0.68, 5.8)
		for i = -2, 2 do
			box(if i % 2 == 0 then "snow" else "hull", i * 1.58, 7, -2, 1.64, 8 + 3 * math.cos(i * 4), 2.45, 0.072 * i)
		end
		pair("glow", 2.3, 7, -3.28, 0.33, 5.3, 0.5, 0.18)
	elseif k == 9 then
		box("sill", 0, 0.22, 0, 9, 0.45, 7, 0, "fixed")
		for i = -2, 2 do
			box("hazard", i * 1.65, 0.51, 0, 0.83, 0.4, 5, 0, "warning")
		end
		for j = 1, 9 do
			box(
				if j % 2 == 0 then "snow" else "boost",
				3.1 * math.sin(5 * j),
				j,
				2 * math.cos(j * 2),
				4,
				5.3,
				4,
				0.22 * j,
				"steam",
				"Ball"
			)
		end
	end
	return out
end
function K.pose(t, o, v, age)
	local c, x, y, z, b, g = v[1], v[2], v[3], v[4], v[8], v[9]
	local lift, side, alpha = 0, o.side, 0
	if o.style == 10 then
		local open, left, f = t.shutter(age)
		if g == "light" then
			c = if not open then "hazard" elseif left < 1.5 then "lamp" else "energy"
		else
			lift = f * 12
		end
	else
		lift = t.lift(o, age)
		side = t.slide(o, age)
		if g == "warning" or g == "fixed" then
			if g == "warning" then
				alpha = if lift < 3 then 0.05 else 0.42 + 0.23 * math.sin(age * 13)
			end
			lift = 0
		elseif g == "steam" then
			alpha = if lift > 3 then 1 else 0.44 + 0.12 * math.cos(age * 12 + x)
			y = 1.9 + (y + age * 10) % 10
			lift = 0
		elseif g == "flash" then
			alpha = 0.3 + 0.27 * math.sin(age * 13)
		elseif g == "rotor" or g == "rock" then
			local a = if g == "rotor" then age * 3.2 else lift * 0.185
			local h = if g == "rotor" then 5 else 4
			x, y = x * math.cos(a) - (y - h) * math.sin(a), h + (y - h) * math.cos(a) + x * math.sin(a)
			b += a
		end
	end
	local p = o.p
	local s = side + x
	return c,
		p.x - p.dz * s + p.dx * z,
		p.y + o.grade * s + y + lift,
		p.z + p.dx * s + p.dz * z,
		math.atan2(-p.dx, -p.dz),
		b,
		alpha
end

return K
