-- Procedural skydome window for the six-berth flight deck.
-- Screen coordinates are shared with the Blender export; no ImageId is required.
local Hangar = {
	stands = {
		{ x = 15968, y = 3.9, z = -13, yaw = -2.27, scale = 1.6 },
		{ x = 16032, y = 3.9, z = -13, yaw = 2.27, scale = 1.6 },
		{ x = 15968, y = 3.9, z = -42, yaw = -2.27, scale = 1.6 },
		{ x = 16032, y = 3.9, z = -42, yaw = 2.27, scale = 1.6 },
		{ x = 15968, y = 3.9, z = 16, yaw = -2.27, scale = 1.6 },
		{ x = 16032, y = 3.9, z = 16, yaw = 2.27, scale = 1.6 },
	},
}
local noise, sqrt, max, min, exp, sin, abs = math.noise, math.sqrt, math.max, math.min, math.exp, math.sin, math.abs
local function byte(n)
	return math.clamp(math.floor(n + 0.5), 0, 255)
end
local function clouds(x, y, z)
	return noise(x, y, z)
		+ 0.47 * noise(x * 2.32, y * 2.32, z * 2.32)
		+ 0.24 * noise(x * 5.2, y * 5.2, z * 5.2)
		+ 0.12 * noise(x * 12, y * 12, z * 12)
end
local function sky(x, y)
	local a = clouds(x * 0.015, y * 0.015, 1.7)
	local b = clouds(x * 0.057 + a * 0.5, y * 0.057, 2.2)
	local dust = abs(a + b * 0.5 + noise(x * 0.37, y * 0.37, 7.3) * 0.2)
	local streak = y - x * 0.28 - 27 + a * 17
	local nebula = exp(-abs(streak) / 25) * (0.36 + dust)
	local rose = exp(-abs(streak - 12) / 8) * dust
	local star = (sin(x * 73.53 + y * 112.14) * 8123.456) % 1
	local v = max(0, (star - 0.982) / 0.018) ^ 4 * 222
	return 6 + nebula * 29 + rose * 102 + v, 11 + nebula * 66 + rose * 20 + v, 26 + nebula * 126 + rose * 60 + v
end
local function rock(x, y)
	local n = x * x + y * y
	local z = sqrt(max(0, 1 - n))
	local light = max(0, -0.8 * x + 0.55 * y - 0.18 * z)
	local c = (0.8 + clouds(x * 3.4, y * 3.4, z * 3.4) * 0.6) * light + exp(-z * 4) * 0.3
	return 19 + c * 220, 22 + c * 207, 43 + c * 186
end
local function giant(x, y, z)
	local light = max(0, -0.68 * x + 0.71 * y + 0.12 * z)
	local bands = 0.4 * x + 0.8944 * y
	local wave = clouds(x * 3, bands * 8, z * 4)
	local lat = bands + wave * 0.035
	local storm = clouds(7 * x, lat * 34, 1 + z * 4)
	local eddy = sin(37 * lat + storm * 1.2) + 0.4 * sin(84 * lat) + 0.25 * sin(217 * lat + wave * 5)
	local surf = wave * 0.35 + storm * 0.16 + eddy * 0.14 + noise(x * 21, lat * 143, z * 20) * 0.12
	local limb = (0.25 + light) * exp(-z * 5)
	local sun = math.sqrt(light) * 0.45 + light * 0.55
	-- The front band also casts a narrow diagonal shadow on the surface.
	local shadow = 1 - 0.4 * exp(-((bands + 0.25 * z + 0.125) / 0.071) ^ 2)
	local t = sun * shadow
	return 16 + t * (230 + 145 * surf) + limb * 108,
		13 + t * (123 + 157 * surf) + limb * 188,
		30 + t * (62 + 130 * surf) + limb * 195
