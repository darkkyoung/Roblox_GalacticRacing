-- Surfaces use shared edge intersections at each station; no separated rectangles on bends.
local M = {}
function M.palette(art, theme)
	local p = table.clone(art.colors)
	p.paving = if theme == "Fjord"
		then { 107, 142, 164 }
		elseif theme == "Metro" then { 38, 50, 66 }
		else { 111, 86, 75 }
	p.shortcut = if theme == "Fjord" then { 137, 159, 164 } else { 128, 107, 81 }
	p.line = { 224, 228, 199 }
	p.reflector = { 95, 235, 210 }
	return p
end
function M.build(t)
	local deck = { v = {}, faces = {} }
	local shell = { v = {}, faces = {} }
	local trim = { v = {}, faces = {}, strokes = {} }
	local function quad(m, a, b, c, d, mat, double)
		local k = #m.v
		for _, v in ipairs({ a, b, c, d }) do
			table.insert(m.v, v)
		end
		table.insert(m.faces, { k + 1, k + 2, k + 3, mat })
		table.insert(m.faces, { k + 1, k + 3, k + 4, mat })
		if double then
			table.insert(m.faces, { k + 3, k + 2, k + 1, mat })
			table.insert(m.faces, { k + 4, k + 3, k + 1, mat })
		end
	end
	local function point(p, side, up, offset)
		local x, z = p.x - p.dz * side + p.dx * (offset or 0), p.z + p.dx * side + p.dz * (offset or 0)
		return { x, t.native(x, z) + 1.62 + p.lift + up, z }
	end
	local function strip(m, a, b, left, right, h, mat, double)
		quad(
			m,
			point(a, left * a.edge, h),
			point(a, right * a.edge, h),
			point(b, right * b.edge, h),
			point(b, left * b.edge, h),
			mat,
			double
		)
	end
	local function beam(a, b, w, h, mat)
		local m = trim
		local ax, _ay, az = b[1] - a[1], b[2] - a[2], b[3] - a[3]
		local l = math.sqrt(ax * ax + az * az)
		local dx, dz = if l == 0 then 1 else -az / l, if l == 0 then 0 else ax / l
		local k = #m.v
		local first = #m.faces + 1
		for _, v in ipairs({ a, b }) do
			for _, ij in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
				table.insert(m.v, { v[1] + dx * w * 0.5 * ij[1], v[2] + ij[2] * h * 0.5, v[3] + dz * w * 0.5 * ij[1] })
			end
		end
		local function f(i, j, k2, l2)
			table.insert(m.faces, { k + i, k + j, k + k2, mat })
			table.insert(m.faces, { k + i, k + k2, k + l2, mat })
		end
		f(1, 2, 3, 4)
		f(5, 8, 7, 6)
		for i = 1, 4 do
			local n = i % 4 + 1
			f(i, i + 4, n + 4, n)
		end
		table.insert(m.strokes, { first = first, a = a, b = b, width = w, depth = h, material = mat })
	end
	for _, s in ipairs(t.ribbon) do
		local a, b = s.a, s.b
		strip(deck, a, b, -1, 1, if s.cut then 0.08 else 0, if s.cut then "shortcut" else "paving")
		for _, d in ipairs({ -1, 1 }) do
			local function edge(p, h)
				return point(p, d * p.edge, h)
			end
			beam(
				point(a, d * (a.edge - 1.5), 0.26),
				point(b, d * (b.edge - 1.5), 0.26),
				1.15,
				0.23,
				if s.cut then "gold" else "line"
			)
			if s.wall then
				local mat = if s.kind == "Bridge"
					then "metal"
					elseif s.kind == "Canyon" then (if s.j % 5 == 0 then "shale" else "copper")
					else "metal"
				local flare = if s.kind == "Canyon" then 5 else 0
				local pa, pb = point(a, d * (a.edge + flare), s.h), point(b, d * (b.edge + flare), s.h)
				quad(shell, edge(a, -1), edge(b, -1), pb, pa, mat, true)
				if s.kind == "Bridge" or s.j % 3 == 0 then
					beam(edge(a, 2), edge(b, 2), 0.6, 0.35, if s.roof then "lamp" else "gold")
				end
			end
		end
		if s.roof then
			strip(shell, a, b, -1, 1, s.h, "shadow", true)
			if s.j % 4 == 0 then
				beam(point(a, -a.edge, s.h - 0.4), point(a, a.edge, s.h - 0.4), 1, 0.6, "lamp")
			end
		end
		if s.kind == "Bridge" and s.j % 4 == 0 and a.lift > 5 then
			for _, d in ipairs({ -1, 1 }) do
				local u = point(a, d * (a.edge - 2), 0)
				beam({ u[1], t.geo.bed(u[1], u[3]) - 2, u[3] }, u, 5, 5, "metal")
			end
		end
		if s.j % 8 == 3 then -- pairs of road chevrons, also mark the threshold of a confined section
			for _, d in ipairs({ -1, 1 }) do
				local off = d * a.edge * 0.72
				beam(
					point(a, off - d * 3, 0.32, -2),
					point(a, off, 0.32, 3),
					1.45,
					0.24,
					if s.cut then "gold" else "reflector"
				)
				beam(
					point(a, off + d * 3, 0.32, -2),
					point(a, off, 0.32, 3),
					1.45,
					0.24,
					if s.cut then "gold" else "reflector"
				)
			end
		end
	end
	return deck, shell, trim
end
return M
