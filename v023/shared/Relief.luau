-- Periodic procedural material bake. This file runs in both Luau CLI and Studio.
local R = { size = 96 }
local N = R.size
local function sat(x)
	return math.clamp(x, 0, 1)
end
-- Narkowicz ACES filmic fit for authored linear-light inputs.
function R.film(x)
	return sat(x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14))
end
local function byte(x)
	return math.floor(sat(x) * 255 + 0.5)
end
local function rgba(r, g, b, a)
	return byte(r) + 256 * byte(g) + 65536 * byte(b) + 16777216 * byte(a or 1)
end
local function hash(i, j, n)
	return math.sin((i % n) * 127.1 + (j % n) * 311.7 + 1.93) * 43758.5453 % 1
end
local function noise(u, v, n)
	local i, j = math.floor(u * n), math.floor(v * n)
	local a, b = u * n - i, v * n - j
	a = a * a * (3 - 2 * a)
	b = b * b * (3 - 2 * b)
	return ((1 - a) * hash(i, j, n) + a * hash(i + 1, j, n)) * (1 - b)
		+ b * ((1 - a) * hash(i, j + 1, n) + a * hash(i + 1, j + 1, n))
end
local function ridge(u, v, n)
	local a, b = 9, 9
	for x = math.floor(u * n) - 1, math.floor(u * n) + 1 do
		for y = math.floor(v * n) - 1, math.floor(v * n) + 1 do
			local d = (u * n - x - 0.16 - 0.68 * hash(x, y, n)) ^ 2 + (v * n - y - 0.16 - 0.68 * hash(y, x + 1, n)) ^ 2
			if d < a then
				b = a
				a = d
			elseif d < b then
				b = d
			end
		end
	end
	return math.sqrt(b) - math.sqrt(a)
end
function R.make(kind)
	local pixels = N * N
	local data = {
		albedo = buffer.create(pixels * 4),
		normal = buffer.create(pixels * 4),
		rough = buffer.create(pixels * 4),
		metal = buffer.create(pixels * 4),
		ao = buffer.create(pixels * 4),
		flat = buffer.create(pixels * 4),
	}
	local height, mask = {}, {}
	for y = 0, N - 1 do
		for x = 0, N - 1 do
			local k = y * N + x
			local u, v = x / N, y / N
			local n = noise(u, v, 4) * 0.52 + noise(u, v, 9) * 0.28 + noise(u, v, 22) * 0.14 + hash(x, y, N) * 0.06
			if kind == "sand" then
				-- Ripple frequency and wind direction change independently of fine grains.
				height[k] = n * 0.58 + 0.12 * math.sin(2 * math.pi * (v * 12 + u * 2 + n * 0.8)) + 0.3 * hash(x, y, N)
				mask[k] = n
			elseif kind == "stone" then
				local fissure = (1 - sat(ridge(u + n * 0.11, v + noise(u, v, 8) * 0.027, 5) * 10)) ^ 2
				height[k] = n - 0.61 * fissure + 0.08 * math.sin((v * 7 + n) * 2 * math.pi)
				mask[k] = fissure
			elseif kind == "alloy" then
				local seam = math.min(u % 0.5, 0.5 - u % 0.5, v % 0.5, 0.5 - v % 0.5)
				local rust = sat((n - 0.54 + math.max(0, 0.075 - seam) * 1.55) * 12)
				mask[k] = rust
				height[k] = 0.34 + n * 0.075 + rust * 0.09 * hash(x, y, N) - (if seam < 0.008 then 0.27 else 0)
			else
				local d = ridge(u + 0.037 * math.sin(2 * math.pi * v), v + 0.038 * math.cos(2 * math.pi * u), 6)
				local light = math.exp(-d * 15)
				buffer.writeu32(data.albedo, k * 4, rgba(0.65 + 0.35 * light, 0.99, 1, light))
			end
		end
	end
	if kind == "caustic" then
		return data
	end
	local function H(x, y)
		return height[(y % N) * N + x % N]
	end
	for y = 0, N - 1 do
		for x = 0, N - 1 do
			local i = y * N + x
			local h, m = height[i], mask[i]
			local scale = if kind == "stone" then 1.9 elseif kind == "alloy" then 1.5 else 0.53
			local nx, ny = (H(x - 1, y) - H(x + 1, y)) * scale, (H(x, y + 1) - H(x, y - 1)) * scale
			local L = math.sqrt(nx * nx + ny * ny + 1)
			nx, ny = nx / L, ny / L
			-- Multi-radius height-field occlusion, baked into base color as Roblox has no separate AO input.
			local shadow = 0
			for _, r in ipairs({ 1, 3, 6 }) do
				local horizon = 0.25 * (H(x - r, y) + H(x + r, y) + H(x, y - r) + H(x, y + r)) - h
				shadow += math.max(0, horizon) / r
			end
			local ao = math.exp(-shadow * (if kind == "sand" then 0.84 else 1.95))
			local a, b, c, rough, metal
			if kind == "sand" then
				a, b, c = 0.61 + h * 0.46, 0.28 + h * 0.24, 0.098 + h * 0.118
				rough, metal = 0.79 + h * 0.17, 0
			elseif kind == "stone" then
				a, b, c = 0.21 + 0.43 * h, 0.064 + 0.138 * h, 0.035 + 0.061 * h
				rough, metal = 0.73 + m * 0.24, 0
			else
				a, b, c = 0.37 + 0.05 * m, 0.43 - 0.32 * m, 0.5 - 0.465 * m
				rough, metal = 0.13 + 0.78 * m, 0.99 - 0.96 * m
			end
			local function color(illum)
				local function tonemap(q)
					return R.film(math.max(0.001, q * illum) * ao) ^ (1 / 2.2)
				end
				return rgba(tonemap(a), tonemap(b), tonemap(c))
			end
			buffer.writeu32(data.albedo, 4 * i, color(1))
			buffer.writeu32(data.flat, 4 * i, color(math.max(0.22, 0.78 + 0.41 * nx + 0.34 * ny + 0.14 / L)))
			buffer.writeu32(data.normal, 4 * i, rgba(nx * 0.5 + 0.5, ny * 0.5 + 0.5, 0.5 + 0.5 / L))
			buffer.writeu32(data.rough, 4 * i, rgba(rough, rough, rough))
			buffer.writeu32(data.metal, 4 * i, rgba(metal, metal, metal))
			buffer.writeu32(data.ao, 4 * i, rgba(ao, ao, ao))
		end
	end
	return data
end
return R