end
local function starburst(x, y)
	local r = sqrt(x * x + y * y)
	return 0.36 * exp(-r * 0.2) + 0.7 * exp(-r * 1.1) + 1.35 * exp(-min(abs(x), abs(y)) * 3.5 - r * 0.44)
end
function Hangar.pixel(x, y)
	local u, v = (x - 25) / 48, (y + 13) / 48
	local r = sqrt(u * u + v * v)
	local a, b, c
	if r <= 1 then
		a, b, c = giant(u, v, sqrt(1 - r * r))
	elseif (x + 69) ^ 2 + (y + 1) ^ 2 < 8.8 ^ 2 then
		a, b, c = rock((x + 69) / 8.8, (y + 1) / 8.8)
	elseif (x + 85) ^ 2 + (y - 8) ^ 2 < 2.6 ^ 2 then
		a, b, c = rock((x + 85) / 2.6, (y - 8) / 2.6)
	else
		a, b, c = sky(x, y)
		local halo = (0.46 * exp(-(r - 1) * 8) + 0.93 * exp(-(r - 1) * 91)) * max(0.03, -0.68 * u + 0.71 * v + 0.15)
		local flare = starburst(x + 17, y - 21) + starburst(x - 69, y - 19) + starburst(x + 89, y + 9)
		a += halo * 186 + flare * 254
		b += halo * 181 + flare * 239
		c += halo * 159 + flare * 199
	end
	local rx, ry = 0.8944 * u - 0.4 * v, 0.4 * u + 0.8944 * v
	local belt = sqrt(rx * rx + (ry * 5.4) ^ 2)
	if (r > 1 or ry < 0) and belt > 1.32 and belt < 2.035 then
		local gap = abs(belt - 1.678) < 0.031 or abs(belt - 1.987) < 0.02 or abs(belt - 1.39) < 0.011
		local k = math.clamp(0.67 + 0.16 * sin(112 * belt) + noise(belt * 43, 3.74) * 0.28, 0.23, 0.97)
		if gap then
			k *= 0.17
		end
		if belt < 1.43 then
			k *= 0.52
		end
		local sun = if rx > 0 and math.abs(ry) < 0.16 then 0.35 else 1
		a += (253 * sun - a) * k
		b += (217 * sun - b) * k
		c += (164 * sun - c) * k
	end
	return byte(a), byte(b), byte(c)
end
local w, h = 1024, 512
function Hangar.pixels(pause): buffer?
	local data = buffer.create(w * h * 4)
	local index = 0
	for j = 0, h - 1 do
		local y = (0.5 - (j + 0.5) / h) * 210
		for i = 0, w - 1 do
			local r, g, b = Hangar.pixel(((i + 0.5) / w - 0.5) * 420, y)
			buffer.writeu32(data, index, r + 256 * g + 65536 * b + 4278190080)
			index += 4
		end
		if j % 4 == 3 and pause and not pause() then
			return nil
		end
	end
	return data
end
-- Compress each scanline to its most significant transitions when
-- EditableImage is unavailable. Reuse the same planet, rings, light and sky shader.
-- The star seed is attenuated at this LOD to prioritize silhouettes.
local function rowColors(j)
	local values, keep = {}, { 0, 47, 90, 131, 180, 221, 256 }
	for i = 0, 256 do
		local x, y = (i / 256 - 0.5) * 420, (0.5 - (j + 0.5) / 128) * 210
		local a, b, c = Hangar.pixel(x, y)
		local r, g, t = Hangar.pixel(x + 0.27, y + 0.1)
		values[i] = { min(a, r), min(b, g), min(c, t) }
	end
	local previous = values[0]
	for i = 1, 255 do
		local v = values[i]
		local nextV = values[i + 1]
		local blurred = {}
		for c = 1, 3 do
			blurred[c] = math.floor(v[c] * 0.50 + (previous[c] + nextV[c]) * 0.25 + 0.5)
		end
		values[i], previous = blurred, v
	end
	-- Adaptive piecewise linear interpolation with at most 18 color keys.
	for _ = 1, 11 do
		local highest, slot, at = 0, 0, 0
		for k = 1, #keep - 1 do
			local m, n = keep[k], keep[k + 1]
			local left, right = values[m], values[n]
			for q = m + 1, n - 1 do
				local f = (q - m) / (n - m)
				local v = values[q]
				local err = 0
				for c = 1, 3 do
					err += abs(v[c] - left[c] - (right[c] - left[c]) * f)
				end
				err *= (n - m) ^ 0.3
				if err > highest then
					highest, slot, at = err, k + 1, q
				end
			end
		end
		if highest < 14 then
			break
		end
		table.insert(keep, slot, at)
	end
	local points = {}
	for _, k in ipairs(keep) do
		local v = values[k]
		table.insert(points, ColorSequenceKeypoint.new(k / 256, Color3.fromRGB(v[1], v[2], v[3])))
	end
	return ColorSequence.new(points)
