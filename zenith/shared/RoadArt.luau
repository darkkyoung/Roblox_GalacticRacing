-- Zenith civil kit. All paint is projected onto the same triangles used by the
-- runtime renderer, including in the native fallback and at sharp crests.
local M = {}

function M.palette(art, theme)
	local p = table.clone(art.colors)
	local frost, city = theme == "Fjord", theme == "Metro"
	p.paving = if frost then { 63, 95, 120 } elseif city then { 32, 39, 59 } else { 87, 66, 65 }
	p.shortcut = if frost then { 105, 86, 74 } elseif city then { 97, 66, 56 } else { 123, 73, 47 }
	p.apron = if frost then { 35, 59, 90 } elseif city then { 17, 26, 47 } else { 48, 40, 49 }
	p.line = if frost then { 207, 241, 255 } elseif city then { 158, 188, 218 } else { 254, 227, 185 }
	p.reflector = if frost then { 55, 236, 255 } elseif city then { 27, 236, 243 } else { 59, 255, 216 }
	p.amber = { 255, 170, 50 }
	p.girder = if frost then { 62, 91, 126 } elseif city then { 89, 99, 139 } else { 126, 75, 54 }
	p.marque = if frost then { 118, 164, 233 } elseif city then { 176, 132, 233 } else { 225, 108, 42 }
	return p
end

local function lerp(a, b, t)
	return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end
local function raised(a, h)
	return { a[1], a[2] + h, a[3] }
end

-- Native alternatives store the face range they replace. The continuous
-- drivable deck always uses exact triangles, never tangent-aligned blocks.
local function quad(m, a, b, c, d, mat)
	local k = #m.v
	table.insert(m.v, a)
	table.insert(m.v, b)
	table.insert(m.v, c)
	table.insert(m.v, d)
	table.insert(m.faces, { k + 1, k + 2, k + 3, mat })
	table.insert(m.faces, { k + 1, k + 3, k + 4, mat })
	if m.strokes then
		table.insert(m.faces, { k + 3, k + 2, k + 1, mat })
		table.insert(m.faces, { k + 4, k + 3, k + 1, mat })
	end
end

