-- Geometry contract: XZ course in studs, increasing ordered arc distance. Render and solver share rails.
local Track = {}
function Track.build(width)
	local pts = {}
	local function pt(x, z)
		table.insert(pts, { x = x, z = z })
	end
	pt(0, 0)
	local poly = {
		{ 0, 0, 0 },
		{ 180, 0, 65 },
		{ 238, 125, 53 },
		{ 165, 260, 60 },
		{ -20, 245, 65 },
		{ -66, 152, 32 },
		{
			-185,
			151,
			36,
		},
		{
			-225,
			0,
			68,
		},
	}
	for i = 2, #poly do
		local p, a, b = poly[i], poly[i - 1], poly[i % #poly + 1]
		local function trim(q)
			local x, z = q[1] - p[1], q[2] - p[2]
			local d = math.sqrt(x * x + z * z)
			return p[1] + p[3] * x / d, p[2] + p[3] * z / d
		end
		local ax, az = trim(a)
		local bx, bz = trim(b)
		for k = 0, 8 do
			local t = k / 8
			local j = 1 - t
			pt(j * j * ax + 2 * t * j * p[1] + t * t * bx, j * j * az + 2 * t * j * p[2] + t * t * bz)
		end
	end
	local segs, rails, gates = {}, {}, {}
	local total = 0
	for i, a in ipairs(pts) do
		local b = pts[i % #pts + 1]
		local dx, dz = b.x - a.x, b.z - a.z
		local len = math.sqrt(dx * dx + dz * dz)
		a.s = total
		segs[i] = { a = a, b = b, dx = dx / len, dz = dz / len, len = len, s = total }
		total += len
	end
	-- An up-ramp, short crest and descent. No flight input.
	for _, p in ipairs(pts) do
		p.y = 3 + math.clamp(math.min((p.s - total * 0.15) * 0.17, (total * 0.46 - p.s) * 0.24), 0, 18)
	end
	for i, p in ipairs(pts) do
		local prev, cur = segs[(i - 2) % #pts + 1], segs[i]
		local nx, nz = -(prev.dz + cur.dz), prev.dx + cur.dx
		local k = width / (nx * -cur.dz + nz * cur.dx)
		p.lx = p.x + nx * k
		p.lz = p.z + nz * k
		p.rx = p.x - nx * k
		p.rz = p.z - nz * k
	end
	for _, s in ipairs(segs) do
		for _, side in ipairs({ "l", "r" }) do
			local ax, az = s.a[side .. "x"], s.a[side .. "z"]
			local bx, bz = s.b[side .. "x"], s.b[side .. "z"]
			table.insert(
				rails,
				{ ax = ax, az = az, bx = bx, bz = bz, ay = s.a.y, by = s.b.y, inside = if side == "l" then -1 else 1 }
			)
		end
	end
	local function nearest(x, z)
		local best, bestT, dist = nil, 0, math.huge
		for _, s in ipairs(segs) do
			local t = math.clamp((x - s.a.x) * s.dx + (z - s.a.z) * s.dz, 0, s.len)
			local d = (x - s.a.x - t * s.dx) ^ 2 + (z - s.a.z - t * s.dz) ^ 2
			if d < dist then
				best = s
				bestT = t
				dist = d
			end
		end
		return best, bestT, dist
	end
	local function sample(arc)
		arc = arc % total
		for _, s in ipairs(segs) do
			if arc <= s.s + s.len then
				local t = arc - s.s
				return {
					x = s.a.x + t * s.dx,
					z = s.a.z + t * s.dz,
					y = s.a.y + (s.b.y - s.a.y) * t / s.len,
					dx = s.dx,
					dz = s.dz,
					s = arc,
					w = width,
				}
			end
		end
		error("arc outside course")
	end
	for i = 1, 8 do
		gates[i] = sample(total * i / 8)
	end
	local function ground(x, z)
		local s, t, d = nearest(x, z)
		if d > (width + 2) ^ 2 then
			return nil
		end
		return s.a.y + (s.b.y - s.a.y) * t / s.len
	end
	-- Earliest continuous disc vs capsule contact (strip + its two rounded ends).
	local function sweep(x, z, dx, dz, r)
		local best, nx, nz = 1, 0, 0
		local vv = dx * dx + dz * dz

		for _, w in ipairs(rails) do
			if
				math.max(x, x + dx) + r < math.min(w.ax, w.bx)
				or math.min(x, x + dx) - r > math.max(w.ax, w.bx)
				or math.max(z, z + dz) + r < math.min(w.az, w.bz)
				or math.min(z, z + dz) - r > math.max(w.az, w.bz)
			then
				continue
			end
			local ax, az = w.bx - w.ax, w.bz - w.az
			local length = math.sqrt(ax * ax + az * az)
			ax /= length
			az /= length
			local px, pz = x - w.ax, z - w.az
			local normal = -az * px + ax * pz
			local vn = -az * dx + ax * dz
			-- Starting very near a seam can place us slightly inside its capsule.
			-- Push position out at t=0, never count that displacement as race travel.
			local proj = math.clamp(px * ax + pz * az, 0, length)
			local ox, oz = px - proj * ax, pz - proj * az
			local d = math.sqrt(ox * ox + oz * oz)
			if d < r - 1e-8 then
				local ix, iz = -az * (w.inside or 1), ax * (w.inside or 1)
				if d > 1e-7 then
					ix, iz = ox / d, oz / d
					if proj > 0 and proj < length and w.inside and normal * w.inside < 0 then
						ix, iz = -az * w.inside, ax * w.inside
					end
				end
				return w.ax + proj * ax + (r + 0.002) * ix, w.az + proj * az + (r + 0.002) * iz, ix, iz, true, 0
			end
			if vv < 1e-14 then
				continue
			end
			for _, sign in ipairs({ -1, 1 }) do
				if vn * sign >= -1e-9 then
					continue
				end
				local t = (r * sign - normal) / vn
				local a = (px + dx * t) * ax + (pz + dz * t) * az
				if t >= 0 and t < best and a >= 0 and a <= length then
					best = t
					nx = -az * sign
					nz = ax * sign
				end
			end
			for j = 0, 1 do
				local ex, ez = x - (w.ax + j * (w.bx - w.ax)), z - (w.az + j * (w.bz - w.az))
				local b = ex * dx + ez * dz
				local disc = b * b - vv * (ex * ex + ez * ez - r * r)
				if b < 0 and disc >= 0 then
					local t = (-b - math.sqrt(disc)) / vv
					if t >= 0 and t < best then
						best = t
						nx = (ex + dx * t) / r
						nz = (ez + dz * t) / r
					end
				end
			end
		end
		return x + dx * best + 0.002 * nx, z + dz * best + 0.002 * nz, nx, nz, best < 1, best
	end
	return {
		length = total,
		width = width,
		segments = segs,
		rails = rails,
		gates = gates,
		sample = sample,
		ground = ground,
		sweep = sweep,
		arcAt = function(x, z)
			local s, t = nearest(x, z)
			return s.s + t
		end,
	}
end
return Track
