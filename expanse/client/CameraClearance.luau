-- Camera-only spatial index. Local decorative meshes disable CanQuery, so use
-- their authored triangles' conservative bounds, and the same rock footprint as driving.
local M = {}
local function interval(p, d, lo, hi, a, b)
	if math.abs(d) < 1e-8 then
		if p < lo or p > hi then
			return 2, -1
		end
		return a, b
	end
	local u, v = (lo - p) / d, (hi - p) / d
	return math.max(a, math.min(u, v)), math.min(b, math.max(u, v))
end
function M.new(surface, rocks, meshes)
	local grid = {}
	local reach = 54
	local pad = 0.72
	local function insert(v)
		-- A legal boom is shorter than reach: only the pivot's bucket must be searched.
		for x = math.floor((v[1] - reach) / 96), math.floor((v[4] + reach) / 96) do
			for z = math.floor((v[3] - reach) / 96), math.floor((v[6] + reach) / 96) do
				local k = x * 8192 + z
				grid[k] = grid[k] or {}
				table.insert(grid[k], v)
			end
		end
	end
	for _, r in ipairs(rocks) do
		local planes = {}
		for j, p in ipairs(r.ring) do
			local q = r.ring[j % #r.ring + 1]
			local dx, dz = q.x - p.x, q.z - p.z
			local len = math.sqrt(dx * dx + dz * dz)
			local nx, nz = dz / len, -dx / len
			table.insert(planes, { nx, nz, nx * p.x + nz * p.z + pad })
		end
		local y = surface(r.x, r.z)
		insert({ r.x - r.r, y - 18, r.z - r.r, r.x + r.r, y + r.h + 3, r.z + r.r, planes })
	end
	for _, mesh in ipairs(meshes) do
		for _, f in ipairs(mesh.faces) do
			local p, q, r = mesh.v[f[1]], mesh.v[f[2]], mesh.v[f[3]]
			insert({
				math.min(p[1], q[1], r[1]),
				math.min(p[2], q[2], r[2]),
				math.min(p[3], q[3], r[3]),
				math.max(p[1], q[1], r[1]),
				math.max(p[2], q[2], r[2]),
				math.max(p[3], q[3], r[3]),
			})
		end
	end
	local function limit(x, y, z, dx, dy, dz)
		local best = 1
		for _, v in ipairs(grid[math.floor(x / 96) * 8192 + math.floor(z / 96)] or {}) do
			local a, b = interval(y, dy, v[2] - pad, v[5] + pad, 0, best)
			if a > b then
				continue
			end
			a, b = interval(x, dx, v[1] - pad, v[4] + pad, a, b)
			if a > b then
				continue
			end
			a, b = interval(z, dz, v[3] - pad, v[6] + pad, a, b)
			if a > b then
				continue
			end
			if v[7] then
				for _, n in ipairs(v[7]) do
					local dot = n[1] * dx + n[2] * dz
					local slack = n[3] - n[1] * x - n[2] * z
					if math.abs(dot) < 1e-8 then
						if slack < 0 then
							a = 2
							break
						end
					elseif dot > 0 then
						b = math.min(b, slack / dot)
					else
						a = math.max(a, slack / dot)
					end
					if a > b then
						break
					end
				end
			end
			if a <= b then
				best = math.min(best, math.max(0, a - 0.012))
			end
		end
		-- Short probes follow analytic relief, never the broad render LOD or a flat floor.
		for i = 1, 12 do
			local u = i / 12 * best
			if y + dy * u < surface(x + dx * u, z + dz * u) + 1.2 then
				return (i - 1) / 12 * best
			end
		end
		return best
	end
	return limit, insert
end
return M
