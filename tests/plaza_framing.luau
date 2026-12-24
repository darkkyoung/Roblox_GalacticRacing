-- Run in the UI adapter, which supplies Roblox color and input types.
return function(fit, art, fleet)
	local projections = 0
	for _, id in ipairs(fleet.ids) do
		local points = art.ship(id).v
		for _, aspect in ipairs({ 1.1, 1.8, 2.5, 4.5 }) do
			for k = 0, 23 do
				local yaw = k * math.pi / 12
				for _, pitch in ipairs({ -1.15, 0, 0.38, 1.3 }) do
					local x, y, z = fit(points, yaw, pitch, aspect)
					local coverage, nearest = 0, math.huge
					for _, p in ipairs(points) do
						local a, b, c = p[1] - x, p[2] - y, p[3] - z
						local d = a * math.cos(yaw) + c * math.sin(yaw)
						local depth = -(d * math.cos(pitch) + b * math.sin(pitch))
						local width = math.abs(a * math.sin(yaw) - c * math.cos(yaw)) / aspect
						local height = math.abs(b * math.cos(pitch) - d * math.sin(pitch))
						assert(depth >= 0.999)
						nearest = math.min(nearest, depth)
						coverage = math.max(coverage, math.max(width, height) / (depth * math.tan(math.rad(16))))
					end
					assert(coverage <= 0.840001 and (coverage > 0.83999 or nearest < 1.001))
					projections += 1
				end
			end
		end
	end
	print("PASS hull fit", projections, "camera poses")
end