local function bar(m, a, b, w, h, mat)
	local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
	local span = math.sqrt(dx * dx + dz * dz)
	local len = math.sqrt(span * span + dy * dy)
	if len < 0.01 then
		return
	end
	local rx, rz = if span < 0.001 then 1 else -dz / span, if span < 0.001 then 0 else dx / span
	local ux, uy, uz = -rz * dy / len, span / len, rx * dy / len
	local k = #m.v
	table.insert(m.strokes, { first = #m.faces + 1, a = a, b = b, width = w, depth = h, material = mat })
	for _, p in ipairs({ a, b }) do
		for i = 1, 4 do
			local u = if i == 1 or i == 4 then -w / 2 else w / 2
			local v = if i <= 2 then -h / 2 else h / 2
			table.insert(m.v, { p[1] + u * rx + v * ux, p[2] + v * uy, p[3] + u * rz + v * uz })
		end
	end
	local function face(i, j, n, o)
		table.insert(m.faces, { k + i, k + j, k + n, mat })
		table.insert(m.faces, { k + i, k + n, k + o, mat })
	end
	face(1, 2, 3, 4)
	face(5, 8, 7, 6)
	for i = 1, 4 do
		local n = i % 4 + 1
		face(i, i + 4, n + 4, n)
	end
end

function M.build(t)
	local deck = { v = {}, faces = {} }
	local shell = { v = {}, faces = {}, strokes = {} }
	local trim = { v = {}, faces = {}, strokes = {} }
	local function panel(a, b, c, d, mat, p, q, w, h)
		table.insert(
			shell.strokes,
			{ first = #shell.faces + 1, count = 4, a = p, b = q, width = w, depth = h, material = mat }
		)
		quad(shell, a, b, c, d, mat)
	end
	local function beam(a, b, w, h, mat)
		bar(trim, a, b, w, h, mat)
	end
	local rows = {}
	for _, lane in ipairs(t.mapPaths) do
		for _, p in ipairs(lane.rows) do
			local r = {}
			for side = -1, 1 do
				local x, z = p.x - p.dz * p.edge * side, p.z + p.dx * p.edge * side
				r[side] = { x, t.native(x, z) + 1.62 + p.lift - (if lane.cut then 0.13 else 0), z }
			end
			rows[p] = r
		end
	end
	-- Local paint coordinates are measured in studs along and across the lane.
	-- Matching the deck diagonal avoids a bilinear offset on twisting gradients.
	local function paint(lane, arc, side, y)
		local path = lane.rows
		local lo, hi = 1, #path - 1
		while lo < hi do
			local j = (lo + hi) // 2
			if path[j + 1].s < arc then
				lo = j + 1
			else
				hi = j
			end
		end
		local a, b = path[lo], path[lo + 1]
		local u = math.clamp((arc - a.s) / (b.s - a.s), 0, 1)
		local k = if side < 0 then -1 else 0
		local v = side / (a.edge + (b.edge - a.edge) * u) - k
		local p, r = rows[a][k], rows[b][k + 1]
		local q = if v > u then rows[a][k + 1] else rows[b][k]
		local x, z = 1 - math.max(u, v), math.min(u, v)
		local mid = math.abs(u - v)
		return {
			x * p[1] + mid * q[1] + z * r[1],
			x * p[2] + mid * q[2] + z * r[2] + (y or 0.12),
			x * p[3] + mid * q[3] + z * r[3],
		}
	end
	local function arrow(lane, arc, offset, width, len, mat)
		local tip = paint(lane, arc + len, offset)
		for d = -1, 1, 2 do
			beam(paint(lane, arc, offset + d * width), tip, 1.6, 0.16, mat)
		end
	end

	local theme = t.venue.theme
	local city = theme == "Metro"
	local frost = theme == "Fjord"
	for index, s in ipairs(t.ribbon) do
		local lane = if s.cut then t.sectors[s.i].cut else t.sectors[s.i].main
		local a, b = s.a, s.b
		local l, r = rows[a], rows[b]
		local mat = if s.cut then "shortcut" else "paving"
		local light = if s.cut then "amber" else "reflector"
		local bridge = s.kind == "Bridge"
		local canyon = s.kind == "Canyon"
		local u, v = a.s, b.s
		local function beat(spacing)
			return math.floor(u / spacing) ~= math.floor(v / spacing)
		end
		for side = -1, 0 do
			quad(deck, l[side], l[side + 1], r[side + 1], r[side], mat)
		end
		local sep = math.min(a.u, 1 - b.u)
		local joined = (s.cut and sep < 0.12)
		local turn = a.dx * b.dz - a.dz * b.dx
		for d = -1, 1, 2 do
			local function out(p, h, w)
				local e = rows[p][d]
				return { e[1] - p.dz * d * w, e[2] + h, e[3] + p.dx * d * w }
			end
			-- Keep the fork mouths open. Main and alternative paths have common
			-- tangents, so the shared centre is free of crossed rail segments.
			local shared = t.sectors[s.i].cut and (if s.cut then d < 0 or sep < 0.05 else d > 0)
			if not (shared and sep < 0.115) then
				-- The outer trim also closes the side of the raised road bed.
				-- Steep grades keep it shallow to avoid cutting across the lip.
				local slope = math.abs(l[d][2] - r[d][2]) / (v - u)
				local skirt = if slope > 0.14 then 0.11 elseif bridge then 1.6 else 3.4
				local axis = 0.10 - 0.5 * skirt * math.sqrt(1 + slope * slope)
				beam(out(a, axis, -1.85), out(b, axis, -1.85), 3.75, skirt, "apron")
				beam(
					out(a, 0.16, -1.65),
					out(b, 0.16, -1.65),
					if s.cut then 1.95 else 1.48,
					0.14,
					if s.cut or beat(176) then light else "line"
				)
			end

			if s.wall then
				local top = if canyon then (if frost then "glass" else "copper") elseif bridge then "apron" else "metal"
				local panelMat = if s.j % 4 == 0 then (if canyon then "shale" else "girder") else top
				-- Neighboring canyon faces share their upper vertex. Each
				-- side has an independent silhouette without cracks in the rock.
				local nextPanel = t.ribbon[index + 1]
				local h2 = if canyon and nextPanel and nextPanel.i == s.i then nextPanel.h else s.h
				local flare = if canyon then (if frost then 7 elseif city then 2 else 5) else 0
				local lo, hi = out(a, -1, 0), out(b, -1, 0)
				local pa, pb = out(a, s.h, flare), out(b, h2, flare)
				if canyon then
					if d > 0 then
						pa = raised(pa, 6 * math.cos(7 * a.u))
						pb = raised(pb, 6 * math.cos(7 * b.u))
					end
					-- Exposed seams of basalt, ice, or transit conduits at
					-- two different scales break up the long wall silhouette.
					local height = if frost then 0.71 elseif city then 0.49 else 0.60
					beam(
						lerp(lo, pa, height),
						lerp(hi, pb, height),
						1.35,
						if frost then 1.8 elseif city then 0.9 else 2.7,
						if frost then "chalk" elseif city then "marque" else "clay"
					)
					if beat(128) then
						beam(
							out(a, -3, 1.8),
							raised(pa, 4),
							5.5,
							5.5,
							if frost then "blue" elseif city then "metal" else "oxide"
						)
					end
				end
				panel(lo, hi, pb, pa, panelMat, out(a, (s.h - 1) / 2, 0.42), out(b, (s.h - 1) / 2, 0.42), 1.0, s.h + 1)
				local mark = if s.cut or s.roof or beat(133) then light else "marque"
				local band = math.min(2.3, s.h - 0.24)
				beam(out(a, band, -0.18), out(b, band, -0.18), 0.46, 0.46, mark)
				if bridge then
					beam(out(a, s.h - 0.15, 0), out(b, s.h - 0.15, 0), 1.4, 0.5, "line")
					if beat(138) and a.lift > 4 then
						local cap = out(a, -0.3, -2)
						local foot = { cap[1], t.geo.bed(cap[1], cap[3]) - 4, cap[3] }
						beam(foot, cap, 6, 8, "girder")
						beam(out(a, -4, 0), out(a, 5, 2.8), 1.4, 1.8, "metal")
					end
					-- Outboard twin suspension towers and fans leave the racing
					-- surface, vehicle silhouettes and chase camera unobstructed.
					for _, threshold in ipairs({ 0.31, 0.69 }) do
						if a.u <= threshold and b.u > threshold then
							local peak = out(a, if city then 75 elseif frost then 56 else 64, 15)
							beam(out(a, -6, 1), peak, 5, 6, "girder")
							beam(out(a, -2, 12), peak, 3.8, 4, "apron")
							beam(peak, raised(peak, 4), 4, 4, light)
							for j = -3, 3 do
								local q = lane.rows[s.j + j]
								if q and j ~= 0 then
									beam(raised(peak, -math.abs(j) * 3), out(q, 2, 1.7), 0.76, 0.76, "line")
								end
							end
						end
					end
				elseif s.roof and beat(128) then
					beam(out(a, 0, -0.48), out(a, s.h, -0.48), 2.4, 1.1, "girder")
					beam(out(a, s.h - 5, -0.72), out(a, s.h - 0.6, -5), 2.5, 1.3, "line")
					beam(out(a, 6, -1), out(a, s.h - 6, -1), 0.72, 0.8, if city then "marque" else light)
				end
			end

			-- Point inside the coming bend from the outer barrier. Repetition
			-- follows distance rather than tessellation density.
			if not joined and -d * turn / (v - u) > 0.00075 and beat(125) then
				local margin = if s.wall and (s.roof or canyon) then -0.8 else 2.2
				local base = out(a, 0, margin)
				local h = if s.cut then 5.8 else 7.5
				beam(raised(base, -1), raised(base, h + 4.4), 1.25, 1.25, "apron")
				local tip = raised(lerp(base, out(b, 0, margin - 1.4), math.min(0.45, 5 / (v - u))), h)
				for side = -1, 1, 2 do
					beam(raised(base, h + side * 3.8), tip, 1.5, 1.3, light)
				end
			end
		end

		if s.roof then
			local ra, rb, rc, rd = raised(l[-1], s.h), raised(l[1], s.h), raised(r[1], s.h), raised(r[-1], s.h)
			panel(
				ra,
				rb,
				rc,
				rd,
				"apron",
				lerp(ra, rb, 0.5),
				lerp(rd, rc, 0.5),
				2 * math.max(a.edge, b.edge) + 0.8,
				0.95
			)
			if beat(128) then
				beam(raised(ra, -0.7), raised(rb, -0.7), 1.7, 0.7, "girder")
				for d = -1, 1, 2 do
					beam(
						raised(lerp(ra, rb, 0.5 + 0.17 * d), -1.2),
						raised(lerp(ra, rb, 0.5 + 0.41 * d), -1.2),
						1.6,
						0.55,
						light
					)
				end
			end
		end

		if not joined and s.kind ~= "Dive" and a.s > 60 and b.s < lane.len - 70 then
			if not s.cut and a.edge > 36 and beat(73) then
				-- Close markers remain visible from the low cockpit-height camera,
				-- including in overtaking basins where both shoulders leave the view.
				local q = u + math.min(23, 0.68 * (v - u))
				for d = -1, 1, 2 do
					local offset = d * math.min(a.edge * 0.27, 18)
					beam(
						paint(lane, u, offset),
						paint(lane, q, offset),
						1.35,
						0.14,
						if s.roof or beat(246) then "reflector" else "girder"
					)
				end
			end
			if beat(if s.cut then 165 else 320) then
				for d = -1, 1, 2 do
					arrow(lane, u, d * a.edge * 0.62, math.min(a.edge * 0.19, 5), 6, light)
				end
			elseif not s.cut and beat(83) then
				for d = -1, 1, 2 do
					local side = d * a.edge * 0.68
					beam(paint(lane, u, side), paint(lane, u + math.min(17, v - u), side), 0.68, 0.14, "line")
				end
			end
		end
	end

	-- Finish checker lies immediately before the actual timing plane. Eight
	-- nine-stud launch bays are aligned with the server's full-grid spacing.
	local start = t.sectors[1].main
	local finish = t.sectors[#t.sectors].main
	local n = math.floor(start.rows[1].edge / 4.5) - 1
	for i = -n, n - 1 do
		for k = 0, 1 do
			local off = (i + 0.5) * 4.5
			beam(
				paint(finish, finish.len - 4.5 * (k + 1), off),
				paint(finish, finish.len - 4.5 * k, off),
				4.48,
				0.18,
				if (i + k) % 2 == 0 then "line" else "apron"
			)
		end
	end
	for i = -4, 4 do
		local x = i * 9
		beam(paint(start, 1, x), paint(start, 10, x), 0.42, 0.13, "line")
		if i < 4 then
			beam(paint(start, 10, x + 1.2), paint(start, 10, x + 7.8), 0.62, 0.13, "reflector")
		end
	end
	for i, e in ipairs(t.sectors) do
		if e.cut then
			-- A split fan on the approach, then repeated amber entry/merge
			-- arrows. No luminous barrier crosses either branch.
			local prev = t.sectors[(i - 2) % #t.sectors + 1].main
			for j = 1, 3 do
				local a = prev.len - 214 + j * 46
				arrow(prev, a, -11, 5, 6, "reflector")
				arrow(prev, a, 5 + j * 5, 4, 6, "amber")
			end
			for _, f in ipairs({ 0.1, 0.14, 0.84, 0.88 }) do
				arrow(e.cut, e.cut.len * f, 0, 6, 8, "amber")
			end
		end
		local dive = t.dives and t.dives[i]
		if dive then
			local lane = e.main
			local lip = t.project(lane, dive.x, dive.z)
			local touch = lip + dive.span
			for d = -1, 1, 2 do
				for _, a in ipairs({ lip - 145, lip - 85, lip - 46, lip - 20 }) do
					arrow(lane, a, d * 16, 10, 10, "reflector")
				end
				for k = 1, 6 do
					local a = touch + k * 37
					local offset = d * (31 - k * 2)
					beam(
						paint(lane, a, offset),
						paint(lane, a + 11, offset),
						3.0,
						0.17,
						if k % 2 == 0 then "reflector" else "line"
					)
				end
				beam(paint(lane, lip - 6, d * 3), paint(lane, lip - 6, d * 33), 2.4, 0.17, "line")
			end
		end
	end
	return deck, shell, trim
end
return M
