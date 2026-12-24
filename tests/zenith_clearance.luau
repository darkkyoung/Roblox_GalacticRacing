-- Geometry-only audit. Read the *triangles* the renderer would draw, including
-- the additional X columns at each dive. No assumptions about ground bilinearity.
local Course = require("../zenith/shared/Course")
local Art = require("../zenith/shared/Art")
local Series = require("../zenith/shared/Series")
local Sectors = require("../zenith/shared/Sectors")
local Legacy = require("../src/shared/Track")
local Routes = require("../zenith/shared/Routes")
local Road = require("../zenith/shared/RoadArt")

local function terrainAt(t, art)
	local tiles = {}
	local span, steps = art.tileSize, art.tileSteps
	local grid = art.paintGrid(t)
	return function(x, z)
		-- Match the cell size and field resolution in MeshView.world.
		local ix, iz = math.floor(x / span), math.floor(z / span)
		local id = ix * 8192 + iz
		if not tiles[id] then
			tiles[id] = art.field(t.geo.bed, grid, ix * span, iz * span, steps, steps, span / steps)
		end
		local mesh = tiles[id]
		for _, face in ipairs(mesh.faces) do
			local a, b, c = mesh.v[face[1]], mesh.v[face[2]], mesh.v[face[3]]
			local x1, z1 = b[1] - a[1], b[3] - a[3]
			local x2, z2 = c[1] - a[1], c[3] - a[3]
			local det = x1 * z2 - x2 * z1
			assert(math.abs(det) > 1e-7)
			local u = ((x - a[1]) * z2 - (z - a[3]) * x2) / det
			local v = (x1 * (z - a[3]) - z1 * (x - a[1])) / det
			if u >= -1e-6 and v >= -1e-6 and u + v <= 1.000001 then
				return a[2] + u * (b[2] - a[2]) + v * (c[2] - a[2])
			end
		end
		error(string.format("Terrain hole at %.3f, %.3f", x, z))
	end
end

local function auditMesh(mesh, palette)
	for _, face in ipairs(mesh.faces) do
		assert(palette[face[4]], "Unknown race material")
		local a, b, c = mesh.v[face[1]], mesh.v[face[2]], mesh.v[face[3]]
		local x, y, z = b[1] - a[1], b[2] - a[2], b[3] - a[3]
		local dx, dy, dz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
		local nx, ny, nz = y * dz - z * dy, z * dx - x * dz, x * dy - y * dx
		assert(nx * nx + ny * ny + nz * nz > 1e-9, "Degenerate triangle")
		if not mesh.strokes then
			assert(ny > 0, "Road backface")
		end
	end
	if mesh.strokes then
		local count = 0
		for _, s in ipairs(mesh.strokes) do
			assert(s.first == count + 1 and s.width > 0 and s.depth > 0)
			count += s.count or 12
		end
		assert(count == #mesh.faces, "Part fallback misses authored geometry")
	end
end

for _, key in ipairs(Series.keys) do
	local t = Routes.build(Series.track(Course, Legacy, Sectors, key), Legacy)
	local art = Art.forVenue(t.venue.theme)
	local palette = Road.palette(art, t.venue.theme)
	local deck, shell, trim = Road.build(t)
	for _, m in ipairs({ deck, shell, trim }) do
		auditMesh(m, palette)
	end
	local terrain = terrainAt(t, art)
	local minGap, maxError, samples = math.huge, 0, 0
	for _, f in ipairs(deck.faces) do
		local a, b, c = deck.v[f[1]], deck.v[f[2]], deck.v[f[3]]
		local x, y, z = (a[1] + b[1] + c[1]) / 3, (a[2] + b[2] + c[2]) / 3, (a[3] + b[3] + c[3]) / 3
		maxError = math.max(maxError, math.abs(t.ground(x, z) - y))
		-- Vertices, quarter points on the edges, and three interior samples.
		for i = 0, 4 do
			for j = 0, 4 - i do
				local k = 4 - i - j
				local px = (i * a[1] + j * b[1] + k * c[1]) / 4
				local py = (i * a[2] + j * b[2] + k * c[2]) / 4
				local pz = (i * a[3] + j * b[3] + k * c[3]) / 4
				minGap = math.min(minGap, py - terrain(px, pz))
				samples += 1
			end
		end
	end
	assert(minGap > 0.5 and maxError < 0.6, key .. " deck intersects terrain or departs from drive surface")
	-- A separate spot-check for intrusive beams and cables. Centerlines only,
	-- excluding flat painted strips. The barrier zone extends three studs in.
	for _, s in ipairs(trim.strokes) do
		if s.depth > 0.20 and s.width > 0.23 then
			for j = 0, 10 do
				local x = s.a[1] + (s.b[1] - s.a[1]) * j / 10
				local y = s.a[2] + (s.b[2] - s.a[2]) * j / 10
				local z = s.a[3] + (s.b[3] - s.a[3]) * j / 10
				local seg, off, half = t.roadAt(x, z)
				local h = y - t.ground(x, z)
				assert(not (seg and h > 0.48 and h < 7 and off < half - 3), key .. " support inside lane")
			end
		end
	end
	print(
		string.format(
			"PASS %s %d deck samples, %.3f stud min terrain gap, %.3f max centroid error",
			key,
			samples,
			minGap,
			maxError
		)
	)
end
