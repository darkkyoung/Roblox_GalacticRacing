-- Geometry integrity and framing against the exact, unchanged Plaza chase rig.
local S = require("../airframes/shared/Shipyard")
local series = require("../zenith/shared/Series")
local rig = require("../plaza/client/ChaseRig")
local cases = 0
for _, id in ipairs(S.ids) do
	local data = S.ship(id)
	local class = series.hulls[id][1]
	local triangles = 0
	for _, part in ipairs(data.parts) do
		local volume = 0
		local edges = {}
		for j = part[3], part[4] do
			local f = data.faces[j]
			assert(data.colors[f[4]] and part[2] == f[4] and part[1] == f[5])
			local a, b, c = data.v[f[1]], data.v[f[2]], data.v[f[3]]
			for k = 1, 3 do
				local u, v = f[k], f[k % 3 + 1]
				local code = u * 65536 + v
				assert(not edges[code])
				edges[code] = v * 65536 + u
			end
			volume += a[1] * (b[2] * c[3] - b[3] * c[2]) + a[2] * (b[3] * c[1] - b[1] * c[3]) + a[3] * (b[1] * c[2] - b[2] * c[1])
			triangles += 1
		end
		for code, other in pairs(edges) do
			assert(edges[other] == code)
		end
		assert(volume > 0)
	end
	assert(triangles == #data.faces and triangles <= 3600)
	local x, z = table.unpack(S.sockets[id])
	for _, side in ipairs({ -1, 1 }) do
		local xmin, ymin, xmax, ymax, n = math.huge, math.huge, -math.huge, -math.huge, 0
		local seen = {}
		for _, f in ipairs(data.faces) do
			if f[4] ~= "hot" then
				continue
			end
			for k = 1, 3 do
				local p = data.v[f[k]]
				if not seen[f[k]] and p[1] * side > 0 and p[3] == z then
					xmin, xmax = math.min(xmin, p[1]), math.max(xmax, p[1])
					ymin, ymax = math.min(ymin, p[2]), math.max(ymax, p[2])
					n += 1
					seen[f[k]] = true
				end
			end
		end
		-- The flat exhaust has unequal chamfers. Use the center of the opening.
		local cx, cy = (xmin + xmax) / 2, (ymin + ymax) / 2
		assert(n >= 8 and math.abs(cx - side * x) < 1e-5 and math.abs(cy + 0.12) < 1e-5)
	end
	local maxRatio = 0
	for _, aspect in ipairs({ 9 / 16, 4 / 3, 16 / 9, 21 / 9 }) do
		for mode = 1, 3 do
			for _, state in ipairs({ "Idle", "Race", "Pulse", "Burn" }) do
				local q = {
					x = 0,
					y = 0,
					z = 0,
					yaw = 0,
					pitch = 0,
					speed = if state == "Idle" then 0 else 170,
					skill = 0,
					cool = 0,
					boost = if state == "Pulse" then 1 else 0,
					kind = "Boost",
					thrustActive = state == "Burn",
				}
				local r = rig.new()
				for _ = 1, 60 do
					rig.step(r, 1 / 60, q, 170, class, true, mode, false, 3, aspect, function()
						return 1
					end)
				end
				local pitch = math.atan2(r.y - r.ty, r.tx - r.x)
				local u, v = math.cos(pitch), math.sin(pitch)
				for _, p in ipairs(data.v) do
					local a, b = -p[3] - r.x, p[2] - r.y
					local depth = a * u - b * v
					assert(depth > 1)
					local ratio = math.max(math.abs(p[1]) / aspect, math.abs(b * u + a * v))
						/ (depth * math.tan(math.rad(r.fov / 2)))
					maxRatio = math.max(maxRatio, ratio)
					assert(ratio < 1, id .. " clips at " .. aspect .. " in " .. state)
				end
				cases += 1
			end
		end
	end
	print(
		("AIRFRAME %s  %d closed parts  %d triangles  %.3f max projection"):format(
			id,
			#data.parts,
			#data.faces,
			maxRatio
		)
	)
end
print("PASS twin exhaust centers and", cases, "straight chase projections")