end
function Hangar.new(model)
	local obj = { stands = Hangar.stands }
	local board = model:WaitForChild("OrbitalPanorama")
	local gui = Instance.new("SurfaceGui")
	gui.Name = "CelestialAtlas"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(w, h)
	gui.LightInfluence = 0
	gui.MaxDistance = 350
	gui.Enabled = true
	gui.Parent = board
	local alive, texture = true, nil
	local function useTexture()
		local assets = game:GetService("AssetService")
		texture = assets:CreateEditableImage({ Size = Vector2.new(w, h) })
		if not texture then
			return false
		end
		local function pause()
			task.wait()
			return alive
		end
		local data = Hangar.pixels(pause)
		if not data then
			return false
		end
		texture:WritePixelsBuffer(Vector2.new(0, 0), Vector2.new(w, h), data)
		local label = Instance.new("ImageLabel")
		label.ImageContent = Content.fromObject(texture)
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Parent = gui
		return true
	end
	task.defer(function()
		if not alive then
			return
		end
		local ok, done = pcall(useTexture)
		if not alive or (ok and done) then
			return
		end
		if texture then
			texture:Destroy()
			texture = nil
		end
		for j = 0, 127 do
			if j % 2 == 0 then
				task.wait()
			end
			if not alive then
				return
			end
			local strip = Instance.new("Frame")
			strip.BorderSizePixel = 0
			strip.BackgroundColor3 = Color3.new(1, 1, 1)
			strip.Size = UDim2.fromOffset(w, 4)
			strip.Position = UDim2.fromOffset(0, 4 * j)
			local tint = Instance.new("UIGradient")
			tint.Color = rowColors(j)
			tint.Parent = strip
			strip.Parent = gui
		end
		-- Recover subpixel stars lost to the low-detail downsample.
		for i = 1, 88 do
			local u, v = (i * 0.673181) % 1, (i * 0.413982) % 1
			local x, y = (u - 0.5) * 420, (0.5 - v) * 210
			if (x - 25) ^ 2 + (y + 13) ^ 2 > 49 ^ 2 and (x + 69) ^ 2 + (y + 1) ^ 2 > 9 ^ 2 then
				local dot = Instance.new("Frame")
				dot.BorderSizePixel = 0
				dot.Size = UDim2.fromOffset(1 + i % 2, 1 + i % 2)
				dot.Position = UDim2.fromScale(u, v)
				dot.BackgroundColor3 = Color3.fromRGB(211, 226, 255)
				dot.BackgroundTransparency = (i % 5) * 0.15
				dot.ZIndex = 2
				dot.Parent = gui
			end
		end
	end)
	function obj.show(on)
		if alive then
			gui.Enabled = on
		end
	end
	function obj.destroy()
		if not alive then
			return
		end
		alive = false
		gui:Destroy()
		if texture then
			texture:Destroy()
			texture = nil
		end
	end
	return obj
end
return Hangar
